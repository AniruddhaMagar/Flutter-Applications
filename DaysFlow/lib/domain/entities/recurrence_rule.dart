enum RecurrenceType {
  everyDay,
  weekdays,
  weekends,
  customInterval
}

class RecurrenceRule {
  const RecurrenceRule({
    required this.type,
    this.selectedWeekdays = const {},
    this.intervalDays = 2,
  });

  final RecurrenceType type;

  /// ISO weekdays: 1 = Monday .. 7 = Sunday. Used when [type] is [RecurrenceType.weekdays].
  final Set<int> selectedWeekdays;

  /// Interval N (2..30). Used when [type] is [RecurrenceType.customInterval].
  final int intervalDays;

  String get displayLabel {
    switch (type) {
      case RecurrenceType.everyDay:
        return 'Every day';
      case RecurrenceType.weekdays:
        if (selectedWeekdays.isEmpty) return 'Selected weekdays';
        const names = {
          1: 'Mon',
          2: 'Tue',
          3: 'Wed',
          4: 'Thu',
          5: 'Fri',
          6: 'Sat',
          7: 'Sun',
        };
        final sorted = selectedWeekdays.toList()..sort();
        return sorted.map((d) => names[d] ?? '').join(', ');
      case RecurrenceType.weekends:
        return 'Weekends';
      case RecurrenceType.customInterval:
        return 'Every $intervalDays days';
    }
  }
}
