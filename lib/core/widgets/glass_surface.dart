import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../../providers/glass_settings_provider.dart';
import '../constants/app_colors.dart';
import '../theme/liquid_glass_presets.dart';

/// Superficie con efecto de cristal líquido (`liquid_glass_easy: ^5.2.0`)
/// con refracción real, luz especular perimetral y modo ligero Material 3.
class GlassSurface extends ConsumerWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color? tintColor;
  final bool enableRefraction;
  final BoxShape shape;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.tintColor,
    this.enableRefraction = true,
    this.shape = BoxShape.rectangle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Seleccionar solo los campos visuales relevantes evita reconstruir decenas
    // de tarjetas al cambiar fuente, blur (si enableRefraction es false) o en Material 3.
    final glassProps = ref.watch(
      glassSettingsProvider.select(
        (s) => s.isMaterial3
            ? (
                isMaterial3: true,
                transparency: 0.0,
                effectiveOpacity: 1.0,
                showBorders: false,
                blurSigma: 0.0,
                enableBlur: false,
                isLowEndDevice: false,
              )
            : (
                isMaterial3: false,
                transparency: s.transparency,
                effectiveOpacity: s.effectiveOpacity,
                showBorders: s.showBorders,
                blurSigma: enableRefraction ? s.blurSigma : 0.0,
                enableBlur: enableRefraction ? s.enableBlur : false,
                isLowEndDevice: enableRefraction ? s.isLowEndDevice : false,
              ),
      ),
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(20);

    // Modo Material 3 Expressive: tarjetas tonales planas sin borde, radio amplio y 0 blur
    if (glassProps.isMaterial3) {
      final scheme = Theme.of(context).colorScheme;
      final baseCardColor = scheme.surfaceContainerLow;
      final Color flatColor = tintColor != null
          ? (tintColor!.a < 0.99
              ? Color.alphaBlend(tintColor!, baseCardColor)
              : tintColor!)
          : baseCardColor;

      final m3Radius = borderRadius ?? BorderRadius.circular(24);
      final ShapeBorder m3Shape = shape == BoxShape.circle
          ? const CircleBorder()
          : RoundedRectangleBorder(borderRadius: m3Radius);

      Widget m3Card = Material(
        color: flatColor,
        shape: m3Shape,
        clipBehavior: Clip.antiAlias,
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      );

      if (width != null || height != null) {
        m3Card = SizedBox(width: width, height: height, child: m3Card);
      }
      if (margin != null) {
        m3Card = Padding(padding: margin!, child: m3Card);
      }

      return m3Card;
    }

    final opacity = glassProps.effectiveOpacity;
    final defaultBaseColor = isDark
        ? AppColors.pondCardDark
        : AppColors.sillarCard;
    final activeBase = tintColor ?? defaultBaseColor;

    final isDarkBase = activeBase.computeLuminance() < 0.20;
    final effectiveAlpha = (!isDark && isDarkBase)
        ? (0.38 + (1.0 - glassProps.transparency) * 0.44).clamp(0.30, 0.85)
        : opacity;

    // Color de tinte equilibrado para el lente Liquid Glass
    final Color lensTint = isDark
        ? (tintColor ?? const Color(0xFF161820)).withValues(
            alpha: (effectiveAlpha * 0.92).clamp(0.14, 0.86),
          )
        : activeBase.withValues(
            alpha: (effectiveAlpha * 0.88).clamp(0.16, 0.88),
          );

    final cornerRadiusValue = radius.topLeft.x;
    final useOpticalLens = enableRefraction && glassProps.enableBlur;

    Widget innerContent = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    if (width != null || height != null) {
      innerContent = SizedBox(width: width, height: height, child: innerContent);
    }

    Widget result;
    if (useOpticalLens) {
      // Cristal líquido óptico real (refracción, dispersión sutil, luz especular y sombra de contacto)
      result = RepaintBoundary(
        child: LiquidGlassLens(
          style: LiquidGlassPresets.cardStyle(
            isDark: isDark,
            cornerRadius: cornerRadiusValue,
            tintColor: lensTint,
            blurSigma: glassProps.blurSigma,
            showBorders: glassProps.showBorders,
            isCircle: shape == BoxShape.circle,
            liteGlass: glassProps.isLowEndDevice,
          ),
          child: innerContent,
        ),
      );
    } else {
      // Modo alto rendimiento o tarjetas secundarias dentro de listas largas:
      // superficie translúcida pulida con reflejo superior sin costo de shader
      final darkTop = tintColor ?? const Color(0xFF181A22);
      final darkBottom = tintColor != null
          ? tintColor!.withValues(alpha: 0.80)
          : const Color(0xFF101218);

      final gradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                darkTop.withValues(
                  alpha: (effectiveAlpha * 1.08).clamp(0.14, 0.92),
                ),
                darkBottom.withValues(
                  alpha: (effectiveAlpha * 0.85).clamp(0.10, 0.88),
                ),
              ]
            : [
                activeBase.withValues(
                  alpha: (effectiveAlpha * 1.04).clamp(0.16, 0.94),
                ),
                activeBase.withValues(
                  alpha: (effectiveAlpha * 0.88).clamp(0.12, 0.90),
                ),
              ],
      );

      final border = glassProps.showBorders
          ? Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.20)
                  : Colors.white.withValues(alpha: 0.72),
              width: 1.1,
            )
          : null;

      result = RepaintBoundary(
        child: Container(
          decoration: BoxDecoration(
            shape: shape,
            gradient: gradient,
            borderRadius: shape == BoxShape.circle ? null : radius,
            border: border,
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.38)
                    : AppColors.primary.withValues(alpha: 0.06),
                blurRadius: isDark ? 16 : 14,
                spreadRadius: isDark ? -1 : 0,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: shape == BoxShape.circle
                ? BorderRadius.circular(999)
                : radius,
            child: innerContent,
          ),
        ),
      );
    }

    if (margin != null) {
      result = Padding(padding: margin!, child: result);
    }

    return result;
  }
}

/// Diálogo modal con estética de cristal líquido translúcido estilo iOS
class GlassDialog extends StatelessWidget {
  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;

  const GlassDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.padding,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: GlassSurface(
        tintColor: isDark
            ? const Color(0xFF14161D)
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: borderRadius ?? BorderRadius.circular(24),
        padding: padding ?? const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              DefaultTextStyle(
                style:
                    Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700) ??
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                child: title!,
              ),
              const SizedBox(height: 12),
            ],
            if (content != null) ...[
              DefaultTextStyle(
                style:
                    Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(height: 1.45) ??
                    const TextStyle(fontSize: 14),
                child: content!,
              ),
              const SizedBox(height: 20),
            ],
            if (actions != null && actions!.isNotEmpty)
              Row(mainAxisAlignment: MainAxisAlignment.end, children: actions!),
          ],
        ),
      ),
    );
  }
}
