import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/becayis_ad.dart';
import '../providers/becayis_provider.dart';

/// Kamulog V2 — Becayiş İlan Detay Ekranı.
///
/// İlan bilgileri, favori, şikayet ve mesaj gönderme aksiyonları.
class BecayisDetailScreen extends ConsumerStatefulWidget {
  const BecayisDetailScreen({super.key, required this.adId});

  final String adId;

  @override
  ConsumerState<BecayisDetailScreen> createState() =>
      _BecayisDetailScreenState();
}

class _BecayisDetailScreenState extends ConsumerState<BecayisDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(becayisProvider.notifier).loadDetail(widget.adId);
      ref.read(becayisProvider.notifier).loadFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(becayisProvider);
    final ad = state.selectedAd;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('İlan Detayı'),
        actions: [
          // Favoriye ekle/çıkar
          IconButton(
            icon: Icon(
              state.favoriteIds.contains(ad?.id ?? '')
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: state.favoriteIds.contains(ad?.id ?? '')
                  ? Colors.red
                  : null,
            ),
            tooltip: state.favoriteIds.contains(ad?.id ?? '')
                ? 'Favoriden Çıkar'
                : 'Favoriye Ekle',
            onPressed: () async {
              if (ad == null) return;
              final ok = await ref
                  .read(becayisProvider.notifier)
                  .toggleFavorite(ad.id);
              if (ok && context.mounted) {
                final isFav = ref
                    .read(becayisProvider)
                    .favoriteIds
                    .contains(ad.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isFav ? 'Favorilere eklendi.' : 'Favorilerden çıkarıldı.',
                    ),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
          ),
          // Şikayet et
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Şikayet Et',
            onPressed: () => _showReportDialog(context),
          ),
          // Düzenle butonu — sadece ilan sahibi görür
          if (ad != null &&
              ad.owner?.id == ref.read(authProvider).currentUser?.id)
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              tooltip: 'İlanı Düzenle',
              onPressed: () async {
                final result = await context.push<bool>(
                  '/becayis/edit',
                  extra: ad,
                );
                if (result == true && context.mounted) {
                  ref.read(becayisProvider.notifier).loadDetail(ad.id);
                }
              },
            ),
          // Sil butonu — sadece ilan sahibi görür
          if (ad != null &&
              ad.owner?.id == ref.read(authProvider).currentUser?.id)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              tooltip: 'İlanı Sil',
              onPressed: () => _showDeleteDialog(context, ad),
            ),
        ],
      ),
      body: state.detailLoading
          ? const Center(child: CircularProgressIndicator())
          : ad == null
          ? const Center(child: Text('İlan bulunamadı.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── İlan Kodu (kopyalanabilir) ──────
                  if (ad.adNumber != null)
                    _AdCodeCard(adNumber: ad.adNumber!, theme: theme),
                  if (ad.adNumber != null) const SizedBox(height: 12),

                  // ── Başlık + Premium ───────────────
                  _TitleCard(ad: ad, theme: theme),
                  const SizedBox(height: 12),

                  // ── Şehir geçişi ───────────────────
                  _RouteCard(ad: ad, theme: theme),
                  const SizedBox(height: 12),

                  // ── Detay bilgileri ────────────────
                  _InfoCard(
                    title: 'İlan Bilgileri',
                    items: [
                      _InfoItem('Kadro/Unvan', ad.role ?? '-'),
                      _InfoItem('Branş', ad.branch ?? '-'),
                      _InfoItem('Atama Yöntemi', ad.assignmentMethod ?? '-'),
                      _InfoItem('Durum', ad.statusText),
                      _InfoItem('Görüntülenme', '${ad.viewCount}'),
                      _InfoItem('Yayın Tarihi', _formatDate(ad.createdAt)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── Kurum ──────────────────────────
                  if (ad.institution?.name != null) ...[
                    _InfoCard(
                      title: 'Kurum',
                      items: [_InfoItem('Kurum Adı', ad.institution!.name!)],
                    ),
                    const SizedBox(height: 12),
                  ],

                  // ── Açıklama ──────────────────────
                  if (ad.description != null && ad.description!.isNotEmpty) ...[
                    _DescriptionCard(
                      description: ad.description!,
                      theme: theme,
                    ),
                    const SizedBox(height: 12),
                  ],

                  // ── İlan Sahibi ────────────────────
                  if (ad.owner != null)
                    _OwnerCard(owner: ad.owner!, theme: theme),

                  // Mesaj butonu için boşluk
                  const SizedBox(height: 80),
                ],
              ),
            ),

      // ── Alt: Mesaj Butonu ──────────────────────────────────
      bottomNavigationBar: ad != null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.message_rounded),
                    label: const Text('İlan Sahibine Mesaj Gönder'),
                    onPressed: () {
                      if (ad.owner != null) {
                        final currentUserId = ref
                            .read(authProvider)
                            .currentUser
                            ?.id;
                        if (ad.owner!.id == currentUserId) {
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Kendi ilanınıza mesaj gönderemezsiniz.',
                                ),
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
                  ),
                ),
              ),
            )
          : null,
    );
  }

  void _showReportDialog(BuildContext context) {
    String? selectedReason;
    final otherController = TextEditingController();

    final reasons = [
      'Uygunsuz İçerik',
      'Spam',
      'Yanıltıcı Bilgi',
      'Kişisel Veri İhlali',
      'Sahte İlan',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('İlanı Şikayet Et'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Şikayet nedeninizi seçin:',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                ...reasons.map(
                  (reason) => ListTile(
                    leading: Icon(
                      selectedReason == reason
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: selectedReason == reason
                          ? AppColors.primary
                          : AppColors.textHint,
                      size: 22,
                    ),
                    title: Text(reason, style: const TextStyle(fontSize: 14)),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    onTap: () => setDialogState(() {
                      selectedReason = reason;
                    }),
                  ),
                ),
                ListTile(
                  leading: Icon(
                    selectedReason == 'Diğer'
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selectedReason == 'Diğer'
                        ? AppColors.primary
                        : AppColors.textHint,
                    size: 22,
                  ),
                  title: const Text('Diğer', style: TextStyle(fontSize: 14)),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  onTap: () => setDialogState(() {
                    selectedReason = 'Diğer';
                  }),
                ),
                if (selectedReason == 'Diğer') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: otherController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Şikayet nedeninizi yazın...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () async {
                if (selectedReason == null) return;
                final reason = selectedReason == 'Diğer'
                    ? (otherController.text.trim().isEmpty
                          ? 'Diğer'
                          : 'Diğer: ${otherController.text.trim()}')
                    : selectedReason!;

                final ad = ref.read(becayisProvider).selectedAd;
                if (ad == null) return;
                Navigator.pop(ctx);

                final ok = await ref
                    .read(becayisProvider.notifier)
                    .reportAd(ad.id, reason);

                if (ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Şikayetiniz iletildi.'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              child: const Text('Gönder'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd.MM.yyyy HH:mm').format(date);
  }

  /// İlan silme onay dialog'u.
  void _showDeleteDialog(BuildContext context, BecayisAd ad) {
    final reasonC = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_forever, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('İlanı Sil'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Bu işlemi geri alamazsınız. İlanınız kalıcı olarak kaldırılacaktır.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonC,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Silme gerekçesi (opsiyonel)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              final reason = reasonC.text.trim().isNotEmpty
                  ? reasonC.text.trim()
                  : 'Kullanıcı tarafından silindi';
              final ok = await ref
                  .read(becayisProvider.notifier)
                  .removeListing(ad.id, reason);
              if (!context.mounted) return;
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('İlan başarıyla silindi.'),
                    backgroundColor: AppColors.success,
                  ),
                );
                context.pop();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ref.read(becayisProvider).error ?? 'İlan silinemedi.',
                    ),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Alt Widgetlar
// ──────────────────────────────────────────────────────────────

class _InfoItem {
  const _InfoItem(this.label, this.value);
  final String label;
  final String value;
}

// ── Kopyalanabilir İlan Kodu Kartı ───────────────────────────

class _AdCodeCard extends StatelessWidget {
  const _AdCodeCard({required this.adNumber, required this.theme});
  final String adNumber;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.qr_code_2_rounded, size: 24, color: AppColors.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İlan Kodu',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textHint,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  adNumber,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                Clipboard.setData(ClipboardData(text: adNumber));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$adNumber kopyalandı!'),
                    backgroundColor: AppColors.success,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.copy_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      'Kopyala',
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
          ),
        ],
      ),
    );
  }
}

class _TitleCard extends StatelessWidget {
  const _TitleCard({required this.ad, required this.theme});
  final dynamic ad;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: ad.isPremium
            ? LinearGradient(
                colors: [
                  AppColors.accent.withValues(alpha: 0.1),
                  AppColors.accent.withValues(alpha: 0.03),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: ad.isPremium ? null : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ad.isPremium
              ? AppColors.accent.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ad.title ?? '',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (ad.isPremium)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '🔥 Öne Çıkan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              ad.statusText,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Rota kartı ───────────────────────────────────────────────

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.ad, required this.theme});
  final dynamic ad;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Icon(Icons.location_on, size: 24, color: AppColors.primary),
                const SizedBox(height: 6),
                Text(
                  ad.currentCity ?? '?',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (ad.currentDistrict != null)
                  Text(
                    ad.currentDistrict,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textHint,
                    ),
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
          Column(
            children: [
              Icon(
                Icons.swap_horiz_rounded,
                size: 36,
                color: AppColors.secondary,
              ),
              const SizedBox(height: 4),
              Text(
                'Becayiş',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Expanded(
            child: Column(
              children: [
                Icon(Icons.flag_rounded, size: 24, color: AppColors.secondary),
                const SizedBox(height: 6),
                Text(
                  ad.targetCity ?? '?',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bilgi kartı ──────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.items});
  final String title;
  final List<_InfoItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      item.label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textHint,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item.value,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Açıklama kartı ───────────────────────────────────────────

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.description, required this.theme});
  final String description;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Açıklama',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

// ── İlan sahibi kartı ────────────────────────────────────────

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.owner, required this.theme});
  final dynamic owner;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          PremiumAvatar(
            avatarUrl: owner.avatarUrl,
            radius: 22,
            isPremium: owner.isPremium,
            fallbackIcon: Icons.person,
            borderWidth: 2.5,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İlan Sahibi',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      owner.displayName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (owner.isPremium) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF1DA1F2),
                        size: 18,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
