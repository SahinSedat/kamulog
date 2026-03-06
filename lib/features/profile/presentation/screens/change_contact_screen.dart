import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/profile_provider.dart';

/// Kamulog V2 — E-posta veya Telefon Değiştirme Ekranı.
///
/// Adım 1: Yeni değer girişi → sunucu OTP gönderir
/// Adım 2: OTP doğrulama kodu girişi
/// Başarılı olursa profil güncellenir ve geri dönülür.
class ChangeContactScreen extends ConsumerStatefulWidget {
  const ChangeContactScreen({super.key, required this.isEmail});

  final bool isEmail;

  @override
  ConsumerState<ChangeContactScreen> createState() =>
      _ChangeContactScreenState();
}

enum _Step { input, otp, success }

class _ChangeContactScreenState extends ConsumerState<ChangeContactScreen> {
  final _inputController = TextEditingController();
  final _otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  _Step _currentStep = _Step.input;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _fallbackCode; // Sunucu OTP gönderemezse kodu döner
  String _submittedValue = ''; // Doğrulama için saklanan değer

  String get _title => widget.isEmail ? 'E-posta Değiştir' : 'Telefon Değiştir';

  IconData get _icon =>
      widget.isEmail ? Icons.email_outlined : Icons.phone_outlined;

  @override
  void dispose() {
    _inputController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String? _validateInput(String? value) {
    if (value == null || value.trim().isEmpty) {
      return widget.isEmail
          ? 'E-posta adresini girin.'
          : 'Telefon numarasını girin.';
    }
    if (widget.isEmail) {
      final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
      if (!emailRegex.hasMatch(value.trim())) {
        return 'Geçerli bir e-posta adresi girin.';
      }
    } else {
      final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length != 10 || !digits.startsWith('5')) {
        return '5 ile başlayan 10 haneli numara girin.';
      }
    }
    return null;
  }

  /// Adım 1: Yeni değer gönder → OTP al
  Future<void> _submitNewValue() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      if (widget.isEmail) {
        _submittedValue = _inputController.text.trim();
        final data = await ref
            .read(profileProvider.notifier)
            .requestChangeEmail(_submittedValue);

        if (mounted && data != null) {
          // Sunucu kod döndüyse (email gönderilemezse fallback)
          if (data['code'] != null) {
            _fallbackCode = data['code'].toString();
          }
          setState(() => _currentStep = _Step.otp);
        } else if (mounted) {
          final profileState = ref.read(profileProvider);
          setState(() => _errorMessage = profileState.error);
        }
      } else {
        final raw = _inputController.text.trim().replaceAll(
          RegExp(r'[^0-9]'),
          '',
        );
        _submittedValue = '90$raw';
        final data = await ref
            .read(profileProvider.notifier)
            .requestUpdatePhone(_submittedValue);

        if (mounted && data != null) {
          if (data['code'] != null) {
            _fallbackCode = data['code'].toString();
          }
          setState(() => _currentStep = _Step.otp);
        } else if (mounted) {
          final profileState = ref.read(profileProvider);
          setState(() => _errorMessage = profileState.error);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Adım 2: OTP doğrula
  Future<void> _verifyOtp() async {
    final code = _otpController.text.trim();
    if (code.length < 6) {
      setState(() => _errorMessage = '6 haneli doğrulama kodunu girin.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      bool success;
      if (widget.isEmail) {
        success = await ref
            .read(profileProvider.notifier)
            .verifyChangeEmail(_submittedValue, code);
      } else {
        success = await ref
            .read(profileProvider.notifier)
            .verifyUpdatePhone(_submittedValue, code);
      }

      if (mounted) {
        if (success) {
          setState(() => _currentStep = _Step.success);
        } else {
          final profileState = ref.read(profileProvider);
          setState(() => _errorMessage = profileState.error);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider).currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: switch (_currentStep) {
            _Step.input => _buildInputCard(theme, user),
            _Step.otp => _buildOtpCard(theme),
            _Step.success => _buildSuccessCard(theme),
          },
        ),
      ),
    );
  }

  // ── Adım 1: Yeni Değer Girişi ──────────────────────────────

  Widget _buildInputCard(ThemeData theme, dynamic user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Mevcut bilgi
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(_icon, color: AppColors.info, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isEmail ? 'Mevcut E-posta' : 'Mevcut Telefon',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.isEmail
                          ? (user?.email ?? 'Henüz eklenmemiş')
                          : (user?.effectivePhone ?? 'Henüz eklenmemiş'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        Text(
          widget.isEmail ? 'Yeni E-posta Adresi' : 'Yeni Telefon Numarası',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.isEmail
              ? 'Yeni e-posta adresinize bir doğrulama kodu gönderilecektir.'
              : 'Yeni telefon numaranıza WhatsApp ile doğrulama kodu gönderilecektir.',
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textHint),
        ),

        const SizedBox(height: 16),

        Form(
          key: _formKey,
          child: TextFormField(
            controller: _inputController,
            keyboardType: widget.isEmail
                ? TextInputType.emailAddress
                : TextInputType.phone,
            maxLength: widget.isEmail ? null : 10,
            inputFormatters: widget.isEmail
                ? null
                : [FilteringTextInputFormatter.digitsOnly],
            validator: _validateInput,
            decoration: InputDecoration(
              hintText: widget.isEmail ? 'ornek@mail.com' : '5XX XXX XX XX',
              counterText: '',
              prefixIcon: widget.isEmail
                  ? Icon(_icon, size: 20)
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      width: 60,
                      child: Text(
                        '+90',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
            ),
          ),
        ),

        _buildErrorBox(),

        const SizedBox(height: 24),

        _buildGradientButton(
          label: 'Doğrulama Kodu Gönder',
          onPressed: _isSubmitting ? null : _submitNewValue,
          isLoading: _isSubmitting,
        ),
      ],
    );
  }

  // ── Adım 2: OTP Doğrulama ─────────────────────────────────

  Widget _buildOtpCard(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Bilgi kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: AppColors.success,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.isEmail
                      ? 'Doğrulama kodu e-posta adresinize gönderildi.'
                      : 'Doğrulama kodu WhatsApp ile gönderildi.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Fallback kod gösterimi
        if (_fallbackCode != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                  size: 24,
                ),
                const SizedBox(height: 8),
                Text(
                  'Mesaj gönderilemedi. Doğrulama kodunuz:',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _fallbackCode!,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 8,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 24),

        Text(
          'Doğrulama Kodu',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),

        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 8,
          ),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: '● ● ● ● ● ●',
            counterText: '',
          ),
        ),

        _buildErrorBox(),

        const SizedBox(height: 24),

        _buildGradientButton(
          label: 'Doğrula',
          onPressed: _isSubmitting ? null : _verifyOtp,
          isLoading: _isSubmitting,
        ),

        const SizedBox(height: 12),

        TextButton(
          onPressed: () => setState(() {
            _currentStep = _Step.input;
            _otpController.clear();
            _errorMessage = null;
            _fallbackCode = null;
          }),
          child: const Text('Geri — Numarayı Değiştir'),
        ),
      ],
    );
  }

  // ── Adım 3: Başarılı ──────────────────────────────────────

  Widget _buildSuccessCard(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 40),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 36,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Güncelleme Başarılı!',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.isEmail
                    ? 'E-posta adresiniz başarıyla güncellendi.'
                    : 'Telefon numaranız başarıyla güncellendi.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildGradientButton(label: 'Geri Dön', onPressed: () => context.pop()),
      ],
    );
  }

  // ── Yardımcı Widget'lar ───────────────────────────────────

  Widget _buildErrorBox() {
    if (_errorMessage == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: AppColors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _errorMessage!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.error),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradientButton({
    required String label,
    VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.buttonGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          minimumSize: const Size.fromHeight(52),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
