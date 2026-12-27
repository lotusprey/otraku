import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/calendar/filter/model.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';

final calendarFilterProvider = NotifierProvider.autoDispose<CalendarFilterNotifier, CalendarFilter>(
  CalendarFilterNotifier.new,
);

class CalendarFilterNotifier extends Notifier<CalendarFilter> {
  @override
  CalendarFilter build() => ref.watch(persistenceProvider.select((s) => s.calendarFilter));

  @override
  set state(CalendarFilter newState) {
    ref.read(persistenceProvider.notifier).setCalendarFilter(newState);
  }
}
