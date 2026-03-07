/// Kamulog V2 — Kullanıcı veri modeli.
///
/// Sunucunun `/api/auth/user/profile` rotasından dönen
/// kapsamlı profil verisini temsil eder.
class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    this.phone,
    this.phoneNumber,
    this.name,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.role = 'USER',
    this.isVerified = false,
    this.isActive = true,
    this.subscriptionTier,
    this.employmentType,
    this.title,
    this.institutionName,
    this.hizmetSinifi,
    this.unvan,
    this.istihdamTuru,
    this.atamaYontemi,
    this.isAriyor = false,
    this.credits = 20,
    this.isPremium = false,
    this.premiumUntil,
    this.city,
    this.district,
    this.address,
    this.postalCode,
    this.tcKimlik,
    this.yearsWorking,
    this.emailVerified = false,
    this.phoneVerified = false,
    this.kvkkAccepted = false,
    this.userAgreementAccepted = false,
    this.lastLoginMethod,
    this.createdAt,
    this.updatedAt,
  });

  // ─── Kimlik ─────────────────────────────────────────────────
  final String id;
  final String email;
  final String? phone;
  final String? phoneNumber;
  final String? name;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;

  // ─── Rol & Durum ────────────────────────────────────────────
  final String role;
  final bool isVerified;
  final bool isActive;

  // ─── Abonelik ───────────────────────────────────────────────
  final String? subscriptionTier;
  final int credits;
  final bool isPremium;
  final DateTime? premiumUntil;

  // ─── Çalışma Bilgileri ──────────────────────────────────────
  final String? employmentType;
  final String? title;
  final String? institutionName;
  final int? yearsWorking;

  // ─── Bilgilerim — Personel Bilgileri ─────────────────────
  final String? hizmetSinifi;
  final String? unvan;
  final String? istihdamTuru;
  final String? atamaYontemi;
  final bool isAriyor;

  // ─── Adres ──────────────────────────────────────────────────
  final String? city;
  final String? district;
  final String? address;
  final String? postalCode;
  final String? tcKimlik;

  // ─── Doğrulama ──────────────────────────────────────────────
  final bool emailVerified;
  final bool phoneVerified;
  final bool kvkkAccepted;
  final bool userAgreementAccepted;

  // ─── Meta ───────────────────────────────────────────────────
  final String? lastLoginMethod;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // ─── Yardımcılar ────────────────────────────────────────────

  /// Görüntülenecek isim: "Ad Soyad" veya name veya email.
  String get displayName {
    if (firstName != null && firstName!.isNotEmpty) {
      final last = lastName ?? '';
      return '$firstName $last'.trim();
    }
    if (name != null && name!.isNotEmpty) return name!;
    return email;
  }

  /// Kullanılacak telefon numarası.
  String? get effectivePhone => phone ?? phoneNumber;

  // ─── JSON Dönüşümleri ──────────────────────────────────────

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      name: json['name'] as String?,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      role: json['role'] as String? ?? 'USER',
      isVerified: json['isVerified'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      subscriptionTier: json['subscriptionTier'] as String?,
      employmentType: json['employmentType'] as String?,
      title: json['title'] as String?,
      institutionName: json['institutionName'] as String?,
      hizmetSinifi: json['hizmetSinifi'] as String?,
      unvan: json['unvan'] as String?,
      istihdamTuru: json['istihdamTuru'] as String?,
      atamaYontemi: json['atamaYontemi'] as String?,
      isAriyor: json['isAriyor'] as bool? ?? false,
      credits: json['credits'] as int? ?? 20,
      isPremium: json['isPremium'] as bool? ?? false,
      premiumUntil: _parseDate(json['premiumUntil']),
      city: json['city'] as String?,
      district: json['district'] as String?,
      address: json['address'] as String?,
      postalCode: json['postalCode'] as String?,
      tcKimlik: json['tcKimlik'] as String?,
      yearsWorking: json['yearsWorking'] as int?,
      emailVerified: json['emailVerified'] == true,
      phoneVerified: json['phoneVerified'] as bool? ?? false,
      kvkkAccepted: json['kvkkAccepted'] as bool? ?? false,
      userAgreementAccepted: json['userAgreementAccepted'] as bool? ?? false,
      lastLoginMethod: json['lastLoginMethod'] as String?,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'phone': phone,
      'phoneNumber': phoneNumber,
      'name': name,
      'firstName': firstName,
      'lastName': lastName,
      'avatarUrl': avatarUrl,
      'role': role,
      'isVerified': isVerified,
      'isActive': isActive,
      'subscriptionTier': subscriptionTier,
      'employmentType': employmentType,
      'title': title,
      'institutionName': institutionName,
      'hizmetSinifi': hizmetSinifi,
      'unvan': unvan,
      'istihdamTuru': istihdamTuru,
      'atamaYontemi': atamaYontemi,
      'isAriyor': isAriyor,
      'credits': credits,
      'isPremium': isPremium,
      'premiumUntil': premiumUntil?.toIso8601String(),
      'city': city,
      'district': district,
      'address': address,
      'postalCode': postalCode,
      'tcKimlik': tcKimlik,
      'yearsWorking': yearsWorking,
      'emailVerified': emailVerified,
      'phoneVerified': phoneVerified,
      'kvkkAccepted': kvkkAccepted,
      'userAgreementAccepted': userAgreementAccepted,
      'lastLoginMethod': lastLoginMethod,
    };
  }

  /// Immutable güncelleme.
  UserModel copyWith({
    String? name,
    String? firstName,
    String? lastName,
    String? avatarUrl,
    String? employmentType,
    String? title,
    String? institutionName,
    String? hizmetSinifi,
    String? unvan,
    String? istihdamTuru,
    String? atamaYontemi,
    bool? isAriyor,
    int? credits,
    bool? isPremium,
    String? city,
    String? district,
    String? tcKimlik,
    int? yearsWorking,
    bool? emailVerified,
    bool? phoneVerified,
    bool? kvkkAccepted,
  }) {
    return UserModel(
      id: id,
      email: email,
      phone: phone,
      phoneNumber: phoneNumber,
      name: name ?? this.name,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role,
      isVerified: isVerified,
      isActive: isActive,
      subscriptionTier: subscriptionTier,
      employmentType: employmentType ?? this.employmentType,
      title: title ?? this.title,
      institutionName: institutionName ?? this.institutionName,
      hizmetSinifi: hizmetSinifi ?? this.hizmetSinifi,
      unvan: unvan ?? this.unvan,
      istihdamTuru: istihdamTuru ?? this.istihdamTuru,
      atamaYontemi: atamaYontemi ?? this.atamaYontemi,
      isAriyor: isAriyor ?? this.isAriyor,
      credits: credits ?? this.credits,
      isPremium: isPremium ?? this.isPremium,
      premiumUntil: premiumUntil,
      city: city ?? this.city,
      district: district ?? this.district,
      address: address,
      postalCode: postalCode,
      tcKimlik: tcKimlik ?? this.tcKimlik,
      yearsWorking: yearsWorking ?? this.yearsWorking,
      emailVerified: emailVerified ?? this.emailVerified,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      kvkkAccepted: kvkkAccepted ?? this.kvkkAccepted,
      userAgreementAccepted: userAgreementAccepted,
      lastLoginMethod: lastLoginMethod,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
