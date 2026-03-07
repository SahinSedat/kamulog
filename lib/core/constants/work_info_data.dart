/// Kamulog V2 — Kamu Personeli Çalışma Bilgileri Sabit Verileri.
///
/// Hizmet sınıfları, ünvanlar, istihdam türleri ve atama yöntemleri.
/// Memur ve işçi kategorileri ayrı ayrı tanımlanmıştır.
class WorkInfoData {
  WorkInfoData._();

  // ─── Hizmet Sınıfları ───────────────────────────────────────
  /// Tüm hizmet sınıfları (memur + işçi).
  static const List<String> hizmetSiniflari = [
    'GİH', // Genel İdare Hizmetleri
    'THS', // Teknik Hizmetler
    'SHS', // Sağlık Hizmetleri
    'EÖHS', // Eğitim ve Öğretim Hizmetleri
    'AHS', // Avukatlık Hizmetleri
    'YHS', // Yardımcı Hizmetler
    'DHS', // Din Hizmetleri
    'MİAHS', // Mülki İdare Amirliği Hizmetleri
    'EHS', // Emniyet Hizmetleri
    'Kamu İşçisi', // Kamu işçileri için
  ];

  // ─── Hizmet Sınıfına Göre Ünvanlar ─────────────────────────
  /// Hizmet sınıfı → ünvan listesi eşleşmesi.
  static const Map<String, List<String>> unvanlar = {
    'GİH': [
      'Memur',
      'VHKİ',
      'Bilgisayar İşletmeni',
      'Şef',
      'Amir',
      'Müdür',
      'Müdür Yardımcısı',
      'Sayman',
      'Malmüdürü',
      'Kaymakam',
      'Vali Yardımcısı',
      'Zabıta Memuru',
      'Tahsildar',
      'İcra Memuru',
      'Yazı İşleri Müdürü',
    ],
    'THS': [
      'Mühendis',
      'Mimar',
      'Tekniker',
      'Teknisyen',
      'Laborant',
      'Jeolog',
      'Jeofizik Mühendisi',
      'Şehir Plancısı',
      'Harita Mühendisi',
      'Çevre Mühendisi',
      'Peyzaj Mimarı',
      'Veteriner Hekim',
    ],
    'SHS': [
      'Hemşire',
      'Ebe',
      'Doktor',
      'Uzman Doktor',
      'Diş Hekimi',
      'Eczacı',
      'Diyetisyen',
      'Fizyoterapist',
      'Psikolog',
      'Sağlık Memuru',
      'Sağlık Teknikeri',
      'Biyolog',
      'Tıbbi Teknolog',
      'Radyoloji Teknikeri',
      'Anestezi Teknikeri',
      'Acil Tıp Teknisyeni',
      'Laborant',
      'Paramedik',
      'Çocuk Gelişimcisi',
      'Odyolog',
      'Sosyal Hizmet Uzmanı',
    ],
    'EÖHS': [
      'Öğretmen',
      'Okul Müdürü',
      'Okul Müdür Yardımcısı',
      'Akademisyen',
      'Öğretim Görevlisi',
      'Araştırma Görevlisi',
      'Rehber Öğretmen',
    ],
    'AHS': ['Avukat', 'Hukuk Müşaviri'],
    'YHS': [
      'Hizmetli',
      'Aşçı',
      'Kaloriferci',
      'Bekçi',
      'Şoför',
      'Dağıtıcı',
      'Koruma ve Güvenlik Görevlisi',
      'Teknisyen Yardımcısı',
    ],
    'DHS': [
      'İmam-Hatip',
      'Müezzin-Kayyım',
      'Vaiz',
      'Müftü',
      'Müftü Yardımcısı',
      'Kuran Kursu Öğreticisi',
    ],
    'MİAHS': ['Kaymakam', 'Vali', 'Vali Yardımcısı'],
    'EHS': [
      'Polis Memuru',
      'Komiser',
      'Komiser Yardımcısı',
      'Başkomiser',
      'Emniyet Amiri',
      'Emniyet Müdürü',
    ],
    'Kamu İşçisi': [
      'Sürekli İşçi',
      'Geçici İşçi',
      'Taşeron İşçi',
      'Şoför',
      'Temizlik Personeli',
      'Güvenlik Görevlisi',
      'Usta',
      'Teknisyen',
      'Aşçı',
      'Operatör',
      'Bakım Onarım İşçisi',
      'VHKİ',
      'Bilgisayar İşletmeni',
      'Şef',
      'Amir',
      'Sayman',
      'Zabıta Memuru',
      'Tahsildar',
      'Hemşire',
      'Ebe',
      'Eczacı',
      'Diyetisyen',
      'Fizyoterapist',
      'Psikolog',
      'Sağlık Teknikeri',
      'Radyoloji Teknikeri',
      'Anestezi Teknikeri',
      'Acil Tıp Teknisyeni',
      'Laborant',
      'Paramedik',
      'Çocuk Gelişimcisi',
      'Odyolog',
      'Sosyal Hizmet Uzmanı',
    ],
  };

  // ─── İstihdam Türleri ───────────────────────────────────────
  static const List<String> istihdamTurleri = [
    '4/A Kadrolu Memur',
    '4/B Sözleşmeli Personel',
    '4/D İşçi',
  ];

  // ─── Atama Yöntemleri ───────────────────────────────────────
  static const List<String> atamaYontemleri = [
    'KPSS Merkezi Atama',
    'EKPSS',
    'Açıktan Atama',
    'Kurum İçi Görevde Yükselme',
    'Kurum İçi Unvan Değişikliği',
    'Becayiş (Karşılıklı Yer Değiştirme)',
    'Eş Durumu Tayini',
    'Sağlık Durumu Tayini',
    'Mazeret Tayini',
    '696 KHK',
    'İşkur',
    'İsteğe Bağlı Yer Değiştirme',
    'Zorunlu Hizmet Ataması',
  ];

  /// Hizmet sınıfı için ünvanları getirir.
  static List<String> getUnvanlar(String? hizmetSinifi) {
    if (hizmetSinifi == null) return [];
    return unvanlar[hizmetSinifi] ?? [];
  }

  /// Tüm ünvanları düz liste olarak getirir.
  static List<String> get tumUnvanlar {
    return unvanlar.values.expand((list) => list).toSet().toList()..sort();
  }
}
