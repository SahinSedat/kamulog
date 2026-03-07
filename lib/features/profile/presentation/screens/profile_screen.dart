import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../../core/widgets/premium_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../becayis/presentation/providers/becayis_provider.dart';

/// Kamulog V2 — Profil Ekranı.
///
/// Admin paneliyle senkronize okuma ekranı.
/// Jeton, Premium durumu ve kayıt tarihi SADECE OKUNABİLİR.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Profil ekranı açıldığında sunucudan tazele (jeton, premium vb.)
    Future.microtask(() => ref.read(authProvider.notifier).refreshProfile());
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).currentUser;
    final theme = Theme.of(context);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ── Avatar + İsim ────────────────────────────
            _AvatarSection(user: user, theme: theme),

            const SizedBox(height: 24),

            // ── İstatistik Kartları (Read-Only) ──────────
            _StatsRow(user: user, theme: theme),

            const SizedBox(height: 24),

            // ── Bilgilerim ──────────────────────────────
            _ActionCard(
              icon: Icons.person_outline_rounded,
              color: AppColors.info,
              title: 'Bilgilerim',
              subtitle: 'Kişisel ve çalışma bilgilerinizi görüntüleyin',
              onTap: () => context.push('/profile/edit'),
            ),

            const SizedBox(height: 12),

            // ── Mesajlarım ─────────────────────────────
            Consumer(
              builder: (context, ref, _) {
                final chatState = ref.watch(chatProvider);
                final totalUnread = chatState.conversations.fold<int>(
                  0,
                  (sum, c) => sum + c.unreadCount,
                );
                return _ActionCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  color: AppColors.secondary,
                  title: 'Mesajlarım',
                  subtitle: 'Sohbetlerinizi görüntüleyin',
                  badge: totalUnread > 0 ? totalUnread : null,
                  onTap: () => context.push('/chat'),
                );
              },
            ),

            const SizedBox(height: 12),

            // ── Favorilerim ─────────────────────────────
            _FavoritesCard(theme: theme),

            const SizedBox(height: 12),

            // ── İlanlarım ─────────────────────────────
            _MyListingsCard(theme: theme),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Avatar + İsim + Unvan
// ──────────────────────────────────────────────────────────────

class _AvatarSection extends StatelessWidget {
  const _AvatarSection({required this.user, required this.theme});

  final dynamic user;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            PremiumAvatar(
              avatarUrl: user.avatarUrl,
              radius: 44,
              isPremium: user.isPremium == true,
              fallbackIcon: Icons.person_rounded,
              borderWidth: 3.5,
            ),
            if (user.isVerified)
              Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: AppColors.info,
                  size: 22,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              user.displayName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (user.isPremium) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.verified_rounded,
                color: Color(0xFF1DA1F2),
                size: 22,
              ),
            ],
          ],
        ),
        if (user.title != null) ...[
          const SizedBox(height: 4),
          Text(
            user.title!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────
// 3'lü İstatistik Kartları (Read-Only)
// ──────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.user, required this.theme});

  final dynamic user;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          icon: Icons.toll_rounded,
          label: 'Jeton',
          value: '${user.credits}',
          color: AppColors.accent,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.workspace_premium_rounded,
          label: 'Durum',
          value: user.isPremium ? 'Premium' : 'Standart',
          color: user.isPremium ? AppColors.accent : AppColors.secondary,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.calendar_today_rounded,
          label: 'Kayıt',
          value: _formatDate(user.createdAt),
          color: AppColors.info,
        ),
      ],
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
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
// Aksiyon Kartı (Bilgilerim, vs.)
// ──────────────────────────────────────────────────────────────

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                if (badge != null)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        badge! > 99 ? '99+' : '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Favorilerim Kartı
// ──────────────────────────────────────────────────────────────

class _FavoritesCard extends ConsumerWidget {
  const _FavoritesCard({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favCount = ref.watch(becayisProvider).favoriteIds.length;

    return GestureDetector(
      onTap: () => context.push('/profile/favorites'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.red,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Favorilerim',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    favCount > 0
                        ? '$favCount ilan favorilerde'
                        : 'Henüz favori ilanınız yok',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// İlanlarım Kartı
// ──────────────────────────────────────────────────────────────

class _MyListingsCard extends StatelessWidget {
  const _MyListingsCard({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/profile/my-listings'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.list_alt_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'İlanlarım',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Yayındaki ilanlarınızı yönetin',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
