import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../becayis/presentation/providers/becayis_provider.dart';
import '../../../becayis/presentation/widgets/becayis_card.dart';

/// Kamulog V2 — İlanlarım Ekranı.
///
/// Kullanıcının kendi becayiş ilanlarını listeler.
/// Premium ilanı öne çıkarma (boost) butonu içerir.
class MyListingsScreen extends ConsumerStatefulWidget {
  const MyListingsScreen({super.key});

  @override
  ConsumerState<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends ConsumerState<MyListingsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(becayisProvider.notifier).loadMyListings());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(becayisProvider);
    final myAds = state.myAds;
    final user = ref.watch(authProvider).currentUser;
    final isUserPremium = user?.isPremium == true;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('İlanlarım')),
      body: state.isLoading && myAds.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : myAds.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.list_alt_rounded,
                    size: 72,
                    color: AppColors.textHint.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Henüz ilanınız yok',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Becayiş ilanı vererek başlayın.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(becayisProvider.notifier).loadMyListings(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: myAds.length,
                itemBuilder: (context, index) {
                  final ad = myAds[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        BecayisCard(
                          ad: ad,
                          onTap: () => context.push('/becayis/detail/${ad.id}'),
                        ),
                        // Öne Çıkar butonu (sadece premium kullanıcılar)
                        if (isUserPremium && !ad.isPremium)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _boostAd(ad.id),
                                icon: const Icon(
                                  Icons.local_fire_department_rounded,
                                  color: Colors.orange,
                                  size: 20,
                                ),
                                label: const Text('Öne Çıkar'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.orange,
                                  side: const BorderSide(color: Colors.orange),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (ad.isPremium)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF6B35),
                                    Color(0xFFFF9800),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.local_fire_department_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Premium — Öne Çıkarıldı',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // ── İlan İşlem Butonları ──────
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              // Düzenle
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final result = await context.push<bool>(
                                      '/becayis/edit',
                                      extra: ad,
                                    );
                                    if (result == true && context.mounted) {
                                      ref
                                          .read(becayisProvider.notifier)
                                          .loadMyListings();
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.edit_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Düzenle'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.secondary,
                                    side: const BorderSide(
                                      color: AppColors.secondary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Yayından Kaldır
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _removeListing(ad.id),
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: AppColors.error,
                                    size: 18,
                                  ),
                                  label: const Text('Kaldır'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(
                                      color: AppColors.error,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }

  Future<void> _boostAd(String adId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlanı Öne Çıkar'),
        content: const Text(
          'Bu ilanı öne çıkarmak istiyor musunuz? '
          'İlanınız üst sıralarda gösterilecek ve Premium rozeti alacaktır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.local_fire_department_rounded, size: 18),
            label: const Text('Öne Çıkar'),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final ok = await ref.read(becayisProvider.notifier).boostAd(adId);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'İlanınız öne çıkarıldı! 🔥'
                : 'İlan öne çıkarılamadı. Yeterli jeton olmayabilir.',
          ),
          backgroundColor: ok ? AppColors.success : AppColors.error,
        ),
      );
      // Listeyi yenile
      if (ok) {
        await ref.read(becayisProvider.notifier).loadMyListings();
      }
    }
  }

  Future<void> _removeListing(String adId) async {
    final reasons = [
      'İhtiyacım kalmadı',
      'Becayiş gerçekleşti',
      'Yanlış bilgi girdim',
      'Diğer',
    ];

    String selectedReason = reasons.first;
    final customController = TextEditingController();
    bool showCustom = false;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.remove_circle_outline_rounded,
                color: AppColors.error,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'İlanı Yayından Kaldır',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kaldırma gerekçenizi seçin:',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: reasons
                    .map(
                      (r) => ChoiceChip(
                        label: Text(r, style: const TextStyle(fontSize: 13)),
                        selected: selectedReason == r,
                        onSelected: (selected) {
                          if (selected) {
                            setModalState(() {
                              selectedReason = r;
                              showCustom = r == 'Diğer';
                            });
                          }
                        },
                        selectedColor: AppColors.primary.withValues(
                          alpha: 0.15,
                        ),
                        labelStyle: TextStyle(
                          color: selectedReason == r
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontWeight: selectedReason == r
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    )
                    .toList(),
              ),
              if (showCustom) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: customController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Gerekçenizi yazın...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () {
                final reason = showCustom
                    ? customController.text.trim().isNotEmpty
                          ? customController.text.trim()
                          : 'Diğer'
                    : selectedReason;
                Navigator.pop(ctx, reason);
              },
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Kaldır'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    final ok = await ref
        .read(becayisProvider.notifier)
        .removeListing(adId, result);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'İlanınız yayından kaldırıldı.'
                : 'İlan kaldırılamadı. Lütfen tekrar deneyin.',
          ),
          backgroundColor: ok ? AppColors.success : AppColors.error,
        ),
      );
    }
  }
}
