import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium_avatar.dart';
import '../../domain/entities/becayis_ad.dart';

/// Kamulog V2 — Becayiş İlan Kartı.
///
/// Önceki uygulamadaki kart tasarımını birebir taklit eder:
/// Avatar + İsim + Tarih, Başlık, Şehir→Şehir, Kurum, Rol, Kaydet/Mesaj
class BecayisCard extends StatelessWidget {
  const BecayisCard({
    super.key,
    required this.ad,
    required this.onTap,
    this.onFavorite,
    this.isFavorite = false,
    this.currentUserId,
  });

  final BecayisAd ad;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;
  final bool isFavorite;
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Üst: Avatar + İsim + Tarih + VIP ───
            _buildHeader(theme),

            const SizedBox(height: 8),

            // ── 2. Başlık ──────────────────────────────
            Text(
              ad.title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 8),

            // ── 3. Şehir → Şehir Geçişi ───────────────
            _buildRouteRow(theme),

            const SizedBox(height: 6),

            // ── 4. Ünvan + Kurum + Atama Yöntemi ───────
            _buildMetaRow(theme),

            const SizedBox(height: 8),

            // ── 5. Alt: Rol Badge + Kaydet + Mesaj ─────
            _buildFooter(context, theme),
          ],
        ),
      ),
    );
  }

  // ── Header: Avatar + İsim/Tarih + VIP ──────────────────────

  Widget _buildHeader(ThemeData theme) {
    final ownerName = ad.owner?.displayName ?? 'Anonim';
    final timeAgo = _timeAgo(ad.createdAt);

    return Row(
      children: [
        // Avatar
        _buildAvatar(),
        const SizedBox(width: 10),

        // İsim + Tarih
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      ownerName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (ad.owner?.isPremium == true) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified,
                      size: 16,
                      color: Color(0xFF1DA1F2),
                    ),
                  ],
                ],
              ),
              Text(
                timeAgo,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.textHint,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),

        // Premium Badge
        if (ad.isPremium)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🔥', style: TextStyle(fontSize: 12)),
                SizedBox(width: 3),
                Text(
                  'Öne Çıkan',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

        // Durum Badge (pending, pending_edit, removed)
        if (ad.status != 'published') ...[
          if (ad.isPremium) const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _statusColor(ad.status).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: _statusColor(ad.status).withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              _statusLabel(ad.status),
              style: TextStyle(
                color: _statusColor(ad.status),
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAvatar() {
    final owner = ad.owner;
    final initial = owner?.firstName?.isNotEmpty == true
        ? owner!.firstName![0]
        : '?';
    return PremiumAvatar(
      avatarUrl: owner?.avatarUrl,
      radius: 22,
      isPremium: owner?.isPremium ?? false,
      fallbackInitial: initial,
      borderWidth: 2.5,
    );
  }

  // ── Şehir Geçişi ──────────────────────────────────────────

  Widget _buildRouteRow(ThemeData theme) {
    return Row(
      children: [
        // Mevcut şehir
        const Icon(Icons.location_on, size: 16, color: Colors.redAccent),
        const SizedBox(width: 3),
        Text(
          ad.currentCity ?? '?',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),

        // Ok
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.swap_horiz_rounded,
            size: 18,
            color: AppColors.textHint,
          ),
        ),

        // Hedef şehir
        Text(
          ad.targetCity ?? '?',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 3),
        const Icon(Icons.flag_rounded, size: 16, color: AppColors.success),
      ],
    );
  }

  // ── Kurum + Branş ─────────────────────────────────────────

  Widget _buildMetaRow(ThemeData theme) {
    final parts = <String>[];
    // Önce ünvan (owner'dan veya branch'ten)
    final ownerUnvan = ad.owner?.unvan;
    if (ownerUnvan != null && ownerUnvan.isNotEmpty) {
      parts.add(ownerUnvan);
    } else if (ad.branch != null && ad.branch!.isNotEmpty) {
      parts.add(ad.branch!);
    }
    // Kurum
    if (ad.institution?.name != null) parts.add(ad.institution!.name!);
    // Atama yöntemi
    final atamaYontemi = ad.owner?.atamaYontemi ?? ad.assignmentMethod;
    if (atamaYontemi != null && atamaYontemi.isNotEmpty) {
      parts.add(atamaYontemi);
    }

    if (parts.isEmpty) return const SizedBox.shrink();

    return Row(
      children: [
        Icon(Icons.info_outline_rounded, size: 13, color: AppColors.textHint),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            parts.join(' · '),
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ── Alt satır ─────────────────────────────────────────────

  Widget _buildFooter(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        // Rol badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
          ),
          child: Text(
            _roleText(ad.role),
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.info,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ),

        // Görüntülenme
        const SizedBox(width: 6),
        Icon(Icons.visibility_outlined, size: 14, color: AppColors.textHint),
        const SizedBox(width: 2),
        Text(
          '${ad.viewCount}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.textHint,
            fontSize: 11,
          ),
        ),

        // İlan Kodu
        if (ad.adNumber != null) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.textHint.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                ad.adNumber!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.textHint,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],

        const Spacer(),

        // Kaydet (animasyonlu kalp)
        GestureDetector(
          onTap: onFavorite,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return ScaleTransition(scale: animation, child: child);
            },
            child: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              key: ValueKey(isFavorite),
              size: 22,
              color: isFavorite ? Colors.redAccent : AppColors.textHint,
            ),
          ),
        ),

        const SizedBox(width: 14),

        // Mesaj
        GestureDetector(
          onTap: () {
            if (ad.owner != null) {
              if (currentUserId != null && ad.owner!.id == currentUserId) {
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Kendi ilanınıza mesaj gönderemezsiniz.'),
                    ),
                  );
                return;
              }
              context.pushNamed(
                'chat-detail',
                queryParameters: {
                  'conversationId': 'new_${ad.owner!.id}',
                  'userName': ad.owner!.displayName,
                  'userId': ad.owner!.id,
                  'listingId': ad.id,
                },
              );
            }
          },
          child: Icon(
            Icons.chat_bubble_outline_rounded,
            size: 20,
            color: AppColors.textHint,
          ),
        ),
      ],
    );
  }

  // ── Yardımcılar ───────────────────────────────────────────

  String _roleText(String? role) {
    if (role == null) return '-';
    switch (role.toLowerCase()) {
      case 'memur':
        return 'Memur';
      case 'isci':
        return 'İşçi';
      case 'sozlesmeli':
        return 'Sözleşmeli';
      default:
        return role;
    }
  }

  String _timeAgo(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes} dakika önce';
    if (diff.inHours < 24) return '${diff.inHours} saat önce';
    if (diff.inDays == 1) return 'bir gün önce';
    if (diff.inDays < 30) return '${diff.inDays} gün önce';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()} ay önce';
    return '${(diff.inDays / 365).floor()} yıl önce';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'pending_edit':
        return Colors.blue;
      case 'removed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return '⏳ Onay Bekliyor';
      case 'pending_edit':
        return '✏️ Düzenleme Bekliyor';
      case 'removed':
        return '🚫 Kaldırıldı';
      default:
        return status;
    }
  }
}
