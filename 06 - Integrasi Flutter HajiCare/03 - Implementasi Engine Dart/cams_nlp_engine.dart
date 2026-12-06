import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'cams_canonical_frames.dart';
import 'cams_compositional_realizer.dart';
import 'cams_token_mapper.dart';

class CamsResult {
  final CamsDecision decision;
  final String intent;
  final double confidence;
  final List<String> normalizedTokens;
  final List<String> canonicalConceptIds;
  final List<String> oovTokens;
  final List<String> fingerspelledNames;
  final String idC0;
  final String idC3;
  final String enText;
  final String arText;
  final List<CamsClarificationOption> clarificationOptions;
  final String reason;
  final CamsLocation location;
  final CamsInterlocutorRole role;

  const CamsResult({
    required this.decision,
    required this.intent,
    required this.confidence,
    required this.normalizedTokens,
    this.canonicalConceptIds = const [],
    this.oovTokens = const [],
    this.fingerspelledNames = const [],
    this.idC0 = '',
    this.idC3 = '',
    this.enText = '',
    this.arText = '',
    this.clarificationOptions = const [],
    this.reason = '',
    this.location = CamsLocation.unknown,
    this.role = CamsInterlocutorRole.unknown,
  });

  bool get isSuccess => decision == CamsDecision.proceedTranslate;
  bool get needsClarification => decision == CamsDecision.requestClarification;
  bool get isOov => decision == CamsDecision.rejectOov;
}

/// 100% Offline CAMS NLP v4 Full Engine:
/// - Token Normalization (`CAMS_Token_To_ID_Mapping.json`)
/// - Pure & Mixed Fingerspelling Decoder (`STANDARD_GLOSS` vs `EXPLICIT_FINGERSPELLING_MODE`)
/// - TF-IDF (1,2) + Context C3 + 10-Class Logistic Regression (`cams_v4_offline_weights_colab.json`)
/// - Compositional Realizer & Anti Context-Leakage (`CAMS_Semantic_Parser_Rules.json` & `CAMS_Multilingual_Templates.json`)
class CamsNlpEngine {
  static final CamsNlpEngine instance = CamsNlpEngine._internal();

  factory CamsNlpEngine() => instance;

  CamsNlpEngine._internal();

  static const String kDefaultWeightsAssetPath =
      'assets/cams/cams_v4_offline_weights_colab.json';
  static const String kDefaultMappingAssetPath =
      CamsTokenMapper.kDefaultAssetPath;
  static const String kDefaultRulesAssetPath =
      CamsCompositionalRealizer.kDefaultRulesAssetPath;
  static const String kDefaultTemplatesAssetPath =
      CamsCompositionalRealizer.kDefaultTemplatesAssetPath;

  static const String kModeStandardGloss = 'STANDARD_GLOSS';
  static const String kModeExplicitFingerspelling =
      'EXPLICIT_FINGERSPELLING_MODE';

  /// Vague / function-only tokens that cannot form a clear intent alone without
  /// a content token (state, actor, location, specific action/object, or name).
  static const Set<String> _ambiguousOnlyVocabulary = {
    'BANTU',
    'APA',
    'SAYA',
    'AKU',
    'KAMI',
    'KITA',
    'DIA',
    'KAMU',
    'KALIAN',
    'YA',
    'TIDAK',
    'DI',
    'KE',
    'KAN',
    'MANA',
    'DIMANA',
    'KAPAN',
    'KEMANA',
    'BERAPA',
    'SIAPA',
  };

  final CamsTokenMapper tokenMapper = CamsTokenMapper();
  final CamsCompositionalRealizer realizer = CamsCompositionalRealizer();

  bool _isLoaded = false;
  Map<String, int> _vocabulary = const {};
  List<double> _idf = const [];
  List<String> _classes = const [];
  List<List<double>> _coef = const [];
  List<double> _intercept = const [];
  double _safetyGateThreshold = 0.30;

  bool get isLoaded =>
      _isLoaded && tokenMapper.isLoaded && realizer.isLoaded;
  Set<String> get mgru86Concepts => tokenMapper.validNormalizedLabels;
  List<String> get classes => _classes;
  double get safetyGateThreshold => _safetyGateThreshold;

  /// Loads all 4 CAMS v4 JSON files from the Flutter asset bundle once.
  Future<void> ensureLoaded({
    String assetPath = kDefaultWeightsAssetPath,
    String mappingAssetPath = kDefaultMappingAssetPath,
    String rulesAssetPath = kDefaultRulesAssetPath,
    String templatesAssetPath = kDefaultTemplatesAssetPath,
  }) async {
    if (isLoaded) return;
    final results = await Future.wait<String>([
      rootBundle.loadString(assetPath),
      rootBundle.loadString(mappingAssetPath),
      rootBundle.loadString(rulesAssetPath),
      rootBundle.loadString(templatesAssetPath),
    ]);
    loadV4FromJsonMaps(
      weightsMap: jsonDecode(results[0]) as Map<String, dynamic>,
      mappingMap: jsonDecode(results[1]) as Map<String, dynamic>,
      rulesMap: jsonDecode(results[2]) as Map<String, dynamic>,
      templatesMap: jsonDecode(results[3]) as Map<String, dynamic>,
    );
  }

  /// Loads all 4 v4 JSON maps directly (ideal for unit tests and asset initialization).
  void loadV4FromJsonMaps({
    required Map<String, dynamic> weightsMap,
    required Map<String, dynamic> mappingMap,
    required Map<String, dynamic> rulesMap,
    required Map<String, dynamic> templatesMap,
  }) {
    tokenMapper.loadFromJsonMap(mappingMap);
    realizer.loadFromJsonMaps(
      rulesMap: rulesMap,
      templatesMap: templatesMap,
    );
    _loadWeightsMap(weightsMap);
  }

  /// Backward-compatible loader for tests that pass `weightsMap` directly;
  /// automatically loads the companion v4 JSON files from `assets/cams/` if needed.
  @visibleForTesting
  void loadFromJsonMap(Map<String, dynamic> data) {
    _loadWeightsMap(data);
    if (!tokenMapper.isLoaded) {
      final f = File(kDefaultMappingAssetPath);
      if (f.existsSync()) {
        tokenMapper.loadFromJsonMap(
          jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
        );
      }
    }
    if (!realizer.isLoaded) {
      final rf = File(kDefaultRulesAssetPath);
      final tf = File(kDefaultTemplatesAssetPath);
      if (rf.existsSync() && tf.existsSync()) {
        realizer.loadFromJsonMaps(
          rulesMap: jsonDecode(rf.readAsStringSync()) as Map<String, dynamic>,
          templatesMap:
              jsonDecode(tf.readAsStringSync()) as Map<String, dynamic>,
        );
      }
    }
  }

  void _loadWeightsMap(Map<String, dynamic> data) {
    final rawVocab = data['vocabulary'] as Map<String, dynamic>? ?? const {};
    _vocabulary = rawVocab.map(
      (key, value) => MapEntry(key.toUpperCase(), (value as num).toInt()),
    );

    final rawIdf = data['idf'] as List<dynamic>? ?? const [];
    _idf = rawIdf
        .map((e) => (e as num).toDouble())
        .toList(growable: false);

    final rawClasses = data['classes'] as List<dynamic>? ?? const [];
    _classes = rawClasses
        .map((e) => e.toString())
        .toList(growable: false);

    final rawCoef = data['coef'] as List<dynamic>? ?? const [];
    _coef = rawCoef
        .map(
          (row) => (row as List<dynamic>)
              .map((v) => (v as num).toDouble())
              .toList(growable: false),
        )
        .toList(growable: false);

    final rawIntercept = data['intercept'] as List<dynamic>? ?? const [];
    _intercept = rawIntercept
        .map((e) => (e as num).toDouble())
        .toList(growable: false);

    _safetyGateThreshold =
        (data['safety_gate_threshold'] as num?)?.toDouble() ?? 0.30;
    _isLoaded = true;
  }

  /// Normalizes a single raw gesture token using `CAMS_Token_To_ID_Mapping.json`
  /// (preserving multi-word phrases like `Apa Kabar` -> `APA_KABAR` and `MINUM_OLD` -> `MINUM`).
  String normalizeToken(String rawToken) {
    final entry = tokenMapper.resolveToken(rawToken);
    if (entry != null) return entry.normalizedLabel;
    final cleaned = rawToken
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    if (cleaned == 'MINUM_OLD') return 'MINUM';
    return cleaned;
  }

  /// Translates a sequence of sign language gloss tokens into polite 3-language sentences
  /// (Indonesian C0/C3, English, Arabic MSA) using CAMS v4 Full specification.
  CamsResult translate({
    required List<String> glossTokens,
    required String location,
    required String interlocutorRole,
    double minCameraConf = 0.85,
    String mode = kModeStandardGloss,
  }) {
    final resolvedLoc = CamsLocation.fromString(location);
    final resolvedRole = CamsInterlocutorRole.fromString(interlocutorRole);

    // 1. Token Normalization & OOV analysis via CAMS_Token_To_ID_Mapping.json
    final normResult = tokenMapper.analyzeSequence(glossTokens);
    final normalized = normResult.normalizedLabels;

    if (normalized.isEmpty) {
      return CamsResult(
        decision: CamsDecision.requestClarification,
        intent: 'AMBIGUOUS',
        confidence: 0.0,
        normalizedTokens: const [],
        clarificationOptions: CamsCanonicalFrameResolver.buildClarifications(
          normalizedTokens: const [],
          location: resolvedLoc,
          role: resolvedRole,
        ),
        reason: 'EMPTY_BUFFER',
        location: resolvedLoc,
        role: resolvedRole,
      );
    }

    // 2. Safety Gate 1: Out-of-Vocabulary check against CAMS_Token_To_ID_Mapping.json
    if (normResult.hasOov) {
      return CamsResult(
        decision: CamsDecision.rejectOov,
        intent: 'OOV_REJECTED',
        confidence: 0.0,
        normalizedTokens: normalized,
        canonicalConceptIds: normResult.canonicalConceptIds,
        oovTokens: normResult.oovTokens,
        reason: 'OUT_OF_VOCABULARY',
        location: resolvedLoc,
        role: resolvedRole,
      );
    }

    // 3. Fingerspelling Gate (Pure vs Mixed)
    final isExplicitFs =
        mode.trim().toUpperCase() == kModeExplicitFingerspelling;
    if (normResult.isPureLetterInput) {
      final spelledUpper = normResult.fingerspelledRunsUpper.isNotEmpty
          ? normResult.fingerspelledRunsUpper.join(' ')
          : normalized.join();
      if (isExplicitFs && normalized.length >= 2) {
        return CamsResult(
          decision: CamsDecision.proceedTranslate,
          intent: 'GREETING_AND_SOCIAL',
          confidence: minCameraConf.clamp(0.0, 1.0),
          normalizedTokens: normalized,
          canonicalConceptIds: normResult.canonicalConceptIds,
          fingerspelledNames: [spelledUpper],
          idC0: spelledUpper,
          idC3: spelledUpper,
          enText: spelledUpper,
          arText: spelledUpper,
          reason: 'EXPLICIT_FINGERSPELLING_DECODED',
          location: resolvedLoc,
          role: resolvedRole,
        );
      } else {
        return CamsResult(
          decision: CamsDecision.requestClarification,
          intent: 'CLARIFICATION_REQUIRED',
          confidence: 0.0,
          normalizedTokens: normalized,
          canonicalConceptIds: normResult.canonicalConceptIds,
          fingerspelledNames: normResult.fingerspelledNamesTitle,
          clarificationOptions: CamsCanonicalFrameResolver.buildClarifications(
            normalizedTokens: normalized,
            location: resolvedLoc,
            role: resolvedRole,
            candidateFingerspelling:
                normalized.length >= 2 ? spelledUpper : null,
          ),
          reason: 'PURE_FINGERSPELLING_REQUIRES_EXPLICIT_MODE',
          location: resolvedLoc,
          role: resolvedRole,
        );
      }
    }

    // 4. Safety Gate 2: Low camera confidence (< 0.50) or vague tokens only
    // (Note: mixed word + fingerspelling like AKU + F + A + D + L + I has a decoded
    // name and is therefore NOT ambiguous).
    final allAmbiguous = !normResult.hasFingerspellingRun &&
        normalized.every(_ambiguousOnlyVocabulary.contains);
    if (minCameraConf < 0.50 || allAmbiguous) {
      return CamsResult(
        decision: CamsDecision.requestClarification,
        intent: 'CLARIFICATION_REQUIRED',
        confidence: minCameraConf < 0.50 ? minCameraConf : 0.0,
        normalizedTokens: normalized,
        canonicalConceptIds: normResult.canonicalConceptIds,
        clarificationOptions: CamsCanonicalFrameResolver.buildClarifications(
          normalizedTokens: normalized,
          location: resolvedLoc,
          role: resolvedRole,
        ),
        reason: minCameraConf < 0.50
            ? 'LOW_CAMERA_CONFIDENCE'
            : 'AMBIGUOUS_GLOSS_ONLY',
        location: resolvedLoc,
        role: resolvedRole,
      );
    }

    // 5. TF-IDF (1,2) + Context C3 sequence from canonical_concept_id
    final sequence = <String>[...normResult.canonicalConceptIds];
    if (resolvedLoc != CamsLocation.unknown) {
      sequence.add('LOC_${resolvedLoc.tokenKey}');
    }
    if (resolvedRole != CamsInterlocutorRole.unknown) {
      sequence.add('ROLE_${resolvedRole.tokenKey}');
    }

    final ngrams = <String>[
      ...sequence,
      for (int i = 0; i < sequence.length - 1; i++)
        '${sequence[i]} ${sequence[i + 1]}',
    ];

    final termCounts = <int, double>{};
    for (final gram in ngrams) {
      final idx = _vocabulary[gram];
      if (idx != null && idx >= 0 && idx < _idf.length) {
        termCounts[idx] = (termCounts[idx] ?? 0.0) + 1.0;
      }
    }

    final tfidfVec = <int, double>{};
    double sumSquares = 0.0;
    termCounts.forEach((idx, tf) {
      final val = tf * _idf[idx];
      tfidfVec[idx] = val;
      sumSquares += val * val;
    });

    if (sumSquares > 0.0) {
      final l2Norm = math.sqrt(sumSquares);
      for (final idx in tfidfVec.keys.toList(growable: false)) {
        tfidfVec[idx] = tfidfVec[idx]! / l2Norm;
      }
    }

    // 6. Linear Logits (W · x + b) & Softmax over 10 classes
    final numClasses = _classes.length;
    String predictedIntent = 'GREETING_AND_SOCIAL';
    double maxProb = 0.85;

    if (numClasses > 0) {
      final logits = List<double>.filled(numClasses, 0.0);
      double maxLogit = double.negativeInfinity;

      for (int c = 0; c < numClasses; c++) {
        double z = c < _intercept.length ? _intercept[c] : 0.0;
        final row = _coef[c];
        tfidfVec.forEach((idx, xVal) {
          if (idx < row.length) {
            z += row[idx] * xVal;
          }
        });
        logits[c] = z;
        if (z > maxLogit) maxLogit = z;
      }

      final probs = List<double>.filled(numClasses, 0.0);
      double expSum = 0.0;
      for (int c = 0; c < numClasses; c++) {
        final e = math.exp(logits[c] - maxLogit);
        probs[c] = e;
        expSum += e;
      }

      int bestClassIdx = 0;
      maxProb = 0.0;
      for (int c = 0; c < numClasses; c++) {
        final p = expSum > 0.0 ? probs[c] / expSum : (1.0 / numClasses);
        probs[c] = p;
        if (p > maxProb) {
          maxProb = p;
          bestClassIdx = c;
        }
      }
      predictedIntent = _classes[bestClassIdx];
    }

    // 7. Safety Gate 3: Probability threshold check (0.30)
    if (maxProb < _safetyGateThreshold && !normResult.hasFingerspellingRun) {
      return CamsResult(
        decision: CamsDecision.requestClarification,
        intent: predictedIntent,
        confidence: maxProb,
        normalizedTokens: normalized,
        canonicalConceptIds: normResult.canonicalConceptIds,
        clarificationOptions: CamsCanonicalFrameResolver.buildClarifications(
          normalizedTokens: normalized,
          location: resolvedLoc,
          role: resolvedRole,
          topIntent: predictedIntent,
        ),
        reason: 'BELOW_SAFETY_THRESHOLD',
        location: resolvedLoc,
        role: resolvedRole,
      );
    }

    // 8. Compositional Realizer (ID, EN, AR) with Anti Context-Leakage
    final frame = realizer.realize(
      intent: predictedIntent,
      canonicalConceptIds: normResult.canonicalConceptIds,
      fingerspelledNames: normResult.fingerspelledNamesTitle,
    );

    return CamsResult(
      decision: CamsDecision.proceedTranslate,
      intent: predictedIntent,
      confidence: maxProb,
      normalizedTokens: normalized,
      canonicalConceptIds: normResult.canonicalConceptIds,
      fingerspelledNames: normResult.fingerspelledNamesTitle,
      idC0: frame.idC0,
      idC3: frame.idC3,
      enText: frame.enText,
      arText: frame.arText,
      reason: 'OK',
      location: resolvedLoc,
      role: resolvedRole,
    );
  }
}
