import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../models/attendance_record.dart';
import 'attendance/attendance_history_item.dart';

class AttendanceHistoryList extends StatelessWidget {
  final List<AttendanceRecord> records;

  const AttendanceHistoryList({super.key, required this.records});

  /// Versión Sliver que construye los elementos del historial de forma perezosa
  /// (`SliverList.builder`) dentro de un `CustomScrollView`.
  static List<Widget> buildSlivers({
    required BuildContext context,
    required List<AttendanceRecord> records,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (records.isEmpty) {
      return [
        SliverPadding(
          padding: padding,
          sliver: SliverToBoxAdapter(
            child: _EmptyHistoryCard(isDark: isDark),
          ),
        ),
      ];
    }

    final resolved = padding.resolve(Directionality.of(context));
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(resolved.left, resolved.top, resolved.right, 12),
        sliver: SliverToBoxAdapter(
          child: _HistoryHeader(count: records.length),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          resolved.left,
          0,
          resolved.right,
          resolved.bottom,
        ),
        sliver: SliverList.builder(
          itemCount: records.length,
          itemBuilder: (context, index) => RepaintBoundary(
            child: AttendanceHistoryItem(
              key: ValueKey(records[index].id),
              record: records[index],
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (records.isEmpty) {
      return _EmptyHistoryCard(isDark: isDark);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HistoryHeader(count: records.length),
        const SizedBox(height: 12),
        ...records.map(
          (record) => AttendanceHistoryItem(
            key: ValueKey(record.id),
            record: record,
          ),
        ),
      ],
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  final int count;

  const _HistoryHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Historial Reciente',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        Text(
          'Últimos $count registros',
          style: const TextStyle(fontSize: 12, color: AppColors.slateMuted),
        ),
      ],
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  final bool isDark;

  const _EmptyHistoryCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      borderRadius: BorderRadius.circular(16),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.history_rounded,
              size: 40,
              color: isDark ? AppColors.darkBorder : AppColors.stoneBorder,
            ),
            const SizedBox(height: 8),
            const Text(
              'Aún no tienes registros de asistencia',
              style: TextStyle(fontSize: 14, color: AppColors.slateMuted),
            ),
          ],
        ),
      ),
    );
  }
}
