import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

/// Kamulog V2 — Sohbet detay ekranı.
///
/// WhatsApp tarzı mesaj balonları, durum tikleri ve şikayet menüsü.
class ChatDetailScreen extends ConsumerStatefulWidget {
  const ChatDetailScreen({
    super.key,
    required this.conversationId,
    required this.userName,
    required this.userId,
    this.listingId,
    this.avatarUrl,
  });

  final String conversationId;
  final String userName;
  final String userId;
  final String? listingId;
  final String? avatarUrl;

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatProvider.notifier).setListingId(widget.listingId);
      ref.read(chatProvider.notifier).loadMessages(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();

    // Fire-and-forget — optimistic UI anında gösterir, API arka planda çalışır
    ref.read(chatProvider.notifier).sendMessage(text);

    // reverse: true için en alta kaydır = 0.0
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final currentUserId = ref.watch(authProvider).currentUser?.id ?? '';
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: _buildAppBar(theme),
        body: Column(
          children: [
            // ── Mesaj Listesi ────────────────────────────
            Expanded(
              child: chatState.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : chatState.activeMessages.isEmpty
                  ? _buildEmptyChat(theme)
                  : _buildMessages(chatState, currentUserId, theme),
            ),

            // ── Mesaj Yazma Kutusu ──────────────────────
            _buildInputBar(chatState, theme),
          ],
        ),
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(ThemeData theme) {
    final initials = widget.userName
        .split(' ')
        .take(2)
        .map((s) => s.isNotEmpty ? s[0].toUpperCase() : '')
        .join();

    // Profil resmi URL
    String? fullAvatarUrl;
    if (widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty) {
      fullAvatarUrl = widget.avatarUrl!.startsWith('http')
          ? widget.avatarUrl!
          : '${ApiEndpoints.baseUrl}${widget.avatarUrl!}';
    }

    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        onPressed: () {
          // Geri dönerken sohbet listesini güncelle
          ref.read(chatProvider.notifier).loadConversations();
          context.pop();
        },
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: fullAvatarUrl != null
                ? ClipOval(
                    child: Image.network(
                      fullAvatarUrl,
                      fit: BoxFit.cover,
                      width: 36,
                      height: 36,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.userName,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) {
            if (value == 'report') _showReportDialog();
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'report',
              child: Row(
                children: [
                  Icon(Icons.flag_outlined, size: 20, color: AppColors.error),
                  SizedBox(width: 8),
                  Text('Şikayet Et'),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Boş Sohbet ───────────────────────────────────────────
  Widget _buildEmptyChat(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 48,
            color: AppColors.textHint.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'Henüz mesaj yok.\nİlk mesajı gönderin!',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textHint,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Mesaj Listesi ──────────────────────────────────────────
  Widget _buildMessages(
    ChatState chatState,
    String currentUserId,
    ThemeData theme,
  ) {
    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      itemCount: chatState.activeMessages.length,
      itemBuilder: (context, index) {
        // reverse: true için ters sırayla erişim
        final msgIndex = chatState.activeMessages.length - 1 - index;
        final msg = chatState.activeMessages[msgIndex];
        final isMine = msg.senderId == currentUserId;

        // Tarih ayracı
        final showDate =
            index == 0 ||
            !_isSameDay(
              chatState.activeMessages[index - 1].createdAt,
              msg.createdAt,
            );

        return Column(
          children: [
            if (showDate) _buildDateChip(msg.createdAt, theme),
            _MessageBubble(message: msg, isMine: isMine),
          ],
        );
      },
    );
  }

  Widget _buildDateChip(DateTime date, ThemeData theme) {
    final now = DateTime.now();
    String label;

    if (_isSameDay(date, now)) {
      label = 'Bugün';
    } else if (_isSameDay(date, now.subtract(const Duration(days: 1)))) {
      label = 'Dün';
    } else {
      label =
          '${date.day}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ── Mesaj Yazma Kutusu ────────────────────────────────────
  Widget _buildInputBar(ChatState chatState, ThemeData theme) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        8,
        8,
        8 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _messageController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 4,
                minLines: 1,
                decoration: const InputDecoration(
                  hintText: 'Mesajınızı yazın...',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  isDense: true,
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Gönder Butonu
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _send,
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              iconSize: 22,
            ),
          ),
        ],
      ),
    );
  }

  // ── Şikayet Dialogu ──────────────────────────────────────
  void _showReportDialog() {
    String? selectedReason;
    final reasons = [
      'Uygunsuz içerik',
      'Spam / Reklam',
      'Hakaret / Küfür',
      'Dolandırıcılık şüphesi',
      'Diğer',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          icon: const Icon(
            Icons.flag_rounded,
            color: AppColors.error,
            size: 40,
          ),
          title: const Text('Kullanıcıyı Şikayet Et'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lütfen bir şikayet nedeni seçin:',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              RadioGroup<String>(
                groupValue: selectedReason ?? '',
                onChanged: (val) => setDialogState(() => selectedReason = val),
                child: Column(
                  children: reasons
                      .map(
                        (reason) => RadioListTile<String>(
                          value: reason,
                          title: Text(
                            reason,
                            style: const TextStyle(fontSize: 14),
                          ),
                          dense: true,
                          activeColor: AppColors.primary,
                        ),
                      )
                      .toList(),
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
              onPressed: selectedReason == null
                  ? null
                  : () async {
                      Navigator.pop(ctx);
                      final success = await ref
                          .read(chatProvider.notifier)
                          .report(widget.userId, selectedReason!);

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              success
                                  ? 'Şikayetiniz iletildi. Teşekkürler.'
                                  : 'Şikayet gönderilemedi.',
                            ),
                            backgroundColor: success
                                ? AppColors.success
                                : AppColors.error,
                          ),
                        );
                      }
                    },
              child: const Text('Şikayet Et'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Mesaj Balonu ──────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: EdgeInsets.only(
          top: 3,
          bottom: 3,
          left: isMine ? 48 : 0,
          right: isMine ? 0 : 48,
        ),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
        decoration: BoxDecoration(
          color: isMine ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // ── Mesaj İçeriği ────────────────────────
            Text(
              message.content,
              style: TextStyle(
                color: isMine ? Colors.white : AppColors.textPrimary,
                fontSize: 15,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 3),

            // ── Saat + Tikler ────────────────────────
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: isMine
                        ? Colors.white.withValues(alpha: 0.65)
                        : AppColors.textHint,
                    fontSize: 11,
                  ),
                ),
                if (isMine) ...[const SizedBox(width: 4), _buildStatusTicks()],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// WhatsApp tarzı durum tikleri.
  Widget _buildStatusTicks() {
    switch (message.status) {
      case MessageStatus.sent:
        // Tek gri tik
        return Icon(
          Icons.check_rounded,
          size: 15,
          color: Colors.white.withValues(alpha: 0.55),
        );
      case MessageStatus.delivered:
        // Çift gri tik
        return Icon(
          Icons.done_all_rounded,
          size: 15,
          color: Colors.white.withValues(alpha: 0.55),
        );
      case MessageStatus.read:
        // Çift mavi tik
        return const Icon(
          Icons.done_all_rounded,
          size: 15,
          color: Color(0xFF34D8EB), // Turkuaz mavi tik
        );
    }
  }
}
