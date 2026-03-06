import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

/// Kamulog V2 — Giriş noktası.
///
/// [ProviderScope] tüm uygulamayı sarar ve
/// Riverpod state yönetimini etkinleştirir.
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const ProviderScope(child: KamulogApp()));
}
