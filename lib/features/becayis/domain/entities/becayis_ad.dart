/// Kamulog V2 — Becayiş ilan entity sınıfı.
///
/// Sunucunun döndüğü becayiş ilan modeline birebir eşleşir.
class BecayisAd {
  const BecayisAd({
    required this.id,
    required this.title,
    this.role,
    this.branch,
    this.currentCity,
    this.currentDistrict,
    this.targetCity,
    this.assignmentMethod,
    this.description,
    this.isPremium = false,
    this.premiumUntil,
    this.status = 'published',
    this.adNumber,
    this.slug,
    this.viewCount = 0,
    this.createdAt,
    this.owner,
    this.institution,
  });

  // ─── Temel Alanlar ─────────────────────────────────────────
  final String id;
  final String title;
  final String? role;
  final String? branch;

  // ─── Konum ─────────────────────────────────────────────────
  final String? currentCity;
  final String? currentDistrict;
  final String? targetCity;

  // ─── Detay ─────────────────────────────────────────────────
  final String? assignmentMethod;
  final String? description;
  final bool isPremium;
  final DateTime? premiumUntil;
  final String status;
  final String? adNumber;
  final String? slug;
  final int viewCount;
  final DateTime? createdAt;

  // ─── İlişkiler ─────────────────────────────────────────────
  final AdOwner? owner;
  final AdInstitution? institution;

  // ─── Yardımcılar ───────────────────────────────────────────

  /// Durumu Türkçe olarak döndürür.
  String get statusText {
    switch (status.toLowerCase()) {
      case 'active':
      case 'published':
        return 'Yayında';
      case 'pending':
        return 'Beklemede';
      case 'completed':
        return 'Tamamlandı';
      case 'rejected':
        return 'Reddedildi';
      case 'pending_edit':
        return 'Düzenleme Onay Aşamasında';
      case 'passive':
        return 'Pasif';
      case 'expired':
        return 'Süresi Dolmuş';
      case 'matched':
        return 'Eşleşti';
      default:
        return status;
    }
  }

  /// Şehir geçişi metni: "Ankara → İstanbul"
  String get routeText {
    final from = currentCity ?? '?';
    final to = targetCity ?? '?';
    return '$from → $to';
  }

  // ─── JSON ──────────────────────────────────────────────────

  factory BecayisAd.fromJson(Map<String, dynamic> json) {
    return BecayisAd(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      role: json['role'] as String?,
      branch: json['branch'] as String?,
      currentCity: json['currentCity'] as String?,
      currentDistrict: json['currentDistrict'] as String?,
      targetCity: json['targetCity'] as String?,
      assignmentMethod: json['assignmentMethod'] as String?,
      description: json['description'] as String?,
      isPremium: json['isPremium'] as bool? ?? false,
      premiumUntil: _parseDate(json['premiumUntil']),
      status: json['status'] as String? ?? 'published',
      adNumber: json['adNumber']?.toString(),
      slug: json['slug'] as String?,
      viewCount: json['viewCount'] as int? ?? 0,
      createdAt: _parseDate(json['createdAt']),
      owner: json['owner'] != null
          ? AdOwner.fromJson(json['owner'] as Map<String, dynamic>)
          : null,
      institution: json['institution'] != null
          ? AdInstitution.fromJson(json['institution'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'role': role,
      'branch': branch,
      'currentCity': currentCity,
      'currentDistrict': currentDistrict,
      'targetCity': targetCity,
      'assignmentMethod': assignmentMethod,
      'description': description,
      'isPremium': isPremium,
      'premiumUntil': premiumUntil?.toIso8601String(),
      'status': status,
      'adNumber': adNumber,
      'slug': slug,
      'viewCount': viewCount,
      'createdAt': createdAt?.toIso8601String(),
      'owner': owner?.toJson(),
      'institution': institution?.toJson(),
    };
  }

  /// Güncellenebilir alanlar için copyWith.
  BecayisAd copyWith({
    bool? isPremium,
    DateTime? premiumUntil,
    int? viewCount,
  }) {
    return BecayisAd(
      id: id,
      title: title,
      role: role,
      branch: branch,
      currentCity: currentCity,
      currentDistrict: currentDistrict,
      targetCity: targetCity,
      assignmentMethod: assignmentMethod,
      description: description,
      isPremium: isPremium ?? this.isPremium,
      premiumUntil: premiumUntil ?? this.premiumUntil,
      status: status,
      adNumber: adNumber,
      slug: slug,
      viewCount: viewCount ?? this.viewCount,
      createdAt: createdAt,
      owner: owner,
      institution: institution,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

// ──────────────────────────────────────────────────────────────
// İlan Sahibi
// ──────────────────────────────────────────────────────────────

class AdOwner {
  const AdOwner({
    required this.id,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.isPremium = false,
    this.hizmetSinifi,
    this.unvan,
    this.istihdamTuru,
    this.atamaYontemi,
  });

  final String id;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final bool isPremium;
  final String? hizmetSinifi;
  final String? unvan;
  final String? istihdamTuru;
  final String? atamaYontemi;

  String get displayName {
    final first = firstName ?? '';
    final last = lastName ?? '';
    final name = '$first $last'.trim();
    return name.isEmpty ? 'Anonim' : name;
  }

  factory AdOwner.fromJson(Map<String, dynamic> json) {
    return AdOwner(
      id: json['id'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      isPremium: json['isPremium'] as bool? ?? false,
      hizmetSinifi: json['hizmetSinifi'] as String?,
      unvan: json['unvan'] as String?,
      istihdamTuru: json['istihdamTuru'] as String?,
      atamaYontemi: json['atamaYontemi'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'firstName': firstName,
    'lastName': lastName,
    'avatarUrl': avatarUrl,
    'isPremium': isPremium,
    'hizmetSinifi': hizmetSinifi,
    'unvan': unvan,
    'istihdamTuru': istihdamTuru,
    'atamaYontemi': atamaYontemi,
  };
}

// ──────────────────────────────────────────────────────────────
// Kurum
// ──────────────────────────────────────────────────────────────

class AdInstitution {
  const AdInstitution({this.name});

  final String? name;

  factory AdInstitution.fromJson(Map<String, dynamic> json) {
    return AdInstitution(name: json['name'] as String?);
  }

  Map<String, dynamic> toJson() => {'name': name};
}
