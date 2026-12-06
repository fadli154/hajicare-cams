import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Represents a single official MotionGRU (BISINDO/SIBI) vocabulary entry
/// from `assets/cams/CAMS_Token_To_ID_Mapping.json`.
class CamsTokenEntry {
  final String tokenId;
  final String sourceSystem;
  final String originalLabel;
  final String normalizedLabel;
  final String canonicalConceptId;
  final String tokenType; // 'LETTER', 'WORD', 'PHRASE'
  final int motionGruClassIndex;
  final String validationStatus;

  const CamsTokenEntry({
    required this.tokenId,
    required this.sourceSystem,
    required this.originalLabel,
    required this.normalizedLabel,
    required this.canonicalConceptId,
    required this.tokenType,
    required this.motionGruClassIndex,
    required this.validationStatus,
  });

  bool get isLetter => tokenType == 'LETTER';
  bool get isWord => tokenType == 'WORD';
  bool get isPhrase => tokenType == 'PHRASE';

  factory CamsTokenEntry.fromJson(Map<String, dynamic> json) {
    return CamsTokenEntry(
      tokenId: (json['token_id'] ?? '').toString(),
      sourceSystem: (json['source_system'] ?? '').toString().toUpperCase(),
      originalLabel: (json['original_label'] ?? '').toString(),
      normalizedLabel: (json['normalized_label'] ?? '').toString().toUpperCase(),
      canonicalConceptId:
          (json['canonical_concept_id'] ?? '').toString().toUpperCase(),
      tokenType: (json['token_type'] ?? 'WORD').toString().toUpperCase(),
      motionGruClassIndex: (json['motiongru_class_index'] as num?)?.toInt() ?? 0,
      validationStatus: (json['validation_status'] ?? 'VERIFIED').toString(),
    );
  }
}

/// Result of normalizing and validating a sequence of raw input tokens against
/// `CAMS_Token_To_ID_Mapping.json`, including contiguous fingerspelling detection.
class CamsTokenNormalizationResult {
  final List<CamsTokenEntry> mappedTokens;
  final List<String> normalizedLabels;
  final List<String> canonicalConceptIds;
  final List<String> oovTokens;
  final List<String> fingerspelledRunsUpper;
  final List<String> fingerspelledNamesTitle;
  final bool isPureLetterInput;
  final bool hasFingerspellingRun;
  final bool hasNonLetterTokens;

  const CamsTokenNormalizationResult({
    required this.mappedTokens,
    required this.normalizedLabels,
    required this.canonicalConceptIds,
    required this.oovTokens,
    required this.fingerspelledRunsUpper,
    required this.fingerspelledNamesTitle,
    required this.isPureLetterInput,
    required this.hasFingerspellingRun,
    required this.hasNonLetterTokens,
  });

  bool get hasOov => oovTokens.isNotEmpty;
  bool get isMixedWordAndFingerspelling =>
      hasNonLetterTokens && hasFingerspellingRun;
}

/// Case-insensitive token normalizer and fingerspelling detector backed by
/// `assets/cams/CAMS_Token_To_ID_Mapping.json`.
class CamsTokenMapper {
  static const String kDefaultAssetPath =
      'assets/cams/CAMS_Token_To_ID_Mapping.json';

  final Map<String, CamsTokenEntry> _byCompositeKey = {};
  final Map<String, CamsTokenEntry> _byLookupKey = {};
  final Set<String> _validNormalizedLabels = {};

  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;
  Set<String> get validNormalizedLabels => _validNormalizedLabels;

  Future<void> ensureLoaded({String assetPath = kDefaultAssetPath}) async {
    if (_isLoaded) return;
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    loadFromJsonMap(decoded);
  }

  void loadFromJsonMap(Map<String, dynamic> data) {
    _byCompositeKey.clear();
    _byLookupKey.clear();
    _validNormalizedLabels.clear();

    CamsTokenEntry? canonicalMinum;

    // First pass: parse all entries and find canonical MINUM entry.
    final parsedEntries = <String, CamsTokenEntry>{};
    data.forEach((rawKey, rawValue) {
      if (rawValue is Map<String, dynamic>) {
        final entry = CamsTokenEntry.fromJson(rawValue);
        parsedEntries[rawKey] = entry;
        if (entry.normalizedLabel == 'MINUM' &&
            entry.canonicalConceptId == 'CONCEPT_MINUM') {
          canonicalMinum ??= entry;
        }
      }
    });

    canonicalMinum ??= const CamsTokenEntry(
      tokenId: 'TOK_BIS_031',
      sourceSystem: 'BISINDO',
      originalLabel: 'Minum',
      normalizedLabel: 'MINUM',
      canonicalConceptId: 'CONCEPT_MINUM',
      tokenType: 'WORD',
      motionGruClassIndex: 30,
      validationStatus: 'VERIFIED',
    );

    // Second pass: index entries, remapping MINUM_OLD -> MINUM as required by v4 spec.
    parsedEntries.forEach((rawKey, entry) {
      final isMinumOld = entry.normalizedLabel == 'MINUM_OLD' ||
          entry.canonicalConceptId == 'CONCEPT_MINUM_OLD_UNVERIFIED';
      final effective = isMinumOld ? canonicalMinum! : entry;

      final compositeUpper = _collapseSpaces(rawKey).toUpperCase();
      _byCompositeKey[compositeUpper] = effective;

      final origUpper = _collapseSpaces(entry.originalLabel).toUpperCase();
      final origUnderscore = _toUpperSnake(entry.originalLabel);
      final normUpper = entry.normalizedLabel.toUpperCase();
      final conceptUpper = entry.canonicalConceptId.toUpperCase();

      _byLookupKey[origUpper] = effective;
      _byLookupKey[origUnderscore] = effective;
      _byLookupKey[normUpper] = effective;
      _byLookupKey[conceptUpper] = effective;
      _byLookupKey[effective.normalizedLabel] = effective;
      _byLookupKey[effective.canonicalConceptId] = effective;

      _validNormalizedLabels.add(effective.normalizedLabel);
    });

    // Explicit legacy aliases for MINUM_OLD -> MINUM
    _byLookupKey['MINUM_OLD'] = canonicalMinum!;
    _byLookupKey['MINUM OLD'] = canonicalMinum!;
    _byLookupKey['CONCEPT_MINUM_OLD_UNVERIFIED'] = canonicalMinum!;

    _isLoaded = true;
  }

  /// Resolves a single raw token from MotionGRU (e.g. `"Apa Kabar"`, `"Terima Kasih"`,
  /// `"BISINDO::Minum_old"`, `"SIBI::Polisi"`, `"f"`, `"AKU"`).
  /// Multi-word phrases like `"Apa Kabar"` and `"Terima Kasih"` are kept intact.
  /// Returns `null` if the token is outside the official MotionGRU dictionary.
  CamsTokenEntry? resolveToken(String rawToken) {
    final collapsed = _collapseSpaces(rawToken);
    if (collapsed.isEmpty) return null;

    final upper = collapsed.toUpperCase();

    // 1. Check composite key `SYSTEM::Label`
    if (upper.contains('::')) {
      final direct = _byCompositeKey[upper];
      if (direct != null) return direct;
      final parts = upper.split('::');
      if (parts.length == 2) {
        final labelPart = parts[1].trim();
        final byCompositeSnake =
            _byCompositeKey['${parts[0].trim()}::${_toUpperSnake(labelPart)}'];
        if (byCompositeSnake != null) return byCompositeSnake;
        return _resolveUnprefixed(labelPart);
      }
    }

    return _resolveUnprefixed(upper);
  }

  CamsTokenEntry? _resolveUnprefixed(String upper) {
    if (upper == 'MINUM_OLD' || upper == 'MINUM OLD') {
      return _byLookupKey['MINUM'];
    }
    final direct = _byLookupKey[upper];
    if (direct != null) return direct;

    final snake = _toUpperSnake(upper);
    if (snake == 'MINUM_OLD') {
      return _byLookupKey['MINUM'];
    }
    return _byLookupKey[snake];
  }

  /// Normalizes a sequence of raw gloss tokens, detects OOV items, and extracts
  /// contiguous fingerspelling runs (>= 2 consecutive `LETTER` tokens).
  CamsTokenNormalizationResult analyzeSequence(List<String> rawTokens) {
    final mapped = <CamsTokenEntry>[];
    final normalizedLabels = <String>[];
    final conceptIds = <String>[];
    final oov = <String>[];

    for (final raw in rawTokens) {
      final cleaned = _collapseSpaces(raw);
      if (cleaned.isEmpty) continue;

      final entry = resolveToken(cleaned);
      if (entry == null) {
        final oovLabel = _toUpperSnake(cleaned);
        oov.add(oovLabel.isNotEmpty ? oovLabel : cleaned.toUpperCase());
        normalizedLabels.add(
          oovLabel.isNotEmpty ? oovLabel : cleaned.toUpperCase(),
        );
      } else {
        mapped.add(entry);
        normalizedLabels.add(entry.normalizedLabel);
        conceptIds.add(entry.canonicalConceptId);
      }
    }

    // Detect contiguous runs of >= 2 LETTER tokens
    final runsUpper = <String>[];
    final runsTitle = <String>[];
    final currentRun = <String>[];

    void flushLetterRun() {
      if (currentRun.length >= 2) {
        final joinedUpper = currentRun.join().toUpperCase();
        runsUpper.add(joinedUpper);
        runsTitle.add(_toTitleCase(joinedUpper));
      }
      currentRun.clear();
    }

    for (final token in mapped) {
      if (token.isLetter) {
        currentRun.add(token.normalizedLabel);
      } else {
        flushLetterRun();
      }
    }
    flushLetterRun();

    final isPureLetters =
        mapped.isNotEmpty && oov.isEmpty && mapped.every((t) => t.isLetter);
    final hasNonLetters = mapped.any((t) => !t.isLetter);

    return CamsTokenNormalizationResult(
      mappedTokens: mapped,
      normalizedLabels: normalizedLabels,
      canonicalConceptIds: conceptIds,
      oovTokens: oov,
      fingerspelledRunsUpper: runsUpper,
      fingerspelledNamesTitle: runsTitle,
      isPureLetterInput: isPureLetters,
      hasFingerspellingRun: runsUpper.isNotEmpty,
      hasNonLetterTokens: hasNonLetters,
    );
  }

  static String _collapseSpaces(String input) {
    return input.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String _toUpperSnake(String input) {
    return input
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static String _toTitleCase(String upperWord) {
    if (upperWord.isEmpty) return '';
    if (upperWord.length == 1) return upperWord.toUpperCase();
    return upperWord[0].toUpperCase() + upperWord.substring(1).toLowerCase();
  }
}
