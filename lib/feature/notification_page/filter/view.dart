import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/notification_page/filter/model.dart';
import 'package:otraku/feature/notification_page/filter/provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/widget/input/pill_selector.dart';
import 'package:otraku/widget/sheets.dart';

class NotificationPageFilterSheet extends StatelessWidget {
  const NotificationPageFilterSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Consumer(
      builder: (context, ref, _) {
        final index = ref.read(notificationsFilterProvider.notifier).state.index;

        return SimpleSheet(
          initialHeight: PillSelector.expectedMinHeight(NotificationsFilter.values.length),
          builder: (context, scrollCtrl) => PillSelector(
            scrollCtrl: scrollCtrl,
            selected: index,
            onTap: (i) {
              ref.read(notificationsFilterProvider.notifier).state = NotificationsFilter.values[i];
              Navigator.pop(context);
            },
            items: NotificationsFilter.values.map((v) => Text(v.localize(l10n))).toList(),
          ),
        );
      },
    );
  }
}
