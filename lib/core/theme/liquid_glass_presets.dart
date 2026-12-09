import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

/// Presets ópticos calibrados para `liquid_glass_easy: ^5.2.0`.
/// Centraliza refracción, dispersión cromática, reflejo especular, brillo
/// perimetral y sombra de contacto para una estética consistente tipo iOS 26.
class LiquidGlassPresets {
  LiquidGlassPresets._();

  /// Estilo óptico para el Dock inferior flotante y sus cápsulas divididas.
  static LiquidGlassStyle dockStyle({
    required bool isDark,
    double cornerRadius = 29,
    double refractionWidth = 24,
    bool liteGlass = false,
  }) {
    return LiquidGlassStyle(
      shape: LiquidGlassShape.continuousRoundedRectangle(
        cornerRadius: cornerRadius,
      ),
      refractionIndex: liteGlass ? 1.0 : 1.18,
      refractionWidth: liteGlass ? 0.0 : refractionWidth,
      magnification: liteGlass ? 1.0 : 1.04,
      dispersion: liteGlass ? 0.0 : 2.2,
      saturation: liteGlass ? 1.0 : (isDark ? 1.22 : 1.15),
      blur: liteGlass ? 0.0 : (isDark ? 5.0 : 4.2),
      color: isDark
          ? const Color(0x36101218)
          : const Color(0x38FFFFFF),
      specular: LiquidGlassLight.specular(
        thickness: 4.5,
        sharpness: 0.55,
        angle: 39,
        spread: 0.90,
        intensity: isDark ? 1.25 : 1.05,
        color: isDark
            ? Colors.white.withValues(alpha: 0.72)
            : Colors.white.withValues(alpha: 0.88),
      ),
      glow: LiquidGlassLight.glow(
        thickness: 9.0,
        angle: 129,
        spread: 0.55,
        intensity: isDark ? 0.60 : 0.42,
        color: isDark
            ? Colors.white.withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.45),
      ),
      shadow: LiquidGlassShadow(
        blur: 10.0,
        opacity: isDark ? 0.42 : 0.16,
        offset: const Offset(0, 6),
        insideGlass: false,
      ),
      liteGlass: liteGlass,
    );
  }

  /// Estilo óptico para tarjetas `GlassSurface` con cristal líquido real,
  /// brillo especular perimetral configurable y soporte de `liteGlass` para
  /// modo alto rendimiento.
  static LiquidGlassStyle cardStyle({
    required bool isDark,
    required double cornerRadius,
    required Color tintColor,
    required double blurSigma,
    required bool showBorders,
    required bool isCircle,
    required bool liteGlass,
  }) {
    final effectiveBlur = blurSigma.clamp(0.0, 8.0);
    return LiquidGlassStyle(
      shape: LiquidGlassShape.continuousRoundedRectangle(
        cornerRadius: isCircle ? 999 : cornerRadius,
      ),
      refractionIndex: liteGlass ? 1.0 : 1.06,
      refractionWidth: liteGlass ? 0.0 : 16.0,
      magnification: liteGlass ? 1.0 : 1.015,
      // 0.0 en tarjetas ahorra 3x lecturas de textura (R/G/B) en los bordes al hacer scroll;
      // la dispersión cromática se reserva para el Dock y los Toasts.
      dispersion: 0.0,
      saturation: isDark ? 1.15 : 1.10,
      blur: effectiveBlur,
      color: tintColor,
      specular: showBorders
          ? LiquidGlassLight.specular(
              thickness: 3.4,
              sharpness: 0.50,
              angle: 39,
              spread: 0.86,
              intensity: isDark ? 0.90 : 0.82,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.48)
                  : Colors.white.withValues(alpha: 0.80),
            )
          : const LiquidGlassLight.specular(thickness: 0),
      glow: showBorders
          ? LiquidGlassLight.glow(
              thickness: 7.0,
              angle: 129,
              spread: 0.48,
              intensity: isDark ? 0.42 : 0.28,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.35),
            )
          : const LiquidGlassLight.glow(thickness: 0),
      shadow: LiquidGlassShadow(
        blur: 8.0,
        opacity: isDark ? 0.35 : 0.10,
        offset: const Offset(0, 5),
        insideGlass: false,
      ),
      liteGlass: liteGlass,
    );
  }

  /// Estilo óptico para notificaciones flotantes `AppGlassToast`.
  static LiquidGlassStyle toastStyle({
    required bool isDark,
    Color? accentTint,
  }) {
    final baseColor = isDark
        ? const Color(0x5212141C)
        : const Color(0x66FFFFFF);
    final mixedColor = accentTint != null
        ? Color.alphaBlend(accentTint.withValues(alpha: isDark ? 0.14 : 0.08), baseColor)
        : baseColor;

    return LiquidGlassStyle(
      shape: const LiquidGlassShape.continuousRoundedRectangle(
        cornerRadius: 22,
      ),
      refractionIndex: 1.16,
      refractionWidth: 20,
      magnification: 1.03,
      dispersion: 1.8,
      saturation: 1.18,
      blur: 5.0,
      color: mixedColor,
      specular: LiquidGlassLight.specular(
        thickness: 4.0,
        sharpness: 0.55,
        angle: 39,
        spread: 0.90,
        intensity: isDark ? 1.15 : 1.0,
        color: isDark
            ? Colors.white.withValues(alpha: 0.65)
            : Colors.white.withValues(alpha: 0.88),
      ),
      glow: LiquidGlassLight.glow(
        thickness: 8.0,
        angle: 129,
        spread: 0.50,
        intensity: isDark ? 0.55 : 0.38,
      ),
      shadow: LiquidGlassShadow(
        blur: 10.0,
        opacity: isDark ? 0.40 : 0.16,
        offset: const Offset(0, 6),
        insideGlass: false,
      ),
    );
  }
}
