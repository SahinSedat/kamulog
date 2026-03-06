import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/becayis_remote_datasource.dart';
import '../../domain/entities/becayis_ad.dart';

/// Becayiş modülü state sınıfı.
class BecayisState {
  const BecayisState({
    this.ads = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.hasMore = true,
    this.totalAds = 0,
    this.isciCount = 0,
    this.memurCount = 0,
    this.sozlesmeliCount = 0,
    this.listingCost = 30,
    this.selectedCity,
    this.selectedRole,
    this.selectedInstitution,
    this.searchQuery,
    this.selectedAd,
    this.favoriteIds = const {},
    this.favoriteAds = const [],
    this.myAds = const [],
    this.detailLoading = false,
  });

  final List<BecayisAd> ads;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final bool hasMore;
  final int totalAds;
  final int isciCount;
  final int memurCount;
  final int sozlesmeliCount;
  final int listingCost;

  // Filtreler
  final String? selectedCity;
  final String? selectedRole;
  final String? selectedInstitution;
  final String? searchQuery;

  // Detay
  final BecayisAd? selectedAd;
  final Set<String> favoriteIds;
  final List<BecayisAd> favoriteAds;
  final List<BecayisAd> myAds;
  final bool detailLoading;

  BecayisState copyWith({
    List<BecayisAd>? ads,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
    int? currentPage,
    bool? hasMore,
    int? totalAds,
    int? isciCount,
    int? memurCount,
    int? sozlesmeliCount,
    int? listingCost,
    String? selectedCity,
    bool clearCity = false,
    String? selectedRole,
    bool clearRole = false,
    String? selectedInstitution,
    bool clearInstitution = false,
    String? searchQuery,
    bool clearSearch = false,
    BecayisAd? selectedAd,
    bool clearSelectedAd = false,
    Set<String>? favoriteIds,
    List<BecayisAd>? favoriteAds,
    List<BecayisAd>? myAds,
    bool? detailLoading,
  }) {
    return BecayisState(
      ads: ads ?? this.ads,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      totalAds: totalAds ?? this.totalAds,
      isciCount: isciCount ?? this.isciCount,
      memurCount: memurCount ?? this.memurCount,
      sozlesmeliCount: sozlesmeliCount ?? this.sozlesmeliCount,
      listingCost: listingCost ?? this.listingCost,
      selectedCity: clearCity ? null : (selectedCity ?? this.selectedCity),
      selectedRole: clearRole ? null : (selectedRole ?? this.selectedRole),
      selectedInstitution: clearInstitution
          ? null
          : (selectedInstitution ?? this.selectedInstitution),
      searchQuery: clearSearch ? null : (searchQuery ?? this.searchQuery),
      selectedAd: clearSelectedAd ? null : (selectedAd ?? this.selectedAd),
      favoriteIds: favoriteIds ?? this.favoriteIds,
      favoriteAds: favoriteAds ?? this.favoriteAds,
      myAds: myAds ?? this.myAds,
      detailLoading: detailLoading ?? this.detailLoading,
    );
  }
}

/// Kamulog V2 — Becayiş durum yönetimi.
///
/// İlan listesini yönetir: sayfalama, filtreleme, arama, boost, favori, şikayet.
/// Sunucu sıralama: isPremium DESC, createdAt DESC (VIP ilanlar otomatik üstte).
class BecayisNotifier extends StateNotifier<BecayisState> {
  BecayisNotifier(this._dataSource, this._ref) : super(const BecayisState());

  final BecayisRemoteDataSource _dataSource;
  final Ref _ref;

  /// Oturum boyunca görüntülenen ilan ID'leri (tekrar sayılmaz).
  final Set<String> _viewedAdIds = {};

  // ── İlan Listesi Yükle ────────────────────────────────────

  /// İlk sayfa veya filtre değişikliği sonrası yükler.
  Future<void> loadAds() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      currentPage: 1,
      hasMore: true,
    );

    try {
      final response = await _dataSource.getAds(
        page: 1,
        city: state.selectedCity,
        role: state.selectedRole,
        institution: state.selectedInstitution,
        search: state.searchQuery,
      );

      state = state.copyWith(
        isLoading: false,
        ads: response.ads,
        hasMore: response.hasMore,
        totalAds: response.total,
        isciCount: response.isciCount,
        memurCount: response.memurCount,
        sozlesmeliCount: response.sozlesmeliCount,
        listingCost: response.listingCost,
        currentPage: 1,
      );
    } on DioException catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  /// Sonraki sayfayı yükler (infinite scroll).
  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;

    final nextPage = state.currentPage + 1;
    state = state.copyWith(isLoadingMore: true);

    try {
      final response = await _dataSource.getAds(
        page: nextPage,
        city: state.selectedCity,
        role: state.selectedRole,
        institution: state.selectedInstitution,
        search: state.searchQuery,
      );

      state = state.copyWith(
        isLoadingMore: false,
        ads: [...state.ads, ...response.ads],
        hasMore: response.hasMore,
        currentPage: nextPage,
      );
    } on DioException catch (e) {
      state = state.copyWith(isLoadingMore: false, error: _extractError(e));
    }
  }

  // ── Filtreler ─────────────────────────────────────────────

  void setCity(String? city) {
    state = state.copyWith(selectedCity: city, clearCity: city == null);
    loadAds();
  }

  void setRole(String? role) {
    state = state.copyWith(selectedRole: role, clearRole: role == null);
    loadAds();
  }

  void setInstitution(String? institution) {
    state = state.copyWith(
      selectedInstitution: institution,
      clearInstitution: institution == null,
    );
    loadAds();
  }

  void setSearch(String? query) {
    state = state.copyWith(
      searchQuery: query,
      clearSearch: query == null || query.isEmpty,
    );
    loadAds();
  }

  void clearFilters() {
    state = state.copyWith(
      clearCity: true,
      clearRole: true,
      clearInstitution: true,
      clearSearch: true,
    );
    loadAds();
  }

  // ── Detay ─────────────────────────────────────────────────

  Future<void> loadDetail(String id) async {
    state = state.copyWith(detailLoading: true, clearError: true);

    try {
      final ad = await _dataSource.getAdDetail(id);
      state = state.copyWith(detailLoading: false, selectedAd: ad);

      // Benzersiz görüntülenme: aynı ilan oturumda sadece 1 kez sayılır
      if (!_viewedAdIds.contains(id)) {
        _viewedAdIds.add(id);
        _dataSource
            .incrementView(id)
            .then((newCount) {
              if (state.selectedAd?.id == id) {
                state = state.copyWith(
                  selectedAd: state.selectedAd!.copyWith(viewCount: newCount),
                );
              }
            })
            .catchError((_) {});
      }
    } on DioException catch (e) {
      state = state.copyWith(detailLoading: false, error: _extractError(e));
    }
  }

  // ── Boost ─────────────────────────────────────────────────

  /// İlanı öne çıkarır (3 jeton). Başarılı olursa state günceller.
  Future<bool> boostAd(String id) async {
    try {
      await _dataSource.boostAd(id);

      // İlan listesinde isPremium güncelle
      final updatedAds = state.ads.map((ad) {
        if (ad.id == id) {
          return ad.copyWith(
            isPremium: true,
            premiumUntil: DateTime.now().add(const Duration(days: 7)),
          );
        }
        return ad;
      }).toList();

      // Detay ekranındaki ilanı da güncelle
      BecayisAd? updatedSelectedAd = state.selectedAd;
      if (state.selectedAd?.id == id) {
        updatedSelectedAd = state.selectedAd!.copyWith(
          isPremium: true,
          premiumUntil: DateTime.now().add(const Duration(days: 7)),
        );
      }

      state = state.copyWith(ads: updatedAds, selectedAd: updatedSelectedAd);

      // Jeton güncelle — global auth state tazele
      await _ref.read(authProvider.notifier).refreshProfile();

      return true;
    } on DioException catch (e) {
      state = state.copyWith(error: _extractError(e));
      return false;
    }
  }

  // ── İlanı Yayından Kaldır ─────────────────────────────────

  /// İlanı yayından kaldırır (soft-delete + gerekçe log).
  Future<bool> removeListing(String id, String reason) async {
    try {
      await _dataSource.removeListing(id, reason);

      // Lokaldeki listeyi güncelle
      final updatedAds = state.ads.where((ad) => ad.id != id).toList();
      final updatedMyAds = state.myAds.where((ad) => ad.id != id).toList();

      state = state.copyWith(ads: updatedAds, myAds: updatedMyAds);
      return true;
    } on DioException catch (e) {
      state = state.copyWith(error: _extractError(e));
      return false;
    }
  }

  // ── İlan Güncelle ────────────────────────────────────────

  /// İlanı günceller (PATCH). Başarılı olursa listeyi yeniler.
  Future<bool> updateAd(String id, Map<String, dynamic> data) async {
    try {
      await _dataSource.updateAd(id, data);
      // Listeyi yenile
      await loadAds();
      return true;
    } on DioException catch (e) {
      state = state.copyWith(error: _extractError(e));
      return false;
    }
  }

  // ── Şikayet ───────────────────────────────────────────────

  Future<bool> reportAd(String id, String reason) async {
    try {
      await _dataSource.reportAd(id, reason);
      return true;
    } on DioException catch (e) {
      state = state.copyWith(error: _extractError(e));
      return false;
    }
  }

  // ── Favori ────────────────────────────────────────────────

  /// Favorileri sunucudan yükle.
  Future<void> loadFavorites() async {
    try {
      final data = await _dataSource.getFavorites();
      final ids = (data['favoriteIds'] as List?)?.cast<String>() ?? [];
      final listings = (data['listings'] as List?) ?? [];
      final favAds = listings
          .map((e) => BecayisAd.fromJson(e as Map<String, dynamic>))
          .toList();
      state = state.copyWith(favoriteIds: ids.toSet(), favoriteAds: favAds);
    } catch (_) {}
  }

  /// Favori toggle: ekle veya çıkar.
  Future<bool> toggleFavorite(String id) async {
    try {
      final isFav = state.favoriteIds.contains(id);
      if (isFav) {
        await _dataSource.removeFavorite(id);
        final newIds = Set<String>.from(state.favoriteIds)..remove(id);
        final newAds = state.favoriteAds.where((a) => a.id != id).toList();
        state = state.copyWith(favoriteIds: newIds, favoriteAds: newAds);
      } else {
        await _dataSource.addFavorite(id);
        final newIds = Set<String>.from(state.favoriteIds)..add(id);
        state = state.copyWith(favoriteIds: newIds);
      }
      return true;
    } on DioException catch (e) {
      state = state.copyWith(error: _extractError(e));
      return false;
    }
  }

  // ── İlan Oluştur ──────────────────────────────────────────

  /// Yeni becayiş ilanı oluşturur.
  /// Başarılı olursa jeton düşer ve ilan listesi yenilenir.
  Future<bool> createAd({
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
    try {
      await _dataSource.createAd(
        title: title,
        branch: branch,
        currentCity: currentCity,
        targetCity: targetCity,
        role: role,
        institutionId: institutionId,
        currentDistrict: currentDistrict,
        assignmentMethod: assignmentMethod,
        description: description,
      );

      // Jeton güncelle
      await _ref.read(authProvider.notifier).refreshProfile();

      // Listeyi yenile
      await loadAds();

      return true;
    } on DioException catch (e) {
      state = state.copyWith(error: _extractError(e));
      return false;
    }
  }

  // ── İlanlarım ─────────────────────────────────────────────

  /// Kullanıcının kendi ilanlarını sunucudan yükler.
  Future<void> loadMyListings() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = _ref.read(authProvider).currentUser;
      if (user == null) return;

      final response = await _dataSource.getMyListings(user.id);
      state = state.copyWith(isLoading: false, myAds: response);
    } on DioException catch (e) {
      state = state.copyWith(isLoading: false, error: _extractError(e));
    }
  }

  // ── Yardımcı ──────────────────────────────────────────────

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['error'] != null) {
      return data['error'].toString();
    }
    return 'Bir hata oluştu. Lütfen tekrar deneyin.';
  }
}

// ──────────────────────────────────────────────────────────────
// Global Provider
// ──────────────────────────────────────────────────────────────

final becayisProvider = StateNotifierProvider<BecayisNotifier, BecayisState>((
  ref,
) {
  return BecayisNotifier(ref.watch(becayisRemoteDataSourceProvider), ref);
});
