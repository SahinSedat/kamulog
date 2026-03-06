import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/becayis_provider.dart';

/// Kamulog V2 — Becayiş Giriş Ekranı.
///
/// Önceki uygulamadaki gibi personel kategorisi seçim ekranı.
/// Toplam ilan sayısı gösterilir.
class BecayisEntryScreen extends ConsumerStatefulWidget {
  const BecayisEntryScreen({super.key});

  @override
  ConsumerState<BecayisEntryScreen> createState() => _BecayisEntryScreenState();
}

class _BecayisEntryScreenState extends ConsumerState<BecayisEntryScreen> {
  @override
  void initState() {
    super.initState();
    // Toplam ilan sayısını yükle
    Future.microtask(() {
      ref.read(becayisProvider.notifier).loadAds();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).currentUser;
    final state = ref.watch(becayisProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Becayiş',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => context.push('/profile'),
              child: PremiumAvatar(
                avatarUrl: user?.avatarUrl,
                radius: 16,
                isPremium: user?.isPremium ?? false,
                fallbackIcon: Icons.person,
                borderWidth: 2,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),

            // ── İkon ─────────────────────────────────────
            Icon(
              Icons.swap_horiz_rounded,
              size: 64,
              color: AppColors.secondary,
            ),

            const SizedBox(height: 16),

            // ── Başlık ───────────────────────────────────
            Text(
              'Becayiş İlanları',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 8),

            // ── Toplam ilan sayısı ───────────────────────
            if (state.totalAds > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${state.totalAds} aktif ilan  •  İşçi: ${state.isciCount}  •  Memur: ${state.memurCount + state.sozlesmeliCount}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

            const SizedBox(height: 8),

            Text(
              'İlanları görüntülemek için personel kategorinizi seçin',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 28),

            // ── Kategori Kartları ─────────────────────────
            _CategoryCard(
              icon: Icons.account_balance_rounded,
              title: '657 Memur / Sözleşmeli',
              subtitle:
                  '${state.memurCount + state.sozlesmeliCount} ilan  •  Devlet memurları ve sözleşmeli personel',
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              onTap: () => context.push('/becayis/list?role=memur'),
            ),

            const SizedBox(height: 16),

            _CategoryCard(
              icon: Icons.engineering_rounded,
              title: '4D Kamu İşçisi',
              subtitle:
                  '${state.isciCount} ilan  •  Kadrolu ve geçici işçi personel',
              gradient: const LinearGradient(
                colors: [Color(0xFF059669), Color(0xFF34D399)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              onTap: () => context.push('/becayis/list?role=isci'),
            ),

            const SizedBox(height: 24),

            // ── Tüm İlanlar ─────────────────────────────
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(
                    color: AppColors.secondary.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.list_alt_rounded),
                label: Text(
                  'Tüm İlanları Gör (${state.totalAds})',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
                onPressed: () => context.push('/becayis/list'),
              ),
            ),

            const SizedBox(height: 24),

            // ── Alt not ──────────────────────────────────
            Text(
              'Tüm ilanlar admin onayından geçmektedir.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Kategori Kartı
// ──────────────────────────────────────────────────────────────

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withValues(alpha: 0.7),
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}
