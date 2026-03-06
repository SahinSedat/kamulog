import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';

/// Kamulog V2 — Giriş ekranı.
///
/// Telefon veya E-posta seçimli, premium tasarımlı login formu.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool get _isPhoneTab => _tabController.index == 0;

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    ref.read(authProvider.notifier).clearError();

    if (_isPhoneTab) {
      var phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
      if (phone.startsWith('0')) phone = '90${phone.substring(1)}';
      if (!phone.startsWith('90') && phone.length == 10) phone = '90$phone';
      ref.read(authProvider.notifier).loginWithPhone(phone);
    } else {
      ref
          .read(authProvider.notifier)
          .loginWithEmail(_emailController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);

    // OTP gönderildi → OTP ekranına geç
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.otpSent && !(prev?.otpSent ?? false)) {
        String target;
        if (_isPhoneTab) {
          // Aynı normalizasyonu uygula (sunucuya gönderilen ile aynı)
          var phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
          if (phone.startsWith('0')) phone = '90${phone.substring(1)}';
          if (!phone.startsWith('90') && phone.length == 10) {
            phone = '90$phone';
          }
          target = phone;
        } else {
          target = _emailController.text.trim();
        }

        context.pushNamed(
          'otp',
          queryParameters: {
            'target': target,
            'isEmail': (!_isPhoneTab).toString(),
            if (next.fallbackCode != null) 'fallbackCode': next.fallbackCode!,
          },
        );
      }
    });

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 48),

                // ── Logo & Başlık ─────────────────────────────
                _buildHeader(theme),

                const SizedBox(height: 40),

                // ── Tab Seçici ────────────────────────────────
                _buildTabBar(theme),

                const SizedBox(height: 24),

                // ── Giriş Formu ──────────────────────────────
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _isPhoneTab
                      ? _buildPhoneField(theme)
                      : _buildEmailField(theme),
                ),

                const SizedBox(height: 8),

                // ── Hata Mesajı ──────────────────────────────
                if (authState.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.error,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              authState.error!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── Gönder Butonu ────────────────────────────
                _buildSubmitButton(authState, theme),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Widget Parçaları ──────────────────────────────────────

  Widget _buildHeader(ThemeData theme) {
    return Column(
      children: [
        // Gradient ikon
        Image.asset(
          'assets/app_icon.png',
          width: 120,
          height: 120,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 20),
        Text(
          'Kamulog\'a Hoş Geldiniz',
          style: theme.textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Ücretli çalışanlar için süper uygulama',
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTabBar(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(4),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: theme.textTheme.titleSmall,
        tabs: const [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.phone_android_rounded, size: 18),
                SizedBox(width: 6),
                Text('Telefon'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.email_outlined, size: 18),
                SizedBox(width: 6),
                Text('E-posta'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField(ThemeData theme) {
    return TextFormField(
      key: const ValueKey('phone'),
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      decoration: InputDecoration(
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16, right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🇹🇷', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 6),
              Text(
                '+90',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                width: 1,
                height: 24,
                margin: const EdgeInsets.only(left: 10),
                color: AppColors.border,
              ),
            ],
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0),
        hintText: '5XX XXX XX XX',
      ),
      validator: (value) {
        if (value == null || value.replaceAll(RegExp(r'\D'), '').length < 10) {
          return 'Geçerli bir telefon numarası girin.';
        }
        return null;
      },
    );
  }

  Widget _buildEmailField(ThemeData theme) {
    return TextFormField(
      key: const ValueKey('email'),
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.email_outlined),
        hintText: 'ornek@email.com',
      ),
      validator: (value) {
        if (value == null || !value.contains('@') || !value.contains('.')) {
          return 'Geçerli bir e-posta adresi girin.';
        }
        return null;
      },
    );
  }

  Widget _buildSubmitButton(AuthState authState, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: authState.isLoading ? null : AppColors.buttonGradient,
        borderRadius: BorderRadius.circular(12),
        color: authState.isLoading ? AppColors.textHint : null,
      ),
      child: ElevatedButton(
        onPressed: authState.isLoading ? null : _submit,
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
            : const Text('Doğrulama Kodu Gönder'),
      ),
    );
  }
}
