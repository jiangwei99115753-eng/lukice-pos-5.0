import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/themes/app_sizes.dart';
import '../providers/locale/locale_notifier.dart';

enum AppDateFilterPreset { all, today, thisWeek, thisMonth, custom }

class AppDateRangeFilter extends ConsumerWidget {
  final AppDateFilterPreset preset;
  final DateTime? rangeStart;
  final DateTime? rangeEndExclusive;
  final ValueChanged<AppDateFilterPreset> onPresetSelected;
  final VoidCallback onPickCustomRange;

  const AppDateRangeFilter({
    super.key,
    required this.preset,
    required this.onPresetSelected,
    required this.onPickCustomRange,
    this.rangeStart,
    this.rangeEndExclusive,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding),
          child: Row(
            children: [
              _Chip(
                label: s.all,
                selected: preset == AppDateFilterPreset.all,
                onTap: () => onPresetSelected(AppDateFilterPreset.all),
              ),
              _Chip(
                label: s.today,
                selected: preset == AppDateFilterPreset.today,
                onTap: () => onPresetSelected(AppDateFilterPreset.today),
              ),
              _Chip(
                label: s.thisWeek,
                selected: preset == AppDateFilterPreset.thisWeek,
                onTap: () => onPresetSelected(AppDateFilterPreset.thisWeek),
              ),
              _Chip(
                label: s.thisMonth,
                selected: preset == AppDateFilterPreset.thisMonth,
                onTap: () => onPresetSelected(AppDateFilterPreset.thisMonth),
              ),
              _Chip(
                label: s.custom,
                selected: preset == AppDateFilterPreset.custom,
                onTap: onPickCustomRange,
              ),
            ],
          ),
        ),
        if (preset == AppDateFilterPreset.custom && rangeStart != null && rangeEndExclusive != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.padding, AppSizes.paddingSmall, AppSizes.padding, 0),
            child: Text(
              _rangeLabel(s, rangeStart!, rangeEndExclusive!),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ),
      ],
    );
  }

  static String _rangeLabel(dynamic s, DateTime start, DateTime endExclusive) {
    final end = endExclusive.subtract(const Duration(days: 1));
    String two(int value) => value.toString().padLeft(2, '0');
    final startLabel = '${start.year}-${two(start.month)}-${two(start.day)}';
    final endLabel = '${end.year}-${two(end.month)}-${two(end.day)}';
    return startLabel == endLabel
        ? s.dateFilterSingle(startLabel)
        : s.dateFilterRange(startLabel, endLabel);
  }

  static ({DateTime? start, DateTime? endExclusive}) resolve(
    AppDateFilterPreset preset, {
    DateTime? customStart,
    DateTime? customEndExclusive,
    DateTime? now,
  }) {
    final localNow = (now ?? DateTime.now()).toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final endExclusive = today.add(const Duration(days: 1));

    return switch (preset) {
      AppDateFilterPreset.all => (start: null, endExclusive: null),
      AppDateFilterPreset.today => (start: today, endExclusive: endExclusive),
      AppDateFilterPreset.thisWeek => (
          start: today.subtract(Duration(days: today.weekday - 1)),
          endExclusive: endExclusive,
        ),
      AppDateFilterPreset.thisMonth => (
          start: DateTime(localNow.year, localNow.month, 1),
          endExclusive: endExclusive,
        ),
      AppDateFilterPreset.custom => (start: customStart, endExclusive: customEndExclusive),
    };
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSizes.paddingSmall),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

Future<DateTimeRange?> showAppDateRangePicker(
  BuildContext context, {
  DateTime? initialStart,
  DateTime? initialEndInclusive,
}) {
  final now = DateTime.now();
  final firstDate = DateTime(now.year - 2);
  final lastDate = DateTime(now.year, now.month, now.day);

  return showDateRangePicker(
    context: context,
    firstDate: firstDate,
    lastDate: lastDate,
    initialDateRange: initialStart == null
        ? null
        : DateTimeRange(
            start: initialStart,
            end: initialEndInclusive ?? initialStart,
          ),
  );
}
