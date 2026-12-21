/// Akıllı Uygunluk Asistanı tıbbi değerlendirme sonucu.
enum AssistantVerdict {
  eligible('Uygun'),
  temporaryDeferral('Geçici Erteleme'),
  physicianReview('Hekim Değerlendirmesi Gerekir');

  const AssistantVerdict(this.label);
  final String label;
}

/// Akıllı Uygunluk Asistanı yapılandırılmış yanıtı.
class AssistantAnswer {
  const AssistantAnswer({
    required this.verdict,
    required this.title,
    required this.summary,
    this.deferralPeriod,
    this.tips = const [],
    this.disclaimer =
        'Bu yanıt T.C. Sağlık Bakanlığı ve Türk Kızılay genel bağış rehberlerine göre bilgilendirme amaçlıdır. Kesin uygunluk kararı kan merkezi hekimi tarafından verilir.',
  });

  final AssistantVerdict verdict;
  final String title;
  final String summary;
  final String? deferralPeriod;
  final List<String> tips;
  final String disclaimer;
}

/// T.C. Sağlık Bakanlığı & Kızılay kriterlerine dayalı kural/anahtar kelime
/// tabanlı Akıllı Uygunluk Asistanı motoru.
class EligibilityAssistantEngine {
  const EligibilityAssistantEngine._();

  static const List<String> quickQuestions = [
    'Antibiyotik kullandım verebilir miyim?',
    'Dövme yaptırdım kaç ay beklemeliyim?',
    'Diş çektirdim uygun muyum?',
    'Grip oldum, ne zaman kan verebilirim?',
    'Aşı oldum kan bağışı yapabilir miyim?',
    'Yaş, kilo ve hemoglobin şartları nelerdir?',
  ];

  static String _normalize(String raw) {
    return raw
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .trim();
  }

  static bool _matchesAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  static AssistantAnswer answer(String rawQuestion) {
    final q = _normalize(rawQuestion);

    if (q.isEmpty) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.physicianReview,
        title: 'Soru Giriniz',
        summary:
            'Lütfen ilaç kullanımı, dövme, diş tedavisi, hastalık veya bağış aralığı gibi merak ettiğiniz konuyu yazın.',
      );
    }

    // 1. Antibiyotik
    if (_matchesAny(q, ['antibiyotik', 'amoksisilin', 'augmentin', 'penisilin'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Antibiyotik Kullanımı — Geçici Erteleme',
        deferralPeriod: '14 Gün (Son dozdan sonra)',
        summary:
            'Antibiyotik tedavisi bittikten ve enfeksiyon belirtileri tamamen geçtikten sonra en az 14 gün beklemeniz gerekir.',
        tips: [
          'Tedaviyi yarıda bırakmadan tamamlayın.',
          '14 gün sonunda ateş veya aktif enfeksiyon yoksa kan bağışı yapabilirsiniz.',
        ],
      );
    }

    // 2. Dövme / Piercing / Akupunktur / Hacamat
    if (_matchesAny(
      q,
      ['dovme', 'tattoo', 'piercing', 'pirsing', 'akupunktur', 'hacamat', 'kalici makyaj'],
    )) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Dövme / Piercing / Girişimsel İşlem',
        deferralPeriod: '12 Ay (1 Yıl)',
        summary:
            'Dövme, piercing, kalıcı makyaj, akupunktur veya hacamat gibi deri bütünlüğünü bozan işlemlerden sonra kan yoluyla bulaş riskine karşı standart olarak 12 ay bekleme süresi uygulanır.',
        tips: [
          'İşlem tarihini not alın; 12 ay dolduğunda güvenle bağış yapabilirsiniz.',
        ],
      );
    }

    // 3. Diş çekimi / Kanal tedavisi / Dolgu
    if (_matchesAny(q, ['dis', 'kanal tedavi', 'dolgu', 'dis tasi', 'implant'])) {
      if (_matchesAny(q, ['dolgu', 'temizl'])) {
        return const AssistantAnswer(
          verdict: AssistantVerdict.temporaryDeferral,
          title: 'Diş Dolgusu / Temizliği',
          deferralPeriod: '24–72 Saat',
          summary:
              'Komplikasyonsuz diş dolgusu veya diş taşı temizliği sonrası 24–72 saat beklemeniz yeterlidir.',
        );
      }
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Diş Çekimi / Kanal Tedavisi',
        deferralPeriod: '7 Gün (Antibiyotik varsa 14 Gün)',
        summary:
            'Diş çekimi, kanal tedavisi veya cerrahi diş işlemlerinden sonra enfeksiyon yoksa en az 7 gün beklemeniz gerekir. İşlem sonrası antibiyotik kullandıysanız son dozdan itibaren 14 gün bekleyin.',
      );
    }

    // 4. Grip / Nezle / Ateş / Enfeksiyon
    if (_matchesAny(q, ['grip', 'nezle', 'ates', 'soguk algin', 'bogaz', 'covid', 'oksuruk'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Grip / Ateşli Enfeksiyon',
        deferralPeriod: '14 Gün (İyileşmeden sonra)',
        summary:
            'Üst solunum yolu enfeksiyonu, grip veya ateşli hastalık sonrası belirtiler tamamen düzeldikten ve ilaç kullanımı bittikten sonra 14 gün beklemeniz gerekir.',
      );
    }

    // 5. Ameliyat / Cerrahi
    if (_matchesAny(q, ['ameliyat', 'cerrahi', 'operasyon', 'endoskopi', 'kolonoskopi'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Cerrahi Operasyon / Endoskopi',
        deferralPeriod: '6–12 Ay (İşlem türüne göre)',
        summary:
            'Büyük cerrahi operasyonlar, endoskopi veya kan transfüzyonu gerektiren işlemlerden sonra genellikle 6 ila 12 ay bekleme süresi uygulanır. Kesin süre için epikrizle kan merkezi hekimine danışın.',
      );
    }

    // 6. Gebelik / Doğum / Emzirme
    if (_matchesAny(q, ['gebe', 'hamile', 'dogum', 'emzir', 'bebek'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Gebelik / Doğum / Emzirme Dönemi',
        deferralPeriod: 'Doğumdan sonra 9–12 Ay',
        summary:
            'Gebelik süresince kan bağışı yapılmaz. Doğum sonrası en az 9–12 ay (ve aktif emzirme dönemi tamamlandıktan sonra) hemoglobin değeriniz uygunsa bağış yapabilirsiniz.',
      );
    }

    // 7. Aşı
    if (_matchesAny(q, ['asi', 'tetanoz', 'hepatit', 'kuduz', 'biontech', 'grip asisi'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Aşı Sonrası Bekleme Süresi',
        deferralPeriod: '48 Saat (İnaktif) / 4 Hafta (Canlı Aşı)',
        summary:
            'Grip, tetanoz gibi inaktif aşılardan sonra şikayetiniz yoksa 48 saat beklemeniz yeterlidir. Kızamık/suçiçeği gibi canlı zayıflatılmış aşılarda 4 hafta, kuduz temas sonrası aşısında 12 ay beklenir.',
      );
    }

    // 8. Seyahat / Yurt dışı / Sıtma
    if (_matchesAny(q, ['seyahat', 'yurt disi', 'yurtdisi', 'sitma', 'afrika', 'ucus'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.temporaryDeferral,
        title: 'Yurt Dışı / Riskli Bölge Seyahati',
        deferralPeriod: '28 Gün – 12 Ay (Ülkeye göre)',
        summary:
            'Sıtma veya Batı Nil Virüsü riski taşıyan bölgelere seyahat sonrası 28 gün ile 12 ay arasında geçici erteleme uygulanır. Kan merkezinde seyahat ettiğiniz ülkeyi belirtin.',
      );
    }

    // 9. İlaçlar (Aspirin, tansiyon, şeker, kan sulandırıcı)
    if (_matchesAny(
      q,
      ['aspirin', 'agri kesici', 'parol', 'ilac', 'tansiyon', 'seker', 'diyabet', 'insulin', 'kan sulandirici'],
    )) {
      if (q.contains('aspirin')) {
        return const AssistantAnswer(
          verdict: AssistantVerdict.temporaryDeferral,
          title: 'Aspirin Kullanımı',
          deferralPeriod: 'Tam Kan: Uygun / Aferez: 48 Saat',
          summary:
              'Tek doz aspirin tam kan bağışına engel değildir; ancak trombosit aferezi bağışı için son dozdan sonra en az 48 saat beklemeniz gerekir.',
        );
      }
      return const AssistantAnswer(
        verdict: AssistantVerdict.physicianReview,
        title: 'Düzenli İlaç / Kronik Durum Değerlendirmesi',
        summary:
            'Tansiyon ilaçları kontrol altındaysa çoğunlukla engel oluşturmaz; ancak insülin kullanımı, kan sulandırıcılar veya kalp/ritim ilaçları için kan merkezi hekiminin değerlendirmesi gereklidir.',
      );
    }

    // 10. Yaş, kilo, hemoglobin
    if (_matchesAny(q, ['yas', 'kilo', 'hemoglobin', 'sart', 'kriter', 'kac kilo', 'kac yas'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.eligible,
        title: 'Temel Bağış Uygunluk Kriterleri',
        summary:
            '18–65 yaş arasında, en az 50 kg ağırlığında ve genel sağlık durumu iyi olan bireyler kan bağışı yapabilir. Hemoglobin alt sınırı kadınlarda 12.5 g/dL, erkeklerde 13.5 g/dL olmalıdır.',
        tips: [
          'Bağış öncesi tok olmanız ve bol su içmeniz önerilir.',
          'Kimlik belgenizi (T.C. Kimlik / Ehliyet) yanınızda bulundurun.',
        ],
      );
    }

    // 11. Bağış aralığı (Tam kan / Aferez / Plazma)
    if (_matchesAny(q, ['kac gun', 'aralik', 'ne siklikla', 'aferez', 'plazma', 'tam kan'])) {
      return const AssistantAnswer(
        verdict: AssistantVerdict.eligible,
        title: 'Bağış Türüne Göre Bekleme Aralıkları',
        summary:
            'Tam kan bağışı erkeklerde 90 günde bir, kadınlarda 120 günde bir yapılabilir. Trombosit (Aferez) ve Plazma bağışında ise bekleme süresi yalnızca 14 gündür.',
      );
    }

    // Varsayılan: Hekim değerlendirmesi
    return const AssistantAnswer(
      verdict: AssistantVerdict.physicianReview,
      title: 'Hekim Değerlendirmesi Önerilir',
      summary:
          'Bu özel durum için kesin uygunluk kararı bağış öncesi kan merkezi hekiminin kısa değerlendirmesiyle netleştirilmelidir. Dilerseniz yukarıdaki hızlı sorulardan birini de seçebilirsiniz.',
    );
  }
}
