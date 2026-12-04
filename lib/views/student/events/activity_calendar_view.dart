import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/glass_scaffold.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../models/scheduled_event.dart';
import '../../../providers/scheduled_events_provider.dart';

/// Pantalla emergente (Screen Pop) con calendario mensual interactivo de
/// próximas actividades agendadas por los supervisores.
class ActivityCalendarView extends ConsumerStatefulWidget {
  const ActivityCalendarView({super.key});

  /// Abre la pantalla y opcionalmente retorna el nombre del evento si el alumno
  /// toca «Usar para registro».
  static Future<String?> open(BuildContext context) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ActivityCalendarView()),
    );
  }

  @override
  ConsumerState<ActivityCalendarView> createState() =>
      _ActivityCalendarViewState();
}

class _ActivityCalendarViewState extends ConsumerState<ActivityCalendarView> {
  late DateTime _visibleMonth;
  DateTime? _selectedDate;

  static const List<String> _monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const List<String> _weekdayLabels = [
    'L',
    'M',
    'M',
    'J',
    'V',
    'S',
    'D',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + delta,
        1,
      );
      _selectedDate = null;
    });
  }

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  @override
  Widget build(BuildContext context) {
    final eventsState = ref.watch(scheduledEventsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themePrimary = Theme.of(context).colorScheme.primary;

    // Agrupar eventos por fecha para marcar puntos en el calendario
    final eventsByDate = <String, List<ScheduledEvent>>{};
    for (final ev in eventsState.events) {
      eventsByDate.putIfAbsent(ev.dateKey, () => []).add(ev);
    }

    // Lista filtrada según si el usuario seleccionó un día específico o ve todos
    final List<ScheduledEvent> displayedEvents;
    if (_selectedDate != null) {
      displayedEvents = eventsByDate[_dateKey(_selectedDate!)] ?? const [];
    } else {
      displayedEvents = eventsState.upcomingEvents;
    }

    return GlassScaffold(
      extendBodyBehindAppBar: false,
      appBar: GlassAppBar(
        showBrandHeader: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Volver',
        ),
        title: const Text('Calendario de Actividades'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 22),
            tooltip: 'Sincronizar actividades',
            onPressed: () =>
                ref.read(scheduledEventsProvider.notifier).loadEvents(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(scheduledEventsProvider.notifier).loadEvents(),
        color: themePrimary,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
          children: [
            // Calendario mensual interactivo
            GlassSurface(
              borderRadius: BorderRadius.circular(22),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: () => _changeMonth(-1),
                      ),
                      Text(
                        '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                        style: TextStyle(
                          fontFamily: AppTheme.brandFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.mineralInk,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: () => _changeMonth(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _weekdayLabels.map((label) {
                      return Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.slateMuted,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  _buildMonthGrid(
                    eventsByDate: eventsByDate,
                    isDark: isDark,
                    themePrimary: themePrimary,
                  ),
                  if (_selectedDate != null) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _selectedDate = null),
                        icon: const Icon(Icons.filter_list_off_rounded, size: 16),
                        label: const Text('Ver todos los próximos'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Encabezado de lista
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedDate != null
                          ? 'Actividades · ${AppDateUtils.formatShortDate(_selectedDate!)}'
                          : 'Próximos Eventos Agendados',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.mineralInk,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: themePrimary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${displayedEvents.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: themePrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            if (eventsState.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (displayedEvents.isEmpty)
              GlassSurface(
                borderRadius: BorderRadius.circular(18),
                padding: const EdgeInsets.all(22),
                enableRefraction: false,
                child: Column(
                  children: [
                    Icon(
                      Icons.event_available_rounded,
                      size: 36,
                      color: isDark ? Colors.white38 : AppColors.slateMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _selectedDate != null
                          ? 'No hay actividades programadas para este día.'
                          : 'Aún no hay próximos eventos agendados.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.mineralInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cuando los supervisores publiquen nuevas actividades en la plataforma web, aparecerán aquí automáticamente.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.slateMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...displayedEvents.map(
                (event) => _ScheduledEventTile(
                  event: event,
                  isDark: isDark,
                  themePrimary: themePrimary,
                  onUseForCheckIn: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).pop(event.title);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthGrid({
    required Map<String, List<ScheduledEvent>> eventsByDate,
    required bool isDark,
    required Color themePrimary,
  }) {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final leadingBlanks = firstDay.weekday - 1; // 0 = Lun .. 6 = Dom
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    final now = DateTime.now();
    final todayKey = _dateKey(now);
    final selectedKey = _selectedDate != null ? _dateKey(_selectedDate!) : null;

    return Column(
      children: List.generate(rows, (row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final dayNum = cellIndex - leadingBlanks + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const Expanded(child: SizedBox(height: 40));
              }

              final date = DateTime(
                _visibleMonth.year,
                _visibleMonth.month,
                dayNum,
              );
              final key = _dateKey(date);
              final hasEvents = eventsByDate.containsKey(key);
              final isToday = key == todayKey;
              final isSelected = key == selectedKey;

              return Expanded(
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedDate = isSelected ? null : date;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 40,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? themePrimary
                          : (isToday
                                ? themePrimary.withValues(alpha: 0.16)
                                : Colors.transparent),
                      borderRadius: BorderRadius.circular(12),
                      border: isToday && !isSelected
                          ? Border.all(
                              color: themePrimary.withValues(alpha: 0.55),
                              width: 1.2,
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: (isSelected || isToday || hasEvents)
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.mineralInk),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasEvents
                                ? (isSelected ? Colors.white : themePrimary)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}

class _ScheduledEventTile extends StatelessWidget {
  final ScheduledEvent event;
  final bool isDark;
  final Color themePrimary;
  final VoidCallback onUseForCheckIn;

  const _ScheduledEventTile({
    required this.event,
    required this.isDark,
    required this.themePrimary,
    required this.onUseForCheckIn,
  });

  @override
  Widget build(BuildContext context) {
    final timeRange = event.formattedTimeRange;

    return GlassSurface(
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(14),
      enableRefraction: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Insignia de fecha
              Container(
                width: 48,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: themePrimary.withValues(alpha: isDark ? 0.24 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      '${event.eventDate.day}',
                      style: TextStyle(
                        fontFamily: AppTheme.brandFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: themePrimary,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDateUtils.formatShortDate(event.eventDate)
                          .split(' ')
                          .last
                          .toUpperCase(),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: themePrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: TextStyle(
                              fontFamily: AppTheme.brandFont,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.mineralInk,
                            ),
                          ),
                        ),
                        if (event.isDoubleHours)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.amberTolerance.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              '2x hrs',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.amberTolerance,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (timeRange != null ||
                        (event.location != null &&
                            event.location!.isNotEmpty)) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          if (timeRange != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 13,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.slateMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  timeRange,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                          if (event.location != null &&
                              event.location!.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.slateMuted,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  event.location!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                    if (event.description != null &&
                        event.description!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        event.description!,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.slateMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onUseForCheckIn,
              icon: const Icon(Icons.login_rounded, size: 15),
              label: const Text('Usar para registro'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
