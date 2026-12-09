import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/liquid_glass_presets.dart';
import '../../../providers/glass_settings_provider.dart';
import 'nav_tab_item.dart';

/// Barra inferior flotante estilo Liquid Glass (`liquid_glass_easy: ^5.2.0`)
/// con luz especular real, refracción óptica, física táctil `LiquidGlassFlex`
/// y animación de división en dos islas al hacer scroll.
class LiquidGlassDock extends ConsumerWidget {
  final List<NavTabItem> tabs;
  final int currentIndex;
  final Animation<double> splitAnimation;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onUnsplit;

  const LiquidGlassDock({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.splitAnimation,
    required this.onTabSelected,
    required this.onUnsplit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = Theme.of(context).colorScheme.primary;
    final useLiteGlass = ref.watch(
      glassSettingsProvider.select((s) => s.isLowEndDevice || !s.enableBlur),
    );

    // Preconstruir los 3 subárboles fuera de AnimatedBuilder para no recrear
    // lentes LiquidGlassLens en cada frame del scroll.
    final fullDock = _buildFullDock(isDark, useLiteGlass);
    final activeTabPod = _buildActiveTabPod(activeColor, isDark, useLiteGlass);
    final searchPod = _buildSearchPod(isDark, useLiteGlass);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: SizedBox(
          height: 62,
          child: AnimatedBuilder(
            animation: splitAnimation,
            builder: (context, _) {
              final t = splitAnimation.value;

              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (t < 0.99)
                    Opacity(
                      opacity: (1.0 - t * 1.8).clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 1.0 - t * 0.10,
                        child: IgnorePointer(
                          ignoring: t > 0.4,
                          child: fullDock,
                        ),
                      ),
                    ),
                  if (t > 0.01)
                    Opacity(
                      opacity: ((t - 0.20) * 1.25).clamp(0.0, 1.0),
                      child: IgnorePointer(
                        ignoring: t < 0.6,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Transform.translate(
                              offset: Offset((1.0 - t) * 44, 0),
                              child: Transform.scale(
                                scale: 0.65 + t * 0.35,
                                child: activeTabPod,
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(-(1.0 - t) * 44, 0),
                              child: Transform.scale(
                                scale: 0.65 + t * 0.35,
                                child: searchPod,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFullDock(bool isDark, bool liteGlass) {
    return RepaintBoundary(
      child: SizedBox(
        height: 62,
        child: LiquidGlassLens(
          style: LiquidGlassPresets.dockStyle(
            isDark: isDark,
            cornerRadius: 31,
            refractionWidth: 26,
            liteGlass: liteGlass,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(tabs.length, (index) {
                final tab = tabs[index];
                return _GlassNavItem(
                  icon: tab.icon,
                  selectedIcon: tab.selectedIcon,
                  label: tab.label,
                  isSelected: currentIndex == index,
                  onTap: () => onTabSelected(index),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTabPod(Color activeColor, bool isDark, bool liteGlass) {
    final currentTab = tabs[currentIndex];

    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          onUnsplit();
        },
        child: SizedBox(
          width: 56,
          height: 56,
          child: LiquidGlassLens(
            touch: const LiquidGlassTouch.flexing(LiquidGlassFlex()),
            style: LiquidGlassPresets.dockStyle(
              isDark: isDark,
              cornerRadius: 28,
              refractionWidth: 20,
              liteGlass: liteGlass,
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: activeColor.withValues(alpha: isDark ? 0.24 : 0.14),
              ),
              child: Center(
                child: Icon(
                  currentTab.selectedIcon,
                  size: 24,
                  color: activeColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchPod(bool isDark, bool liteGlass) {
    final isRecursos = currentIndex == 3;

    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          if (!isRecursos) {
            onTabSelected(3);
          } else {
            onUnsplit();
          }
        },
        child: SizedBox(
          width: 56,
          height: 56,
          child: LiquidGlassLens(
            touch: const LiquidGlassTouch.flexing(LiquidGlassFlex()),
            style: LiquidGlassPresets.dockStyle(
              isDark: isDark,
              cornerRadius: 28,
              refractionWidth: 20,
              liteGlass: liteGlass,
            ),
            child: Center(
              child: Icon(
                Icons.search_rounded,
                size: 23,
                color: isDark ? Colors.white : AppColors.mineralInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNavItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _GlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = Theme.of(context).colorScheme.primary;
    final inactiveColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.slateMuted;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark
                      ? Colors.white.withValues(alpha: 0.16)
                      : activeColor.withValues(alpha: 0.14))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            border: isSelected
                ? Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.24)
                        : activeColor.withValues(alpha: 0.28),
                    width: 0.9,
                  )
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.14 : 1.0,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    isSelected ? selectedIcon : icon,
                    key: ValueKey<bool>(isSelected),
                    size: 22,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontFamily: AppTheme.brandFont,
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? activeColor : inactiveColor,
                  letterSpacing: 0.1,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
