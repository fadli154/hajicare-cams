/// Context enums (8 Hajj locations & 6 interlocutor roles), decision states,
/// and context-aware clarification builder for the offline CAMS NLP v4 Full engine.
enum CamsDecision {
  proceedTranslate,
  requestClarification,
  rejectOov;

  String get wireCode {
    switch (this) {
      case CamsDecision.proceedTranslate:
        return 'PROCEED_TRANSLATE';
      case CamsDecision.requestClarification:
        return 'REQUEST_CLARIFICATION';
      case CamsDecision.rejectOov:
        return 'REJECT_OOV';
    }
  }
}

/// The 8 Hajj locations trained in `cams_v4_offline_weights_colab.json` (`LOC_<tokenKey>`).
enum CamsLocation {
  unknown(
    tokenKey: 'UNKNOWN',
    labelId: 'Lokasi Umum',
    labelEn: 'General Location',
    shortId: 'Pilih Lokasi',
    shortEn: 'Select Location',
    latitude: null,
    longitude: null,
  ),
  areaTawafMasjidilHaram(
    tokenKey: 'AREA_TAWAF_MASJIDIL_HARAM',
    labelId: 'Area Tawaf Masjidil Haram',
    labelEn: 'Tawaf Area - Masjid al-Haram',
    shortId: 'Area Tawaf',
    shortEn: 'Tawaf Area',
    latitude: 21.4225,
    longitude: 39.8262,
  ),
  pintu79MasjidilHaram(
    tokenKey: 'PINTU_79_MASJIDIL_HARAM',
    labelId: 'Pintu 79 Masjidil Haram (King Fahd)',
    labelEn: 'Gate 79 - Masjid al-Haram',
    shortId: 'Pintu 79 Haram',
    shortEn: 'Gate 79 Haram',
    latitude: 21.4216,
    longitude: 39.8246,
  ),
  bukitSafaMarwah(
    tokenKey: 'BUKIT_SAFA_MARWAH_SA_I_',
    labelId: "Bukit Safa & Marwah (Sa'i)",
    labelEn: "Safa & Marwah Hills (Sa'i)",
    shortId: "Safa - Marwah",
    shortEn: "Safa - Marwah",
    latitude: 21.4233,
    longitude: 39.8273,
  ),
  hotelPemondokanMakkah(
    tokenKey: 'HOTEL_PEMONDOKAN_MAKKAH',
    labelId: 'Hotel Pemondokan Makkah',
    labelEn: 'Makkah Pilgrim Hotel',
    shortId: 'Hotel Makkah',
    shortEn: 'Makkah Hotel',
    latitude: 21.4180,
    longitude: 39.8550,
  ),
  terminalBusShalawatSyibAmir(
    tokenKey: 'TERMINAL_BUS_SHALAWAT_SYIB_AMIR',
    labelId: 'Terminal Bus Shalawat Syib Amir',
    labelEn: 'Syib Amir Shalawat Bus Terminal',
    shortId: 'Terminal Syib Amir',
    shortEn: 'Syib Amir Terminal',
    latitude: 21.4285,
    longitude: 39.8325,
  ),
  klinikSektorMina(
    tokenKey: 'KLINIK_SEKTOR_MINA',
    labelId: 'Klinik Kesehatan Sektor Mina',
    labelEn: 'Mina Sector Medical Clinic',
    shortId: 'Klinik Mina',
    shortEn: 'Mina Clinic',
    latitude: 21.4133,
    longitude: 39.8933,
  ),
  posKesehatanArafah(
    tokenKey: 'POS_KESEHATAN_ARAFAH',
    labelId: 'Pos Kesehatan Arafah',
    labelEn: 'Arafah Medical Post',
    shortId: 'Pos Arafah',
    shortEn: 'Arafah Post',
    latitude: 21.3549,
    longitude: 39.9841,
  ),
  pelataranMasjidNabawiMadinah(
    tokenKey: 'PELATARAN_MASJID_NABAWI_MADINAH',
    labelId: 'Pelataran Masjid Nabawi Madinah',
    labelEn: 'Masjid an-Nabawi Courtyard',
    shortId: 'Masjid Nabawi',
    shortEn: 'Masjid Nabawi',
    latitude: 24.4672,
    longitude: 39.6111,
  );

  final String tokenKey;
  final String labelId;
  final String labelEn;
  final String shortId;
  final String shortEn;
  final double? latitude;
  final double? longitude;

  const CamsLocation({
    required this.tokenKey,
    required this.labelId,
    required this.labelEn,
    required this.shortId,
    required this.shortEn,
    required this.latitude,
    required this.longitude,
  });

  static CamsLocation fromString(String raw) {
    final cleaned = raw
        .trim()
        .toUpperCase()
        .replaceFirst(RegExp(r'^LOC_'), '')
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_');
    for (final loc in CamsLocation.values) {
      if (loc.tokenKey == cleaned ||
          loc.tokenKey.replaceAll(RegExp(r'_+$'), '') ==
              cleaned.replaceAll(RegExp(r'_+$'), '')) {
        return loc;
      }
    }
    return CamsLocation.unknown;
  }
}

/// The 6 interlocutor roles trained in `cams_v4_offline_weights_colab.json` (`ROLE_<tokenKey>`).
enum CamsInterlocutorRole {
  unknown(
    tokenKey: 'UNKNOWN',
    labelId: 'Lawan Bicara Umum',
    labelEn: 'General Interlocutor',
    shortId: 'Lawan Bicara',
    shortEn: 'Interlocutor',
  ),
  dokterKlinikSaudi(
    tokenKey: 'DOKTER_KLINIK_SAUDI',
    labelId: 'Dokter Klinik Saudi',
    labelEn: 'Saudi Clinic Doctor',
    shortId: 'Dokter',
    shortEn: 'Doctor',
  ),
  petugasMedisTkhi(
    tokenKey: 'PETUGAS_MEDIS_TKHI',
    labelId: 'Petugas Medis TKHI',
    labelEn: 'Indonesian Medical Officer (TKHI)',
    shortId: 'Medis TKHI',
    shortEn: 'Medical TKHI',
  ),
  asykarKeamananSaudi(
    tokenKey: 'ASYKAR_KEAMANAN_SAUDI',
    labelId: 'Asykar / Keamanan Masjid',
    labelEn: 'Haram Security Officer (Asykar)',
    shortId: 'Asykar',
    shortEn: 'Asykar',
  ),
  pembimbingManasikMutawwif(
    tokenKey: 'PEMBIMBING_MANASIK___MUTAWWIF',
    labelId: 'Mutawwif / Pembimbing Manasik',
    labelEn: 'Mutawwif / Hajj Guide',
    shortId: 'Mutawwif',
    shortEn: 'Mutawwif',
  ),
  petugasLayananJamaah(
    tokenKey: 'PETUGAS_LAYANAN_JAMAAH',
    labelId: 'Petugas Hotel & Layanan Jamaah',
    labelEn: 'Hotel & Pilgrim Service Staff',
    shortId: 'Petugas Hotel',
    shortEn: 'Hotel Staff',
  ),
  petugasTransportasiHaji(
    tokenKey: 'PETUGAS_TRANSPORTASI_HAJI',
    labelId: 'Petugas Transportasi Bus Shalawat',
    labelEn: 'Hajj Bus Transport Officer',
    shortId: 'Transportasi / Jamaah',
    shortEn: 'Transport / Pilgrim',
  );

  final String tokenKey;
  final String labelId;
  final String labelEn;
  final String shortId;
  final String shortEn;

  const CamsInterlocutorRole({
    required this.tokenKey,
    required this.labelId,
    required this.labelEn,
    required this.shortId,
    required this.shortEn,
  });

  static CamsInterlocutorRole fromString(String raw) {
    final cleaned = raw
        .trim()
        .toUpperCase()
        .replaceFirst(RegExp(r'^ROLE_'), '')
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_');
    for (final role in CamsInterlocutorRole.values) {
      final normRole = role.tokenKey.replaceAll(RegExp(r'_+'), '_');
      if (role.tokenKey == cleaned || normRole == cleaned) return role;
    }
    return CamsInterlocutorRole.unknown;
  }
}

class CamsCanonicalFrame {
  final String idC0;
  final String idC3;
  final String enText;
  final String arText;

  const CamsCanonicalFrame({
    required this.idC0,
    required this.idC3,
    required this.enText,
    required this.arText,
  });
}

class CamsClarificationOption {
  final String id;
  final String labelId;
  final String labelEn;
  final List<String> glossTokens;
  final String iconKey;
  final bool activateExplicitFingerspelling;

  const CamsClarificationOption({
    required this.id,
    required this.labelId,
    required this.labelEn,
    required this.glossTokens,
    required this.iconKey,
    this.activateExplicitFingerspelling = false,
  });
}

class CamsCanonicalFrameResolver {
  CamsCanonicalFrameResolver._();

  static List<CamsClarificationOption> buildClarifications({
    required List<String> normalizedTokens,
    required CamsLocation location,
    required CamsInterlocutorRole role,
    String? topIntent,
    String? candidateFingerspelling,
  }) {
    final options = <CamsClarificationOption>[];

    if (candidateFingerspelling != null && candidateFingerspelling.isNotEmpty) {
      final letters = candidateFingerspelling.split('');
      options.add(
        CamsClarificationOption(
          id: 'clarify_fingerspell_name',
          labelId: 'Perkenalkan Nama: "Saya ${ candidateFingerspelling[0] + candidateFingerspelling.substring(1).toLowerCase() }"',
          labelEn: 'Introduce Name: "I am ${ candidateFingerspelling[0] + candidateFingerspelling.substring(1).toLowerCase() }"',
          glossTokens: ['AKU', ...letters],
          iconKey: 'badge',
        ),
      );
      options.add(
        CamsClarificationOption(
          id: 'clarify_fingerspell_pure',
          labelId: 'Eja Huruf Murni: "$candidateFingerspelling"',
          labelEn: 'Pure Fingerspelling: "$candidateFingerspelling"',
          glossTokens: letters,
          iconKey: 'spellcheck',
          activateExplicitFingerspelling: true,
        ),
      );
    }

    final tokenSet = normalizedTokens.toSet();

    if (tokenSet.contains('AIR') ||
        tokenSet.contains('MINUM') ||
        tokenSet.contains('WUDHU') ||
        tokenSet.contains('MANDI')) {
      return [
        ...options,
        const CamsClarificationOption(
          id: 'clarify_wudhu',
          labelId: 'Cari Tempat Wudhu',
          labelEn: 'Find Ablution (Wudu) Area',
          glossTokens: ['MANA', 'WUDHU'],
          iconKey: 'water_drop',
        ),
        const CamsClarificationOption(
          id: 'clarify_minum',
          labelId: 'Minta Air Minum',
          labelEn: 'Ask for Drinking Water',
          glossTokens: ['MINUM', 'AIR'],
          iconKey: 'local_drink',
        ),
        const CamsClarificationOption(
          id: 'clarify_masjid',
          labelId: 'Arah Pintu Masjid',
          labelEn: 'Mosque Entrance Direction',
          glossTokens: ['MANA', 'MASJID'],
          iconKey: 'mosque',
        ),
      ];
    }

    if (role == CamsInterlocutorRole.dokterKlinikSaudi ||
        role == CamsInterlocutorRole.petugasMedisTkhi ||
        location == CamsLocation.klinikSektorMina ||
        location == CamsLocation.posKesehatanArafah) {
      return [
        ...options,
        const CamsClarificationOption(
          id: 'clarify_dokter',
          labelId: 'Panggil Dokter / Darurat',
          labelEn: 'Call a Doctor / Emergency',
          glossTokens: ['BANTU', 'DOKTER'],
          iconKey: 'medical_services',
        ),
        const CamsClarificationOption(
          id: 'clarify_obat',
          labelId: 'Minta Obat Sakit / Pusing',
          labelEn: 'Request Medicine for Pain/Dizziness',
          glossTokens: ['AKU', 'PUSING', 'OBAT'],
          iconKey: 'medication',
        ),
        const CamsClarificationOption(
          id: 'clarify_sesak',
          labelId: 'Sesak Napas / Butuh Pertolongan',
          labelEn: 'Shortness of Breath / Urgent Help',
          glossTokens: ['AKU', 'SESAK', 'NAFAS', 'DARURAT', 'DOKTER'],
          iconKey: 'emergency',
        ),
      ];
    }

    return [
      ...options,
      const CamsClarificationOption(
        id: 'clarify_dokter',
        labelId: 'Panggil Dokter / Bantuan Medis',
        labelEn: 'Call a Doctor / Medical Help',
        glossTokens: ['BANTU', 'DOKTER'],
        iconKey: 'medical_services',
      ),
      const CamsClarificationOption(
        id: 'clarify_polisi',
        labelId: 'Minta Bantuan Polisi / Keamanan',
        labelEn: 'Request Police / Security Assistance',
        glossTokens: ['AKU', 'POLISI'],
        iconKey: 'shield',
      ),
      const CamsClarificationOption(
        id: 'clarify_tersesat',
        labelId: 'Tersesat / Cari Arah Hotel',
        labelEn: 'Lost / Find Hotel Direction',
        glossTokens: ['AKU', 'HILANG', 'HOTEL'],
        iconKey: 'explore',
      ),
    ];
  }
}
