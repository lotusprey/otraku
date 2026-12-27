import 'package:otraku/extension/enum_extension.dart';

class CalendarFilter {
  const CalendarFilter({required this.date, required this.season, required this.status});

  factory CalendarFilter.empty() =>
      CalendarFilter(date: DateTime.now(), season: .all, status: .all);

  factory CalendarFilter.fromPersistenceMap(Map<dynamic, dynamic> map) {
    final season = CalendarSeasonFilter.values.getOrFirst(map['season']);
    final status = CalendarStatusFilter.values.getOrFirst(map['status']);

    return CalendarFilter(date: DateTime.now(), season: season, status: status);
  }

  final DateTime date;
  final CalendarSeasonFilter season;
  final CalendarStatusFilter status;

  CalendarFilter copyWith({
    DateTime? date,
    CalendarSeasonFilter? season,
    CalendarStatusFilter? status,
  }) => CalendarFilter(
    date: date ?? this.date,
    season: season ?? this.season,
    status: status ?? this.status,
  );

  Map<String, dynamic> toPersistenceMap() => {'season': season.index, 'status': status.index};
}

enum CalendarSeasonFilter {
  all('All'),
  current('Current'),
  previous('Previous'),
  other('Other');

  const CalendarSeasonFilter(this.label);

  final String label;
}

enum CalendarStatusFilter {
  all('All'),
  watchingAndPlanning('Watching And Planning'),
  notInLists('Not In Lists'),
  other('Other');

  const CalendarStatusFilter(this.label);

  final String label;
}
