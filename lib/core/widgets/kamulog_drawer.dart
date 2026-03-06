import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../theme/app_colors.dart';
import 'premium_avatar.dart';

/// Kamulog V2 — Premium Drawer (Yan Menü).
///
/// Night Blue / Electric Turquoise temaya uygun, Avatar + Ad + Jeton header,
/// ve ana menü öğelerini barındırır.
class KamulogDrawer extends ConsumerWidget {
  const KamulogDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).currentUser;
    final theme = Theme.of(context);

    return Drawer(
      backgroundColor: AppColors.surface,
      child: Column(
        children: [
          // ── Header ──────────────────────────────────────
          _DrawerHeader(user: user, theme: theme),

          const SizedBox(height: 8),

          // ── Menü Öğeleri ───────────────────────────────
          _MenuItem(
            icon: Icons.home_rounded,
            label: 'Ana Sayfa',
            onTap: () {
              Navigator.pop(context);
              context.go('/');
            },
          ),
          _MenuItem(
            icon: Icons.swap_horiz_rounded,
            label: 'Becayiş İlanları',
            onTap: () {
              Navigator.pop(context);
              context.push('/becayis');
            },
          ),
          _MenuItem(
            icon: Icons.work_outline_rounded,
            label: 'İş İlanları',
            onTap: () => Navigator.pop(context),
            enabled: false,
          ),
          _MenuItem(
            icon: Icons.support_agent_rounded,
            label: 'Danışmanlık',
            onTap: () => Navigator.pop(context),
            enabled: false,
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 32),
          ),

          _MenuItem(
            icon: Icons.settings_rounded,
            label: 'Ayarlar',
            onTap: () => Navigator.pop(context),
            enabled: false,
          ),

          const Spacer(),

          // ── Çıkış ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
              ),
              title: Text(
                'Çıkış Yap',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Drawer Header
// ──────────────────────────────────────────────────────────────

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.user, required this.theme});

  final dynamic user;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 24,
        20,
        20,
      ),
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          PremiumAvatar(
            avatarUrl: user?.avatarUrl,
            radius: 30,
            isPremium: user?.isPremium ?? false,
            fallbackIcon: Icons.person_rounded,
            borderWidth: 2.5,
          ),

          const SizedBox(height: 14),

          // İsim + Premium Rozet
          Row(
            children: [
              Flexible(
                child: Text(
                  user?.displayName ?? 'Kullanıcı',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (user?.isPremium == true) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF1DA1F2),
                  size: 20,
                ),
              ],
            ],
          ),

          const SizedBox(height: 4),

          // Email / Telefon
          Text(
            user?.email ?? '',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 10),

          // Jeton + Profilim butonu
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.toll_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${user?.credits ?? 0} Jeton',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  context.push('/profile');
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Profilim',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Menü öğesi
// ──────────────────────────────────────────────────────────────

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.primary.withValues(alpha: 0.06)
                : AppColors.border.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 20,
            color: enabled ? AppColors.primary : AppColors.textHint,
          ),
        ),
        title: Text(
          label,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: enabled ? AppColors.textPrimary : AppColors.textHint,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: !enabled
            ? Text(
                'Yakında',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.textHint,
                ),
              )
            : const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textHint,
              ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
