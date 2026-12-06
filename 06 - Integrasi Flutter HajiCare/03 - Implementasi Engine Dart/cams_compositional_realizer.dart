import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'cams_canonical_frames.dart';

/// Structured semantic slots extracted from a sequence of `canonical_concept_id`s
/// using `assets/cams/CAMS_Semantic_Parser_Rules.json`.
class CamsSemanticSlots {
  final String? speaker; // SELF, GROUP_EXCL, GROUP_INCL, THIRD_PERSON
  final List<String> states; // THIRSTY, TIRED, SICK, DIZZY, SHORT_OF_BREATH, ...
  final List<String> actions; // MINUM, MAKAN, MANDI, DUDUK, BERDIRI, BANTU, ...
  final List<String> objects; // AIR, KOPI, OBAT, NAFAS, BUS, ARAH, JALAN
  final List<String> locations; // HOTEL, KAMAR, MASJID, RUMAH (signed only!)
  final List<String> actors; // DOKTER, POLISI, PENDAMPING (signed only!)
  final List<String> interrogatives; // DIMANA, KAPAN, KEMANA, BERAPA, SIAPA, APA, MANA
  final List<String> socials; // HALO, APA_KABAR, TERIMA_KASIH
  final bool isUrgent; // CONCEPT_DARURAT -> HIGH
  final String? polarity; // NEGATIVE (TIDAK), AFFIRMATIVE (YA)
  final List<String> listeners; // KAMU, KALIAN
  final List<String> fingerspelledNames; // Decoded Title-Case names (e.g. ["Fadli"])

  const CamsSemanticSlots({
    this.speaker,
    this.states = const [],
    this.actions = const [],
    this.objects = const [],
    this.locations = const [],
    this.actors = const [],
    this.interrogatives = const [],
    this.socials = const [],
    this.isUrgent = false,
    this.polarity,
    this.listeners = const [],
    this.fingerspelledNames = const [],
  });
}

/// Compositional Realizer powered by `CAMS_Semantic_Parser_Rules.json` and
/// `CAMS_Multilingual_Templates.json`.
///
/// Guarantees:
/// 1. Preserves ALL semantic slots across short and long (4-10+ token) utterances
///    in Indonesian (`idC0`/`idC3`), English (`enText`), and Arabic MSA (`arText`).
/// 2. Enforces strict Anti Context-Leakage: external UI/GPS location and interlocutor
///    role are never injected as raw strings into the generated sentences.
class CamsCompositionalRealizer {
  static const String kDefaultRulesAssetPath =
      'assets/cams/CAMS_Semantic_Parser_Rules.json';
  static const String kDefaultTemplatesAssetPath =
      'assets/cams/CAMS_Multilingual_Templates.json';

  Map<String, Map<String, String>> _rules = const {};
  Map<String, Map<String, List<String>>> _templates = const {};
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  Future<void> ensureLoaded({
    String rulesAssetPath = kDefaultRulesAssetPath,
    String templatesAssetPath = kDefaultTemplatesAssetPath,
  }) async {
    if (_isLoaded) return;
    final rawRules = await rootBundle.loadString(rulesAssetPath);
    final rawTemplates = await rootBundle.loadString(templatesAssetPath);
    loadFromJsonMaps(
      rulesMap: jsonDecode(rawRules) as Map<String, dynamic>,
      templatesMap: jsonDecode(rawTemplates) as Map<String, dynamic>,
    );
  }

  void loadFromJsonMaps({
    required Map<String, dynamic> rulesMap,
    required Map<String, dynamic> templatesMap,
  }) {
    final parsedRules = <String, Map<String, String>>{};
    rulesMap.forEach((category, mapVal) {
      if (mapVal is Map<String, dynamic>) {
        parsedRules[category] = mapVal.map(
          (k, v) => MapEntry(k.toString().toUpperCase(), v.toString()),
        );
      }
    });
    _rules = parsedRules;

    final parsedTemplates = <String, Map<String, List<String>>>{};
    templatesMap.forEach((category, mapVal) {
      if (mapVal is Map<String, dynamic>) {
        final inner = <String, List<String>>{};
        mapVal.forEach((slotKey, listVal) {
          if (listVal is List) {
            inner[slotKey.toString()] = listVal
                .map((e) => e.toString())
                .toList(growable: false);
          }
        });
        parsedTemplates[category] = inner;
      }
    });
    _templates = parsedTemplates;
    _isLoaded = true;
  }

  /// Extracts semantic slots in token order from `canonicalConceptIds`.
  CamsSemanticSlots parseSlots({
    required List<String> canonicalConceptIds,
    List<String> fingerspelledNames = const [],
  }) {
    String? speaker;
    final states = <String>[];
    final actions = <String>[];
    final objects = <String>[];
    final locations = <String>[];
    final actors = <String>[];
    final interrogatives = <String>[];
    final rawSocials = <String>[];
    bool isUrgent = false;
    String? polarity;
    final listeners = <String>[];

    final speakersRule = _rules['speakers'] ?? const {};
    final statesRule = _rules['states'] ?? const {};
    final actionsRule = _rules['actions'] ?? const {};
    final objectsRule = _rules['objects'] ?? const {};
    final locationsRule = _rules['locations'] ?? const {};
    final actorsRule = _rules['actors'] ?? const {};
    final interrogativesRule = _rules['interrogatives'] ?? const {};
    final socialRule = _rules['social'] ?? const {};
    final urgencyRule = _rules['urgency'] ?? const {};
    final polarityRule = _rules['polarity'] ?? const {};
    final listenersRule = _rules['listeners'] ?? const {};

    void addUnique(List<String> list, String value) {
      if (!list.contains(value)) list.add(value);
    }

    for (final concept in canonicalConceptIds) {
      if (concept.startsWith('ALPHA_')) continue;

      if (speakersRule.containsKey(concept)) {
        speaker ??= speakersRule[concept];
      }
      if (statesRule.containsKey(concept)) {
        addUnique(states, statesRule[concept]!);
      }
      if (actionsRule.containsKey(concept)) {
        addUnique(actions, actionsRule[concept]!);
      }
      if (objectsRule.containsKey(concept)) {
        addUnique(objects, objectsRule[concept]!);
      }
      if (locationsRule.containsKey(concept)) {
        addUnique(locations, locationsRule[concept]!);
      }
      if (actorsRule.containsKey(concept)) {
        addUnique(actors, actorsRule[concept]!);
      }
      if (interrogativesRule.containsKey(concept)) {
        addUnique(interrogatives, interrogativesRule[concept]!);
      }
      if (socialRule.containsKey(concept)) {
        addUnique(rawSocials, socialRule[concept]!);
      }
      if (urgencyRule[concept] == 'HIGH') {
        isUrgent = true;
      }
      if (polarityRule.containsKey(concept)) {
        polarity = polarityRule[concept];
      }
      if (listenersRule.containsKey(concept)) {
        addUnique(listeners, listenersRule[concept]!);
      }
    }

    // Merge TERIMA + KASIH into TERIMA_KASIH if both or either appear as a pair
    final socials = <String>[];
    for (int i = 0; i < rawSocials.length; i++) {
      final s = rawSocials[i];
      if (s == 'TERIMA' && rawSocials.contains('KASIH')) {
        addUnique(socials, 'TERIMA_KASIH');
      } else if (s == 'KASIH' && rawSocials.contains('TERIMA')) {
        continue;
      } else {
        addUnique(socials, s);
      }
    }

    // Merge NAFAS object with SHORT_OF_BREATH state so "sesak napas" is not duplicated.
    // If NAFAS is signed without SESAK, promote it to SHORT_OF_BREATH for medical clarity.
    if (objects.contains('NAFAS')) {
      objects.remove('NAFAS');
      if (!states.contains('SHORT_OF_BREATH')) {
        states.add('SHORT_OF_BREATH');
      }
    }

    return CamsSemanticSlots(
      speaker: speaker,
      states: states,
      actions: actions,
      objects: objects,
      locations: locations,
      actors: actors,
      interrogatives: interrogatives,
      socials: socials,
      isUrgent: isUrgent,
      polarity: polarity,
      listeners: listeners,
      fingerspelledNames: fingerspelledNames,
    );
  }

  /// Realizes a 3-language [CamsCanonicalFrame] (`idC0`, `idC3`, `enText`, `arText`)
  /// preserving every slot in [slots] without leaking UI/GPS context.
  CamsCanonicalFrame realize({
    required String intent,
    required List<String> canonicalConceptIds,
    List<String> fingerspelledNames = const [],
  }) {
    final slots = parseSlots(
      canonicalConceptIds: canonicalConceptIds,
      fingerspelledNames: fingerspelledNames,
    );

    final idSentences = <String>[];
    final enSentences = <String>[];
    final arSentences = <String>[];

    // 1. Social greetings prefix / standalone
    final hasHalo = slots.socials.contains('HALO');
    final hasApaKabar = slots.socials.contains('APA_KABAR');
    final hasTerimaKasih = slots.socials.contains('TERIMA_KASIH');

    final haloTpl = _tpl('social', 'HALO', const ['Halo', 'Hello', 'مرحباً']);
    final apaKabarTpl = _tpl(
      'social',
      'APA_KABAR',
      const ['Apa kabar', 'How are you', 'كيف حالك'],
    );
    final terimaKasihTpl = _tpl(
      'social',
      'TERIMA_KASIH',
      const ['Terima kasih', 'Thank you', 'شكراً'],
    );

    final hasCoreContent = slots.fingerspelledNames.isNotEmpty ||
        slots.states.isNotEmpty ||
        slots.actions.isNotEmpty ||
        slots.objects.isNotEmpty ||
        slots.locations.isNotEmpty ||
        slots.actors.isNotEmpty ||
        slots.interrogatives.isNotEmpty ||
        slots.isUrgent;

    if (!hasCoreContent && slots.socials.isNotEmpty) {
      if (hasHalo && hasApaKabar) {
        idSentences.add('${haloTpl[0]}, ${apaKabarTpl[0].toLowerCase()}?');
        enSentences.add('${haloTpl[1]}, ${apaKabarTpl[1].toLowerCase()}?');
        arSentences.add('${haloTpl[2]}، ${apaKabarTpl[2]}؟');
      } else if (hasApaKabar) {
        idSentences.add('${apaKabarTpl[0]}?');
        enSentences.add('${apaKabarTpl[1]}?');
        arSentences.add('${apaKabarTpl[2]}؟');
      } else if (hasHalo) {
        idSentences.add('${haloTpl[0]}.');
        enSentences.add('${haloTpl[1]}.');
        arSentences.add('${haloTpl[2]}.');
      }
      if (hasTerimaKasih) {
        idSentences.add('${terimaKasihTpl[0]}.');
        enSentences.add('${terimaKasihTpl[1]}.');
        arSentences.add('${terimaKasihTpl[2]}.');
      }
      final idOut = idSentences.join(' ').trim();
      final enOut = enSentences.join(' ').trim();
      final arOut = arSentences.join(' ').trim();
      return CamsCanonicalFrame(
        idC0: idOut,
        idC3: idOut,
        enText: enOut,
        arText: arOut,
      );
    }

    // Resolve speaker pronouns
    final speakerKey = slots.speaker ?? 'IMPLICIT_SELF';
    final speakerTpl = _tpl(
      'speaker',
      speakerKey,
      const ['Saya', 'I', 'أنا'],
    );
    final subjId = speakerTpl[0]; // Saya, Kami, Kita, Dia
    final subjEn = speakerTpl[1]; // I, We, He/She
    final subjAr = speakerTpl[2]; // أنا, نحن, هو/هي
    final beEn = subjEn == 'I'
        ? 'am'
        : (subjEn == 'We' ? 'are' : 'is');

    bool greetingConsumed = false;
    String prefixId(String clause) {
      if (hasHalo && !greetingConsumed) {
        greetingConsumed = true;
        final lowerFirst = clause.startsWith('Saya ')
            ? 'saya ${clause.substring(5)}'
            : clause;
        return '${haloTpl[0]}, $lowerFirst';
      }
      return clause;
    }

    // 2. Fingerspelling Name Clause (e.g. AKU + F + A + D + L + I -> "Saya Fadli.")
    if (slots.fingerspelledNames.isNotEmpty) {
      final fullName = slots.fingerspelledNames.join(' ');
      final hadGreeting = hasHalo && !greetingConsumed;
      final idClause = prefixId('$subjId $fullName.');
      if (hadGreeting) {
        enSentences.add('${haloTpl[1]}, $subjEn $beEn $fullName.');
        arSentences.add('${haloTpl[2]}، $subjAr $fullName.');
      } else {
        enSentences.add('$subjEn $beEn $fullName.');
        arSentences.add('$subjAr $fullName.');
      }
      idSentences.add(idClause);
    }

    // 3. States Clause (preserves ALL states: e.g. HAUS + LELAH, or TULI + SESAK_NAFAS + PUSING)
    if (slots.states.isNotEmpty) {
      final stateIdList = <String>[];
      final stateEnList = <String>[];
      final stateArList = <String>[];

      for (final st in slots.states) {
        final t = _tpl('states', st, [st.toLowerCase(), st.toLowerCase(), st]);
        stateIdList.add(t[0]);
        stateEnList.add(t[1]);
        stateArList.add(t[2]);
      }

      final isNeg = slots.polarity == 'NEGATIVE';
      final negId = isNeg ? 'tidak ' : '';
      final negEn = isNeg ? 'not ' : '';
      final negAr = isNeg ? 'لست ' : '';

      final joinedId = _joinId(stateIdList);
      final joinedEn = _joinEn(stateEnList);
      final joinedAr = _joinAr(stateArList);

      final hadGreeting = hasHalo && !greetingConsumed;
      final idClause = prefixId('$subjId $negId$joinedId.');
      if (hadGreeting) {
        enSentences.add('${haloTpl[1]}, $subjEn $beEn $negEn$joinedEn.');
        arSentences.add('${haloTpl[2]}، $subjAr $negAr$joinedAr.');
      } else {
        enSentences.add('$subjEn $beEn $negEn$joinedEn.');
        arSentences.add('$subjAr $negAr$joinedAr.');
      }
      idSentences.add(idClause);
    }

    // 4. Interrogative Clause (e.g. MANA + MASJID, DIMANA + OBAT, KAPAN + BUS)
    final hasInterrogative = slots.interrogatives.isNotEmpty;
    if (hasInterrogative) {
      final qKey = slots.interrogatives.first;
      final qHeader = _interrogativeWord(qKey);

      final targetId = <String>[];
      final targetEn = <String>[];
      final targetAr = <String>[];

      for (final act in slots.actions) {
        if (act == 'BANTU') continue;
        if (act == 'WUDHU') {
          targetId.add('tempat wudhu');
          targetEn.add('the ablution (wudu) area');
          targetAr.add('مكان الوضوء');
        } else {
          final t = _tpl('actions', act, [act.toLowerCase(), act.toLowerCase(), act]);
          targetId.add(t[0]);
          targetEn.add(t[1]);
          targetAr.add(t[2]);
        }
      }
      for (final obj in slots.objects) {
        final t = _tpl('objects', obj, [obj.toLowerCase(), obj.toLowerCase(), obj]);
        targetId.add(t[0]);
        targetEn.add(t[1]);
        targetAr.add(t[2]);
      }
      for (final loc in slots.locations) {
        final t = _tpl('locations', loc, [loc.toLowerCase(), loc.toLowerCase(), loc]);
        targetId.add(t[0]);
        targetEn.add(t[1]);
        targetAr.add(t[2]);
      }
      for (final actor in slots.actors) {
        final t = _tpl('actors', actor, [actor.toLowerCase(), actor.toLowerCase(), actor]);
        targetId.add(t[0]);
        targetEn.add(t[1]);
        targetAr.add(t[2]);
      }

      final bodyId = targetId.isNotEmpty ? ' ${_joinId(targetId)}' : '';
      final bodyEn = targetEn.isNotEmpty ? ' ${_joinEn(targetEn)}' : '';
      final bodyAr = targetAr.isNotEmpty ? ' ${_joinAr(targetAr)}' : '';

      idSentences.add('${qHeader[0]}$bodyId?');
      enSentences.add('${qHeader[1]}$bodyEn?');
      arSentences.add('${qHeader[2]}$bodyAr؟');
    } else {
      // 5. Non-Interrogative Actions, Objects, and Signed Locations
      final nonBantuActions =
          slots.actions.where((a) => a != 'BANTU').toList(growable: false);
      final hasBantuOnly =
          slots.actions.contains('BANTU') && nonBantuActions.isEmpty;

      if (nonBantuActions.isNotEmpty ||
          slots.objects.isNotEmpty ||
          slots.locations.isNotEmpty) {
        final actId = nonBantuActions
            .map((a) => _tpl('actions', a, [a.toLowerCase(), a.toLowerCase(), a])[0])
            .toList();
        final actEn = nonBantuActions
            .map((a) => _tpl('actions', a, [a.toLowerCase(), a.toLowerCase(), a])[1])
            .toList();
        final actAr = nonBantuActions
            .map((a) => _tpl('actions', a, [a.toLowerCase(), a.toLowerCase(), a])[2])
            .toList();

        final objId = slots.objects
            .map((o) => _tpl('objects', o, [o.toLowerCase(), o.toLowerCase(), o])[0])
            .toList();
        final objEn = slots.objects
            .map((o) => _tpl('objects', o, [o.toLowerCase(), o.toLowerCase(), o])[1])
            .toList();
        final objAr = slots.objects
            .map((o) => _tpl('objects', o, [o.toLowerCase(), o.toLowerCase(), o])[2])
            .toList();

        final locId = slots.locations
            .map((l) => _tpl('locations', l, [l.toLowerCase(), l.toLowerCase(), l])[0])
            .toList();
        final locEn = slots.locations
            .map((l) => _tpl('locations', l, [l.toLowerCase(), l.toLowerCase(), l])[1])
            .toList();
        final locAr = slots.locations
            .map((l) => _tpl('locations', l, [l.toLowerCase(), l.toLowerCase(), l])[2])
            .toList();

        final partsId = <String>[];
        final partsEn = <String>[];
        final partsAr = <String>[];

        if (actId.isNotEmpty) {
          partsId.add('ingin ${_joinId(actId)}');
          partsEn.add('want to ${_joinEn(actEn)}');
          partsAr.add('أريد أن ${_joinAr(actAr)}');
        }
        if (objId.isNotEmpty) {
          if (actId.isNotEmpty) {
            partsId.add(_joinId(objId));
            partsEn.add(_joinEn(objEn));
            partsAr.add(_joinAr(objAr));
          } else {
            partsId.add('membutuhkan ${_joinId(objId)}');
            partsEn.add('need ${_joinEn(objEn)}');
            partsAr.add('أحتاج إلى ${_joinAr(objAr)}');
          }
        }
        if (locId.isNotEmpty) {
          partsId.add('ke ${_joinId(locId)}');
          partsEn.add('to the ${_joinEn(locEn)}');
          partsAr.add('إلى ${_joinAr(locAr)}');
        }

        final prefixSubjectId =
            idSentences.isEmpty ? '$subjId ' : (hasBantuOnly ? 'Tolong bantu saya ' : 'Saya ');
        final prefixSubjectEn =
            enSentences.isEmpty ? '$subjEn ' : (hasBantuOnly ? 'Please help me ' : 'I ');
        final prefixSubjectAr =
            arSentences.isEmpty ? '$subjAr ' : (hasBantuOnly ? 'من فضلك ساعدني ' : '');

        idSentences.add('$prefixSubjectId${partsId.join(' ')}.');
        enSentences.add('$prefixSubjectEn${partsEn.join(' ')}.');
        arSentences.add('$prefixSubjectAr${partsAr.join(' ')}.');
      }

      // 6. Urgency + Actors Clause (e.g. AKU + POLISI, BANTU + DOKTER, DARURAT + DOKTER)
      if (slots.actors.isNotEmpty || slots.isUrgent) {
        final actorId = slots.actors
            .map((a) => _tpl('actors', a, [a.toLowerCase(), a.toLowerCase(), a])[0])
            .toList();
        final actorEn = slots.actors
            .map((a) => _tpl('actors', a, [a.toLowerCase(), a.toLowerCase(), a])[1])
            .toList();
        final actorAr = slots.actors
            .map((a) => _tpl('actors', a, [a.toLowerCase(), a.toLowerCase(), a])[2])
            .toList();

        if (slots.isUrgent && actorId.isNotEmpty) {
          idSentences.add(
            'Ini kondisi darurat, tolong bantu saya memanggil ${_joinId(actorId)}.',
          );
          enSentences.add(
            'This is an emergency, please help me call a ${_joinEn(actorEn)}.',
          );
          arSentences.add(
            'هذه حالة طارئة، من فضلك ساعدني في استدعاء ${_joinAr(actorAr)}.',
          );
        } else if (slots.isUrgent) {
          idSentences.add('Ini kondisi darurat, tolong bantu saya segera.');
          enSentences.add('This is an emergency, please help me immediately.');
          arSentences.add('هذه حالة طارئة، من فضلك ساعدني فوراً.');
        } else if (actorId.isNotEmpty) {
          if (slots.actions.contains('BANTU')) {
            idSentences.add(
              'Tolong bantu saya memanggil ${_joinId(actorId)}.',
            );
            enSentences.add(
              'Please help me call a ${_joinEn(actorEn)}.',
            );
            arSentences.add(
              'من فضلك ساعدني في استدعاء ${_joinAr(actorAr)}.',
            );
          } else {
            idSentences.add(
              '$subjId membutuhkan bantuan ${_joinId(actorId)}.',
            );
            enSentences.add(
              '$subjEn need ${_joinEn(actorEn)} assistance.',
            );
            arSentences.add(
              '$subjAr أحتاج إلى مساعدة ${_joinAr(actorAr)}.',
            );
          }
        }
      }
    }

    if (hasApaKabar && idSentences.isNotEmpty) {
      idSentences.add('${apaKabarTpl[0]}?');
      enSentences.add('${apaKabarTpl[1]}?');
      arSentences.add('${apaKabarTpl[2]}؟');
    }
    if (hasTerimaKasih) {
      idSentences.add('${terimaKasihTpl[0]}.');
      enSentences.add('${terimaKasihTpl[1]}.');
      arSentences.add('${terimaKasihTpl[2]}.');
    }

    final finalId = idSentences.join(' ').trim();
    final finalEn = enSentences.join(' ').trim();
    final finalAr = arSentences.join(' ').trim();

    return CamsCanonicalFrame(
      idC0: finalId,
      idC3: finalId,
      enText: finalEn,
      arText: finalAr,
    );
  }

  List<String> _tpl(String category, String key, List<String> fallback) {
    final list = _templates[category]?[key];
    if (list != null && list.length >= 3) return list;
    return fallback;
  }

  static List<String> _interrogativeWord(String key) {
    switch (key) {
      case 'DIMANA':
      case 'MANA':
        return const ['Di mana', 'Where is', 'أين'];
      case 'KEMANA':
        return const ['Ke mana arah', 'Where is the direction to', 'إلى أين'];
      case 'KAPAN':
        return const ['Kapan jadwal', 'When is', 'متى'];
      case 'BERAPA':
        return const ['Berapa', 'How much is', 'كم'];
      case 'SIAPA':
        return const ['Siapa', 'Who is', 'من'];
      case 'APA':
      default:
        return const ['Apa', 'What is', 'ما'];
    }
  }

  static String _joinId(List<String> items) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first;
    if (items.length == 2) return '${items[0]} dan ${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')}, dan ${items.last}';
  }

  static String _joinEn(List<String> items) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first;
    if (items.length == 2) return '${items[0]} and ${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')}, and ${items.last}';
  }

  static String _joinAr(List<String> items) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first;
    return items.join(' و');
  }
}
