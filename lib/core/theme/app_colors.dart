import 'package:flutter/material.dart';

/// Kamulog V2 — "Yapay Zeka & Modern Kamu" renk paleti.
///
/// Mavi derinlik, turkuaz enerji ve amber sıcaklığı bir arada.
abstract final class AppColors {
  // ─── Ana Renkler ────────────────────────────────────────────
  /// Derin Gece Mavisi — başlıklar, app bar, primary butonlar.
  static const Color primary = Color(0xFF1E3A8A);

  /// Elektrik Turkuaz — gradient bitişleri, vurgular, linkler.
  static const Color secondary = Color(0xFF06B6D4);

  /// Sıcak Amber — VIP rozetleri, FAB butonları, CTA öğeleri.
  static const Color accent = Color(0xFFF59E0B);

  // ─── Yüzey Renkleri ────────────────────────────────────────
  /// Açık tinted arka plan.
  static const Color background = Color(0xFFF8FAFC);

  /// Saf beyaz — kart ve yüzey rengi.
  static const Color surface = Color(0xFFFFFFFF);

  // ─── Metin Renkleri ─────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textHint = Color(0xFF94A3B8);

  // ─── Durum Renkleri ─────────────────────────────────────────
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

  // ─── Border / Divider ───────────────────────────────────────
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);

  // ─── Gradient (Primary → Secondary) ────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [primary, Color(0xFF2563EB), secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
