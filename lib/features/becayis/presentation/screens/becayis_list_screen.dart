import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/becayis_provider.dart';
import '../widgets/becayis_card.dart';

/// Kamulog V2 — Becayiş İlan Listesi Ekranı.
///
/// Arama, filtre chipleri, kurum kategori ikonları ve
/// infinite scroll destekli ilan listesi.
class BecayisListScreen extends ConsumerStatefulWidget {
  const BecayisListScreen({super.key, this.initialRole});

  final String? initialRole;

  @override
  ConsumerState<BecayisListScreen> createState() => _BecayisListScreenState();
}

class _BecayisListScreenState extends ConsumerState<BecayisListScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      final notifier = ref.read(becayisProvider.notifier);
      // Sayfaya girerken filtreleri temizle
      notifier.clearFilters();
      if (widget.initialRole != null) {
        notifier.setRole(widget.initialRole!);
      } else {
        notifier.loadAds();
      }
    });

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        ref.read(becayisProvider.notifier).loadMore();
      }
    });

    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(becayisProvider.notifier).setSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  String get _pageTitle {
    final role = ref.read(becayisProvider).selectedRole?.toLowerCase();
    if (role == 'isci') return 'Kamu İşçisi Becayiş';
    if (role == 'memur') return 'Memur Becayiş';
    return 'Becayiş İlanları';
  }

  void _showCreateOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Ne yapmak istiyorsunuz?',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _buildOptionTile(
                icon: Icons.edit_note_rounded,
                label: 'İlan Ver',
                subtitle: 'Yeni becayiş ilanı oluşturun',
                color: AppColors.secondary,
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/becayis/create');
                },
              ),
              const Divider(height: 1, indent: 60),
              _buildOptionTile(
                icon: Icons.auto_awesome_rounded,
                label: 'Yapay Zeka Analizi',
                subtitle: 'İlanlarınızı yapay zeka ile analiz edin',
                color: Colors.deepPurple,
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Yapay Zeka Analizi yakında aktif olacak!'),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 16,
        color: Colors.grey.shade400,
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(becayisProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _pageTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Filtreler',
            onPressed: () => _showFilterSheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateOptions(context),
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: Column(
        children: [
          // ── Sabit İlan Sayısı Badge ────────────────────
          _buildCountBadge(state, theme),

          // ── Arama Çubuğu ───────────────────────────────
          _buildSearchBar(),

          // ── Aktif Filtre Bilgisi ────────────────────────
          if (state.selectedInstitution != null ||
              state.selectedCity != null ||
              (state.searchQuery != null && state.searchQuery!.isNotEmpty))
            _buildActiveFilterBanner(state, theme),

          // ── İlan Listesi ───────────────────────────────
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.ads.isEmpty
                ? _buildEmptyState(theme)
                : RefreshIndicator(
                    onRefresh: () =>
                        ref.read(becayisProvider.notifier).loadAds(),
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                      itemCount:
                          state.ads.length + (state.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == state.ads.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        }

                        final ad = state.ads[index];
                        return BecayisCard(
                          ad: ad,
                          onTap: () => context.push('/becayis/detail/${ad.id}'),
                          isFavorite: state.favoriteIds.contains(ad.id),
                          currentUserId: ref.read(authProvider).currentUser?.id,
                          onFavorite: () => ref
                              .read(becayisProvider.notifier)
                              .toggleFavorite(ad.id),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ── Sabit İlan Sayısı Badge ────────────────────────────────

  Widget _buildCountBadge(BecayisState state, ThemeData theme) {
    final role = state.selectedRole?.toLowerCase();
    int roleCount = state.totalAds;
    if (role == 'isci') roleCount = state.isciCount;
    if (role == 'memur') roleCount = state.memurCount + state.sozlesmeliCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.06),
        border: Border(
          bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.list_alt_rounded, size: 16, color: AppColors.secondary),
          const SizedBox(width: 6),
          Text(
            state.ads.length < roleCount
                ? '${state.ads.length} / $roleCount ilan gösteriliyor'
                : '$roleCount aktif ilan',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.secondary,
            ),
          ),
          if (state.totalAds > 0 && role != null) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Toplam: ${state.totalAds}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Arama Çubuğu ──────────────────────────────────────────

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Şehir, kurum veya anahtar kelime ...',
            hintStyle: TextStyle(color: AppColors.textHint, fontSize: 14),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: AppColors.secondary,
              size: 22,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      ref.read(becayisProvider.notifier).setSearch(null);
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterChip(
    IconData icon,
    String label,
    bool isActive,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.secondary.withValues(alpha: 0.1)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? AppColors.secondary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? AppColors.secondary : AppColors.textHint,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive
                      ? AppColors.secondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Aktif Filtre Banner ────────────────────────────────────

  Widget _buildActiveFilterBanner(BecayisState state, ThemeData theme) {
    final filters = <String>[];
    if (state.selectedCity != null) filters.add('Şehir: ${state.selectedCity}');
    if (state.selectedInstitution != null) {
      filters.add('Kurum: ${state.selectedInstitution}');
    }
    if (state.searchQuery != null && state.searchQuery!.isNotEmpty) {
      filters.add('Arama: ${state.searchQuery}');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.secondary.withValues(alpha: 0.05),
      child: Row(
        children: [
          Icon(Icons.filter_alt_rounded, size: 16, color: AppColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              filters.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.secondary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          GestureDetector(
            onTap: () {
              _searchController.clear();
              ref.read(becayisProvider.notifier).clearFilters();
              // Restore the role after clearing if we entered with a specific role
              if (widget.initialRole != null) {
                ref.read(becayisProvider.notifier).setRole(widget.initialRole!);
              }
            },
            child: const Icon(Icons.close, size: 16, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  // ── Boş Durum ─────────────────────────────────────────────

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.swap_horiz_rounded,
              size: 64,
              color: AppColors.textHint.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Henüz ilan bulunamadı',
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Filtrelerinizi değiştirerek tekrar deneyebilirsiniz.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textHint,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ── Bottom Sheets ─────────────────────────────────────────

  void _showCitySheet(BuildContext context) {
    final cities = [
      'Adana',
      'Adıyaman',
      'Afyon',
      'Ağrı',
      'Aksaray',
      'Amasya',
      'Ankara',
      'Antalya',
      'Ardahan',
      'Artvin',
      'Aydın',
      'Balıkesir',
      'Bartın',
      'Batman',
      'Bayburt',
      'Bilecik',
      'Bingöl',
      'Bitlis',
      'Bolu',
      'Burdur',
      'Bursa',
      'Çanakkale',
      'Çankırı',
      'Çorum',
      'Denizli',
      'Diyarbakır',
      'Düzce',
      'Edirne',
      'Elazığ',
      'Erzincan',
      'Erzurum',
      'Eskişehir',
      'Gaziantep',
      'Giresun',
      'Gümüşhane',
      'Hakkari',
      'Hatay',
      'Iğdır',
      'Isparta',
      'İstanbul',
      'İzmir',
      'Kahramanmaraş',
      'Karabük',
      'Karaman',
      'Kars',
      'Kastamonu',
      'Kayseri',
      'Kırıkkale',
      'Kırklareli',
      'Kırşehir',
      'Kilis',
      'Kocaeli',
      'Konya',
      'Kütahya',
      'Malatya',
      'Manisa',
      'Mardin',
      'Mersin',
      'Muğla',
      'Muş',
      'Nevşehir',
      'Niğde',
      'Ordu',
      'Osmaniye',
      'Rize',
      'Sakarya',
      'Samsun',
      'Siirt',
      'Sinop',
      'Sivas',
      'Şanlıurfa',
      'Şırnak',
      'Tekirdağ',
      'Tokat',
      'Trabzon',
      'Tunceli',
      'Uşak',
      'Van',
      'Yalova',
      'Yozgat',
      'Zonguldak',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Şehir Seçin',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                children: cities
                    .map(
                      (city) => ListTile(
                        title: Text(city),
                        onTap: () {
                          ref.read(becayisProvider.notifier).setCity(city);
                          Navigator.pop(ctx);
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          final state = ref.read(becayisProvider);
          return Padding(
            padding: const EdgeInsets.all(20),
            child: ListView(
              controller: scrollController,
              children: [
                const Text(
                  'Filtreler',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),

                // ── Aktif Filtreler ─────────────────────
                if (state.selectedCity != null)
                  _filterItem('Şehir', state.selectedCity!),
                if (state.selectedRole != null)
                  _filterItem('Kadro', _roleLabel(state.selectedRole!)),
                if (state.selectedInstitution != null)
                  _filterItem('Kurum', state.selectedInstitution!),
                if (state.searchQuery != null && state.searchQuery!.isNotEmpty)
                  _filterItem('Arama', state.searchQuery!),

                const SizedBox(height: 16),

                // ── Kadro Seçimi ────────────────────────
                const Text(
                  'Kadro Türü',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _filterChip(
                      Icons.engineering_rounded,
                      'İşçi',
                      state.selectedRole == 'isci',
                      () {
                        ref.read(becayisProvider.notifier).setRole('isci');
                        Navigator.pop(ctx);
                      },
                    ),
                    _filterChip(
                      Icons.account_balance_rounded,
                      'Memur',
                      state.selectedRole == 'memur',
                      () {
                        ref.read(becayisProvider.notifier).setRole('memur');
                        Navigator.pop(ctx);
                      },
                    ),
                    _filterChip(
                      Icons.badge_rounded,
                      'Sözleşmeli',
                      state.selectedRole == 'sozlesmeli',
                      () {
                        ref
                            .read(becayisProvider.notifier)
                            .setRole('sozlesmeli');
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── Şehir Seçimi ───────────────────────
                const Text(
                  'Şehir',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _showCitySheet(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          state.selectedCity ?? 'Şehir seçin...',
                          style: TextStyle(
                            color: state.selectedCity != null
                                ? AppColors.textPrimary
                                : AppColors.textHint,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: AppColors.textHint,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Kurum Kategorileri ──────────────────
                const Text(
                  'Kurum Kategorisi',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                _buildCategoryGrid(ctx),

                const SizedBox(height: 24),

                // ── Temizle ────────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      _searchController.clear();
                      ref.read(becayisProvider.notifier).clearFilters();
                      if (widget.initialRole != null) {
                        ref
                            .read(becayisProvider.notifier)
                            .setRole(widget.initialRole!);
                      }
                      Navigator.pop(ctx);
                    },
                    child: const Text('Tüm Filtreleri Temizle'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Kurum Kategorileri Grid ─────────────────────────────────

  Widget _buildCategoryGrid(BuildContext ctx) {
    final categories = [
      _Category(Icons.local_hospital_rounded, 'Sağlık', 'Sağlık'),
      _Category(Icons.account_balance_rounded, 'Belediye', 'Belediye'),
      _Category(Icons.directions_bus_rounded, 'Ulaştırma', 'Ulaştırma'),
      _Category(Icons.bolt_rounded, 'Enerji', 'Enerji'),
      _Category(Icons.forest_rounded, 'Orman', 'Orman'),
      _Category(Icons.school_rounded, 'Eğitim', 'Eğitim'),
      _Category(Icons.gavel_rounded, 'Adalet', 'Adalet'),
      _Category(Icons.shield_rounded, 'İçişleri', 'İçişleri'),
      _Category(Icons.security_rounded, 'Emniyet', 'Emniyet'),
      _Category(Icons.mosque_rounded, 'Diyanet', 'Diyanet'),
    ];

    final selectedInst = ref.read(becayisProvider).selectedInstitution;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: categories.map((cat) {
        final isActive =
            selectedInst != null &&
            cat.institutionFilter.toLowerCase() == selectedInst.toLowerCase();

        return GestureDetector(
          onTap: () {
            final notifier = ref.read(becayisProvider.notifier);
            if (isActive) {
              notifier.setInstitution(null);
            } else {
              notifier.setInstitution(cat.institutionFilter);
            }
            Navigator.pop(ctx);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.secondary.withValues(alpha: 0.1)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActive ? AppColors.secondary : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  cat.icon,
                  size: 18,
                  color: isActive ? AppColors.secondary : AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  cat.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: isActive
                        ? AppColors.secondary
                        : AppColors.textSecondary,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _filterItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'isci':
        return 'İşçi';
      case 'memur':
        return 'Memur';
      case 'sozlesmeli':
        return 'Sözleşmeli';
      default:
        return role;
    }
  }
}

// ── Yardımcı Model ──────────────────────────────────────────

class _Category {
  const _Category(this.icon, this.label, this.institutionFilter);
  final IconData icon;
  final String label;
  final String institutionFilter;
}
