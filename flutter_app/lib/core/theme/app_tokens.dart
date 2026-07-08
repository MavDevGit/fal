import 'package:flutter/material.dart';

/// Sistema de Diseño FAL Studio (Lovable AI Style / Modern UI)
/// Tokens centralizados para colores, espaciados, radios y sombras.
class AppColors {
  // Paleta de Marca AI Studio - Verde Limpio Moderno (#14C38E)
  static const Color primary = Color(0xFF14C38E);
  static const Color primaryDark = Color(0xFF0F9C71);
  static const Color primaryLight = Color(0xFFEEF8F4); // Secundario suave
  static const Color accentViolet = Color(0xFF8B5CF6);
  static const Color accentCyan = Color(0xFF06B6D4);

  // Colores de Fondo - Modo Oscuro Obsidian
  static const Color darkBg = Color(0xFF0A0E17);
  static const Color darkSidebar = Color(0xFF0D1321);
  static const Color darkPaper = Color(0xFF131C2E);
  static const Color darkCard = Color(0xFF131C2E);
  static const Color darkDivider = Color(0xFF1E293B);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkInputFill = Color(0xFF0F172A);

  // Colores de Fondo - Modo Claro Moderno (#F6F7F9)
  static const Color lightBg = Color(0xFFF6F7F9);
  static const Color lightSidebar = Color(0xFFFFFFFF);
  static const Color lightPaper = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightDivider = Color(0xFFE5E7EB); // Bordes limpios #E5E7EB
  static const Color lightTextPrimary = Color(0xFF222222); // #222222
  static const Color lightTextSecondary = Color(0xFF707070); // #707070
  static const Color lightInputFill = Color(0xFFF1F5F9);

  // Estados & Semántica
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

  // Degradados
  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [primary, primaryDark],
  );
}

class AppSpacing {
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

class AppRadii {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pill = 999.0;

  static final BorderRadius radiusSm = BorderRadius.circular(sm);
  static final BorderRadius radiusMd = BorderRadius.circular(md);
  static final BorderRadius radiusLg = BorderRadius.circular(lg);
  static final BorderRadius radiusXl = BorderRadius.circular(xl);
  static final BorderRadius radiusXxl = BorderRadius.circular(xxl);
  static final BorderRadius radiusPill = BorderRadius.circular(pill);
}

class AppShadows {
  static final BoxShadow glowPrimary = BoxShadow(
    color: AppColors.primary.withValues(alpha: 0.35),
    blurRadius: 16,
    offset: const Offset(0, 4),
  );

  static final BoxShadow glassCardDark = BoxShadow(
    color: Colors.black.withValues(alpha: 0.40),
    blurRadius: 28,
    offset: const Offset(0, 10),
  );

  // Sombra muy suave como se solicita: 0 4px 20px rgba(0,0,0,0.05)
  static const BoxShadow modernCardLight = BoxShadow(
    color: Color(0x0D000000), // rgba(0,0,0,0.05)
    blurRadius: 20,
    offset: Offset(0, 4),
  );

  static final BoxShadow glassCardLight = BoxShadow(
    color: Colors.black.withValues(alpha: 0.05),
    blurRadius: 20,
    offset: const Offset(0, 4),
  );
}
