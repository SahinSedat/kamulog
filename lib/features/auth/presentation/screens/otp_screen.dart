import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';

/// Kamulog V2 — OTP doğrulama ekranı.
///
/// 6 haneli kod girişi, geri sayım ve fallback kodu gösterimi.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({
    super.key,
    required this.target,
    required this.isEmail,
    this.fallbackCode,
  });

  /// Telefon numarası veya email adresi.
  final String target;

  /// `true` ise email OTP, `false` ise WhatsApp OTP.
  final bool isEmail;

  /// WhatsApp bot çalışmıyorsa sunucudan dönen fallback kodu.
  final String? fallbackCode;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen>
    with WidgetsBindingObserver {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _secondsLeft = 120;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
    // İlk kutuya odaklan.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // WhatsApp/email'den geri dönünce klavyeyi aç
    if (state == AppLifecycleState.resumed) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        // İlk boş kutuya odaklan
        for (int i = 0; i < 6; i++) {
          if (_controllers[i].text.isEmpty) {
            _focusNodes[i].requestFocus();
            return;
          }
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _secondsLeft = 120;
    _canResend = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 0) {
        timer.cancel();
        if (mounted) setState(() => _canResend = true);
      } else {
        if (mounted) setState(() => _secondsLeft--);
      }
    });
  }

  String get _otpValue => _controllers.map((c) => c.text).join();

  void _verifyOtp() {
    final code = _otpValue;
    if (code.length != 6) return;

    ref
        .read(authProvider.notifier)
        .verifyOtp(widget.target, code, isEmail: widget.isEmail);
  }

  void _resendOtp() {
    if (!_canResend) return;

    if (widget.isEmail) {
      ref.read(authProvider.notifier).loginWithEmail(widget.target);
    } else {
      ref.read(authProvider.notifier).loginWithPhone(widget.target);
    }

    _startTimer();
    // Alanları temizle
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes[0].requestFocus();
  }

  String get _maskedTarget {
    if (widget.isEmail) {
      final parts = widget.target.split('@');
      if (parts.length == 2 && parts[0].length > 2) {
        return '${parts[0].substring(0, 2)}***@${parts[1]}';
      }
      return widget.target;
    }
    // Telefon: 905XXXXXXXX → 905XX****XX
    if (widget.target.length >= 10) {
      return '${widget.target.substring(0, 5)}****${widget.target.substring(widget.target.length - 2)}';
    }
    return widget.target;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);

    // Doğrulama başarılıysa ana sayfaya git
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.isAuthenticated && !(prev?.isAuthenticated ?? false)) {
        context.go('/');
      }
    });

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),

              // ── Başlık ──────────────────────────────────
              Text(
                'Doğrulama Kodu',
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.isEmail ? 'E-posta' : 'WhatsApp'} ile gönderilen\n6 haneli kodu girin',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                _maskedTarget,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // ── 6 haneli OTP kutuları ───────────────────
              _buildOtpFields(theme),

              const SizedBox(height: 12),

              // ── Hata mesajı ─────────────────────────────
              if (authState.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    authState.error!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),

              // ── Doğrula butonu ──────────────────────────
              Container(
                decoration: BoxDecoration(
                  gradient: authState.isLoading || _otpValue.length < 6
                      ? null
                      : AppColors.buttonGradient,
                  borderRadius: BorderRadius.circular(12),
                  color: authState.isLoading || _otpValue.length < 6
                      ? AppColors.border
                      : null,
                ),
                child: ElevatedButton(
                  onPressed: authState.isLoading || _otpValue.length < 6
                      ? null
                      : _verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: authState.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text('Doğrula ve Giriş Yap'),
                ),
              ),

              const SizedBox(height: 20),

              // ── Tekrar gönder ───────────────────────────
              _canResend
                  ? TextButton(
                      onPressed: _resendOtp,
                      child: const Text('Kodu Tekrar Gönder'),
                    )
                  : Text(
                      '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')} sonra tekrar gönderebilirsiniz',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textHint,
                      ),
                    ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpFields(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) {
        return Expanded(
          child: Container(
            height: 52,
            margin: EdgeInsets.only(
              left: i == 0 ? 0 : 4,
              right: i == 5 ? 0 : 4,
            ),
            child: TextFormField(
              controller: _controllers[i],
              focusNode: _focusNodes[i],
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 1,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                counterText: '',
                contentPadding: EdgeInsets.zero,
                filled: true,
                fillColor: _controllers[i].text.isNotEmpty
                    ? AppColors.primary.withValues(alpha: 0.05)
                    : AppColors.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _controllers[i].text.isNotEmpty
                        ? AppColors.primary
                        : AppColors.border,
                    width: _controllers[i].text.isNotEmpty ? 2 : 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.secondary,
                    width: 2,
                  ),
                ),
              ),
              onChanged: (value) {
                setState(() {}); // Kutu stilini güncelle
                if (value.isNotEmpty && i < 5) {
                  _focusNodes[i + 1].requestFocus();
                }
                if (value.isEmpty && i > 0) {
                  _focusNodes[i - 1].requestFocus();
                }
                // Tüm kutular dolunca otomatik doğrula
                if (_otpValue.length == 6) {
                  _verifyOtp();
                }
              },
            ),
          ),
        );
      }),
    );
  }
}
