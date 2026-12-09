import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_surface.dart';
import '../../providers/app_version_provider.dart';

/// Diapositiva 1: Bienvenida y resumen rápido de novedades.
class OnboardingWelcomeStep extends ConsumerWidget {
  final Color activeAccent;
  final bool isDark;

  const OnboardingWelcomeStep({
    super.key,
    required this.activeAccent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titleColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.mineralInk;
    final subColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.slateMuted;
    final versionTag =
        ref
            .watch(appPackageInfoProvider)
            .whenOrNull(data: (info) => 'NOVEDADES · v${info.version}') ??
        'NOVEDADES';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          const SizedBox(height: 6),
          // Mascota oficial del museo: Nuty dándote la bienvenida
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 152,
                height: 152,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      activeAccent.withValues(alpha: isDark ? 0.28 : 0.16),
                      activeAccent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              Image.asset(
                'assets/images/nuty/nuty-pose-2.webp',
                height: 148,
                cacheHeight: 300,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Image.asset(
                  'assets/logo/logo_remove_background.png',
                  height: 92,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: activeAccent.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              versionTag,
              style: TextStyle(
                fontFamily: AppTheme.brandFont,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: activeAccent,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Bienvenido a\n${AppConstants.appName}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.brandFont,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.4,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Renovamos la experiencia para que sea más rápida, personalizable y cómoda en cualquier celular.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.brandFont,
              fontSize: 13.5,
              height: 1.45,
              color: subColor,
            ),
          ),
          const SizedBox(height: 20),
          _HighlightRow(
            icon: Icons.science_rounded,
            title: 'Bitácora del Laboratorio Azul',
            subtitle: 'Formulario rápido al registrar salida si estuviste en Sala 1 o Todas.',
            accent: activeAccent,
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          _HighlightRow(
            icon: Icons.event_note_rounded,
            title: 'Calendario de Actividades en vivo',
            subtitle: 'Ve los próximos eventos publicados por supervisores en tiempo real.',
            accent: activeAccent,
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          _HighlightRow(
            icon: Icons.notifications_active_rounded,
            title: 'Alertas inteligentes y pausa mensual',
            subtitle: 'Avisos de tolerancia (+15 min), sin retardo tras eventos y pausa al subir tu reporte.',
            accent: activeAccent,
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          _HighlightRow(
            icon: Icons.auto_awesome_rounded,
            title: 'Más fluida y personalizable',
            subtitle: 'Dock flotante Material 3, Liquid Glass óptico y 6 barras de progreso animadas.',
            accent: activeAccent,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class _HighlightRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final bool isDark;

  const _HighlightRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enableRefraction: false,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: AppTheme.brandFont,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.mineralInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.slateMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
