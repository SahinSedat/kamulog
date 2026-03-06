import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/becayis_ad.dart';

/// Kamulog V2 — Becayiş uzak veri kaynağı.
///
/// Public ve authenticated becayiş API çağrılarını yönetir.
class BecayisRemoteDataSource {
  BecayisRemoteDataSource({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;

  // ── 1. İlan Listesi ───────────────────────────────────────

  /// `GET /api/public/becayis`
  ///
  /// Sayfalamalı, filtreli ilan listesi getirir.
  Future<BecayisListResponse> getAds({
    int page = 1,
    String? city,
    String? role,
    String? institution,
    String? search,
    String? district,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      if (city != null && city.isNotEmpty) 'city': city,
      if (role != null && role.isNotEmpty) 'role': role,
      if (institution != null && institution.isNotEmpty)
        'institution': institution,
      if (search != null && search.isNotEmpty) 'search': search,
      if (district != null && district.isNotEmpty) 'district': district,
    };

    final response = await _apiClient.get(
      ApiEndpoints.publicBecayis,
      queryParameters: queryParams,
    );

    final data = response.data;

    // API farklı formatlarda dönebilir
    if (data is Map<String, dynamic>) {
      final items = data['ads'] ?? data['listings'] ?? data['data'] ?? [];
      final list = (items as List)
          .map((e) => BecayisAd.fromJson(e as Map<String, dynamic>))
          .toList();
      final total = data['total'] as int? ?? list.length;
      final hasMore = data['hasMore'] as bool? ?? list.length >= 10;
      final rc = data['roleCounts'] as Map<String, dynamic>?;
      final listingCost = data['listingCost'] as int? ?? 30;
      return BecayisListResponse(
        ads: list,
        total: total,
        hasMore: hasMore,
        isciCount: rc?['isci'] as int? ?? 0,
        memurCount: rc?['memur'] as int? ?? 0,
        sozlesmeliCount: rc?['sozlesmeli'] as int? ?? 0,
        listingCost: listingCost,
      );
    }

    if (data is List) {
      final list = data
          .map((e) => BecayisAd.fromJson(e as Map<String, dynamic>))
          .toList();
      return BecayisListResponse(
        ads: list,
        total: list.length,
        hasMore: false,
        isciCount: 0,
        memurCount: 0,
        sozlesmeliCount: 0,
        listingCost: 30,
      );
    }

    return const BecayisListResponse(
      ads: [],
      total: 0,
      hasMore: false,
      isciCount: 0,
      memurCount: 0,
      sozlesmeliCount: 0,
      listingCost: 30,
    );
  }

  // ── 2. İlan Detayı ────────────────────────────────────────

  /// `GET /api/becayis/$id`
  Future<BecayisAd> getAdDetail(String id) async {
    final response = await _apiClient.get(ApiEndpoints.becayisDetail(id));
    final data = response.data;

    if (data is Map<String, dynamic>) {
      // 'ad' veya 'listing' key olabilir
      final adData = data['ad'] ?? data['listing'] ?? data;
      return BecayisAd.fromJson(adData as Map<String, dynamic>);
    }

    throw DioException(
      requestOptions: response.requestOptions,
      message: 'Beklenmeyen yanıt formatı.',
    );
  }

  // ── 3. İlanı Öne Çıkar (Boost) ───────────────────────────

  /// `POST /api/becayis/$id/boost`
  /// 3 jeton düşürür, 7 gün VIP yapar.
  Future<Map<String, dynamic>> boostAd(String id) async {
    final response = await _apiClient.post(ApiEndpoints.becayisBoost(id));
    return response.data as Map<String, dynamic>;
  }

  // ── 4. İlanı Şikayet Et ──────────────────────────────────

  /// `POST /api/becayis/$id/report`
  Future<void> reportAd(String id, String reason) async {
    await _apiClient.post(
      ApiEndpoints.becayisReport(id),
      data: {'reason': reason},
    );
  }

  // ── 5. Kullanıcının Kendi İlanları ───────────────────────

  /// Tüm ilanları çeker ve `owner.id == userId` olanları filtreler.
  Future<List<BecayisAd>> getMyListings(String userId) async {
    final response = await _apiClient.get(
      ApiEndpoints.publicBecayis,
      queryParameters: {'pageSize': '100'},
    );

    final data = response.data;
    List<BecayisAd> allAds = [];

    if (data is Map<String, dynamic>) {
      final items = data['ads'] ?? data['listings'] ?? data['data'] ?? [];
      allAds = (items as List)
          .map((e) => BecayisAd.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (data is List) {
      allAds = data
          .map((e) => BecayisAd.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Sadece kullanıcının kendi ilanlarını filtrele
    return allAds.where((ad) => ad.owner?.id == userId).toList();
  }

  // ── 5. Favoriye Ekle/Çıkar ────────────────────────────────

  /// `POST /api/becayis/favorites` — Favoriye ekle
  Future<Map<String, dynamic>> addFavorite(String listingId) async {
    final response = await _apiClient.post(
      ApiEndpoints.becayisFavorites,
      data: {'listingId': listingId},
    );
    return response.data as Map<String, dynamic>;
  }

  /// `DELETE /api/becayis/favorites?listingId=...` — Favoriden çıkar
  Future<void> removeFavorite(String listingId) async {
    await _apiClient.delete(
      '${ApiEndpoints.becayisFavorites}?listingId=$listingId',
    );
  }

  /// `GET /api/becayis/favorites` — Kullanıcının favorilerini getir
  Future<Map<String, dynamic>> getFavorites() async {
    final response = await _apiClient.get(ApiEndpoints.becayisFavorites);
    return response.data as Map<String, dynamic>;
  }

  // ── 6. Görüntülenme Artır ─────────────────────────────────

  /// `POST /api/becayis/$id/view`
  /// Görüntülenme sayacını +1 artırır.
  Future<int> incrementView(String id) async {
    final response = await _apiClient.post(ApiEndpoints.becayisView(id));
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return data['viewCount'] as int? ?? 0;
    }
    return 0;
  }

  // ── 7b. İlanı Yayından Kaldır ──────────────────────────────

  /// `DELETE /api/becayis/$id`
  /// İlanı yayından kaldırır (soft-delete, status → removed).
  /// Gerekçe sunucu loglarına kaydedilir.
  Future<void> removeListing(String id, String reason) async {
    await _apiClient.delete(
      ApiEndpoints.becayisDetail(id),
      data: {'reason': reason},
    );
  }

  // ── 7c. İlan Güncelle ─────────────────────────────────────

  /// `PATCH /api/becayis/$id`
  /// İlanı günceller. Sadece değişen alanlar gönderilir.
  Future<Map<String, dynamic>> updateAd(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _apiClient.patch(
      ApiEndpoints.becayisDetail(id),
      data: data,
    );
    return response.data as Map<String, dynamic>;
  }

  // ── 7. İlan Oluştur ───────────────────────────────────────

  /// `POST /api/becayis`
  /// Yeni becayiş ilanı oluşturur. status='pending' olarak kaydedilir.
  /// 30 jeton düşürür. Yılda 1 ücretsiz hak kontrolü sunucu tarafında.
  Future<BecayisAd> createAd({
    required String title,
    required String branch,
    required String currentCity,
    required String targetCity,
    String? role,
    String? institutionId,
    String? currentDistrict,
    String? assignmentMethod,
    String? description,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.becayis,
      data: {
        'title': title,
        'branch': branch,
        'currentCity': currentCity,
        'targetCity': targetCity,
        if (role != null) 'role': role,
        if (institutionId != null) 'institutionId': institutionId,
        if (currentDistrict != null) 'currentDistrict': currentDistrict,
        if (assignmentMethod != null) 'assignmentMethod': assignmentMethod,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );
    return BecayisAd.fromJson(response.data as Map<String, dynamic>);
  }

  // ── 8. Kurumlar Listesi ───────────────────────────────────

  /// `GET /api/institutions`
  /// Kurum listesini getirir (dropdown için).
  Future<List<Map<String, dynamic>>> getInstitutions() async {
    final response = await _apiClient.get(ApiEndpoints.institutions);
    final data = response.data;
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    return [];
  }
}

// ──────────────────────────────────────────────────────────────
// API Yanıt Modeli
// ──────────────────────────────────────────────────────────────

class BecayisListResponse {
  const BecayisListResponse({
    required this.ads,
    required this.total,
    required this.hasMore,
    this.isciCount = 0,
    this.memurCount = 0,
    this.sozlesmeliCount = 0,
    this.listingCost = 30,
  });

  final List<BecayisAd> ads;
  final int total;
  final bool hasMore;
  final int isciCount;
  final int memurCount;
  final int sozlesmeliCount;
  final int listingCost;
}

// ──────────────────────────────────────────────────────────────
// Provider
// ──────────────────────────────────────────────────────────────

final becayisRemoteDataSourceProvider = Provider<BecayisRemoteDataSource>((
  ref,
) {
  return BecayisRemoteDataSource(apiClient: ref.watch(apiClientProvider));
});
