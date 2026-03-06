import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../constants/api_endpoints.dart';

/// Kamulog V2 — Premium Avatar Widget.
///
/// Amber gradient çerçeve SADECE aşağıdaki durumlarda gösterilir:
///   [isPremium] == true VE [avatarUrl] mevcut (profil fotoğrafı var)
///
/// Profil fotoğrafı olmayan kullanıcılar (premium dahil) → eski stil avatar.
class PremiumAvatar extends StatelessWidget {
  const PremiumAvatar({
    super.key,
    this.avatarUrl,
    this.radius = 24,
    this.isPremium = false,
    this.fallbackIcon,
    this.fallbackInitial,
    this.borderWidth = 3.0,
  });

  final String? avatarUrl;
  final double radius;
  final bool isPremium;
  final IconData? fallbackIcon;
  final String? fallbackInitial;
  final double borderWidth;

  /// Amber Gradient — Premium çerçeve renkleri.
  static const _premiumGradient = LinearGradient(
    colors: [
      Color(0xFFFF8F00), // Amber 800
      Color(0xFFFFA000), // Amber 700
      Color(0xFFFFCA28), // Amber 400
      Color(0xFFFFA000), // Amber 700
      Color(0xFFFF8F00), // Amber 800
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  String? get _resolvedUrl {
    if (avatarUrl == null || avatarUrl!.isEmpty) return null;
    if (avatarUrl!.startsWith('http')) return avatarUrl;
    return '${ApiEndpoints.baseUrl}${avatarUrl!}';
  }

  /// Çerçeve gösterilecek mi?
  /// SADECE premium + profil fotoğrafı varsa çerçeve göster.
  bool get _showBorder => isPremium && _resolvedUrl != null;

  @override
  Widget build(BuildContext context) {
    // Profil fotoğrafı YOKSA → eski stil avatar (çerçevesiz)
    if (_resolvedUrl == null) {
      return _buildPlainAvatar();
    }

    // Profil fotoğrafı VAR + premium → gradient çerçeve
    if (_showBorder) {
      final totalRadius = radius + borderWidth;
      return Container(
        width: totalRadius * 2,
        height: totalRadius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: _premiumGradient,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF8F00).withValues(alpha: 0.35),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(borderWidth),
          child: CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.surface,
            backgroundImage: NetworkImage(_resolvedUrl!),
          ),
        ),
      );
    }

    // Profil fotoğrafı VAR ama premium DEĞİL → normal çerçevesiz fotoğraf
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.surface,
      backgroundImage: NetworkImage(_resolvedUrl!),
    );
  }

  /// Profil fotoğrafı olmayan kullanıcılar için eski stil avatar.
  Widget _buildPlainAvatar() {
    if (fallbackInitial != null && fallbackInitial!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.secondary,
        child: Text(
          fallbackInitial![0].toUpperCase(),
          style: TextStyle(
            fontSize: radius * 0.75,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.secondary,
      child: Icon(
        fallbackIcon ?? Icons.person_rounded,
        size: radius,
        color: Colors.white,
      ),
    );
  }
}
