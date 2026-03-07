import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

/// Kamulog V2 — Ana uygulama widget'ı.
///
/// [MaterialApp.router] ile GoRouter ve AppTheme bağlanır.
/// GoRouter bir Riverpod Provider olarak tanımlıdır.
class KamulogApp extends ConsumerWidget {
  const KamulogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Status bar stilini ayarla.
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
    );

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Kamulog',
      debugShowCheckedModeBanner: false,

      // Tema
      theme: AppTheme.lightTheme,

      // Global: Herhangi bir yere dokununca klavyeyi kapat
      builder: (context, child) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child,
        );
      },

      // Yönlendirme
      routerConfig: router,
    );
  }
}
