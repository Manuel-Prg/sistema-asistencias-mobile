import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../providers/scheduled_events_provider.dart';

/// Tarjeta de acceso rápido al Calendario de Actividades agendadas por supervisores.
class UpcomingEventsBannerCard extends ConsumerWidget {
  final VoidCallback onOpenCalendar;

  const UpcomingEventsBannerCard({
    super.key,
    required this.onOpenCalendar,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsState = ref.watch(scheduledEventsProvider);
    final upcoming = eventsState.upcomingEvents;
    final nextEvent = upcoming.isNotEmpty ? upcoming.first : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themePrimary = Theme.of(context).colorScheme.primary;

    return GlassSurface(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(14),
      enableRefraction: false,
      child: InkWell(
        onTap: onOpenCalendar,
        borderRadius: BorderRadius.circular(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: themePrimary.withValues(alpha: isDark ? 0.24 : 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.event_note_rounded,
                color: themePrimary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Calendario de Actividades',
                        style: TextStyle(
                          fontFamily: AppTheme.brandFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.mineralInk,
                        ),
                      ),
                      if (upcoming.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: themePrimary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${upcoming.length}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    nextEvent != null
                        ? 'Próximo: ${nextEvent.title} · ${AppDateUtils.formatShortDate(nextEvent.eventDate)}'
                        : 'Consulta los próximos eventos agendados por supervisores',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.slateMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              color: themePrimary,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
