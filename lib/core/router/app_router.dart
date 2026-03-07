import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/becayis/domain/entities/becayis_ad.dart';
import '../../features/becayis/presentation/providers/becayis_provider.dart';
import '../../features/becayis/presentation/screens/becayis_detail_screen.dart';
import '../../features/becayis/presentation/screens/becayis_entry_screen.dart';
import '../../features/becayis/presentation/screens/becayis_list_screen.dart';
import '../../features/becayis/presentation/screens/create_listing_screen.dart';
import '../../features/becayis/presentation/screens/edit_listing_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/change_contact_screen.dart';
import '../../features/profile/presentation/screens/favorites_screen.dart';
import '../../features/profile/presentation/screens/my_listings_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/chat/presentation/screens/chat_list_screen.dart';
import '../../features/chat/presentation/screens/chat_detail_screen.dart';
import '../../features/chat/presentation/providers/chat_provider.dart';
import '../theme/app_colors.dart';

/// Kamulog V2 — Uygulama yönlendirici.
///
/// Riverpod provider olarak tanımlanır — rebuild'de yeniden oluşmaz.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    routes: [
      // ── Splash ─────────────────────────────────────────
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const _SplashScreen(),
      ),

      // ── Login ──────────────────────────────────────────
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // ── OTP ────────────────────────────────────────────
      GoRoute(
        path: '/otp',
        name: 'otp',
        builder: (context, state) {
          final target = state.uri.queryParameters['target'] ?? '';
          final isEmail = state.uri.queryParameters['isEmail'] == 'true';
          final fallbackCode = state.uri.queryParameters['fallbackCode'];

          return OtpScreen(
            target: target,
            isEmail: isEmail,
            fallbackCode: fallbackCode,
          );
        },
      ),

      // ── Ana Sayfa ──────────────────────────────────────
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),

      // ── Profil ─────────────────────────────────────────
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      // ── Profil Düzenle ─────────────────────────────────
      GoRoute(
        path: '/profile/edit',
        name: 'profile-edit',
        builder: (context, state) => const EditProfileScreen(),
      ),

      // ── Favorilerim ─────────────────────────────────────
      GoRoute(
        path: '/profile/favorites',
        name: 'favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),

      // ── E-posta / Telefon Değiştir ─────────────────────────
      GoRoute(
        path: '/profile/change-contact',
        name: 'change-contact',
        builder: (context, state) {
          final isEmail = state.uri.queryParameters['type'] == 'email';
          return ChangeContactScreen(isEmail: isEmail);
        },
      ),

      // ── İlanlarım ─────────────────────────────────────
      GoRoute(
        path: '/profile/my-listings',
        name: 'my-listings',
        builder: (context, state) => const MyListingsScreen(),
      ),

      // ── Becayiş Giriş ──────────────────────────────────
      GoRoute(
        path: '/becayis',
        name: 'becayis',
        builder: (context, state) => const BecayisEntryScreen(),
      ),

      // ── Becayiş Liste ──────────────────────────────────
      GoRoute(
        path: '/becayis/list',
        name: 'becayis-list',
        builder: (context, state) {
          final role = state.uri.queryParameters['role'];
          return BecayisListScreen(initialRole: role);
        },
      ),

      // ── Becayiş Detay ──────────────────────────────────
      GoRoute(
        path: '/becayis/detail/:id',
        name: 'becayis-detail',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return BecayisDetailScreen(adId: id);
        },
      ),

      // ── Becayiş Yeni İlan ───────────────────────────────
      GoRoute(
        path: '/becayis/create',
        name: 'becayis-create',
        builder: (context, state) => const CreateListingScreen(),
      ),

      // ── Becayiş İlan Düzenle ──────────────────────────────
      GoRoute(
        path: '/becayis/edit',
        name: 'becayis-edit',
        builder: (context, state) {
          final ad = state.extra as BecayisAd;
          return EditListingScreen(ad: ad);
        },
      ),

      // ── Mesajlar ────────────────────────────────────────
      GoRoute(
        path: '/chat',
        name: 'chat',
        builder: (context, state) => const ChatListScreen(),
      ),

      // ── Sohbet Detay ────────────────────────────────────
      GoRoute(
        path: '/chat/detail',
        name: 'chat-detail',
        builder: (context, state) {
          final conversationId =
              state.uri.queryParameters['conversationId'] ?? '';
          final userName = state.uri.queryParameters['userName'] ?? 'Kullanıcı';
          final userId = state.uri.queryParameters['userId'] ?? '';
          final listingId = state.uri.queryParameters['listingId'];
          final avatarUrl = state.uri.queryParameters['avatarUrl'];
          return ChatDetailScreen(
            conversationId: conversationId,
            userName: userName,
            userId: userId,
            listingId: listingId,
            avatarUrl: avatarUrl,
          );
        },
      ),
    ],
  );
});

// ──────────────────────────────────────────────────────────────
// Splash ekranı
// ──────────────────────────────────────────────────────────────

/// Splash — auth durumunu kontrol eder ve yönlendirir.
class _SplashScreen extends ConsumerStatefulWidget {
  const _SplashScreen();

  @override
  ConsumerState<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<_SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scale = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _controller.forward();

    // Auth kontrol — sonuçta yönlendir.
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await ref.read(authProvider.notifier).checkAuthStatus();

    // Kullanıcı giriş yapmışsa becayiş ilanlarını splash sırasında yükle
    final isAuthed = ref.read(authProvider).isAuthenticated;
    if (isAuthed) {
      // Splash animasyonu sırasında paralel yükleme
      await Future.wait<void>([
        Future<void>.delayed(const Duration(milliseconds: 2000)),
        ref.read(becayisProvider.notifier).loadAds(),
        ref.read(chatProvider.notifier).connectSSE(),
      ]);
    } else {
      await Future.delayed(const Duration(milliseconds: 2000));
    }

    if (!mounted) return;

    if (isAuthed) {
      context.go('/');
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Center(
          child: FadeTransition(
            opacity: _fadeIn,
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/app_icon.png',
                    width: 160,
                    height: 160,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'KAMULOG',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ücretli çalışanlar için süper uygulama',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(
                        Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
