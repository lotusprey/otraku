import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/thread_page/filter/model.dart';
import 'package:otraku/feature/thread_page/filter/provider.dart';
import 'package:otraku/feature/persistence/provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/input/chip_selector.dart';
import 'package:otraku/widget/input/stateful_tiles.dart';
import 'package:otraku/widget/sheets.dart';

void showThreadFilterSheet(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final highContrast = ref.read(persistenceProvider.select((s) => s.options.highContrast));
  var filter = ref.read(forumFilterProvider);

  await showSheet(
    context,
    SimpleSheet(
      initialHeight: Theming.normalTapTarget * 4,
      builder: (context, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const .only(top: Theming.offset),
        children: [
          Padding(
            padding: const .symmetric(horizontal: Theming.offset),
            child: ChipSelector.ensureSelected(
              title: l10n.filterSort,
              items: ThreadSort.values.map((v) => (v.label, v)).toList(),
              value: filter.sort,
              onChanged: (v) => filter = filter.copyWith(sort: v),
              highContrast: highContrast,
            ),
          ),
          Padding(
            padding: const .symmetric(horizontal: Theming.offset),
            child: ChipSelector(
              title: l10n.filterCategory,
              items: ThreadCategory.values.map((v) => (v.label, v)).toList(),
              value: filter.category,
              onChanged: (v) => filter = filter.copyWith(category: (v,)),
              highContrast: highContrast,
            ),
          ),
          StatefulSwitchListTile(
            title: Text(l10n.filterSubscribed),
            value: filter.isSubscribed,
            onChanged: (v) => filter = filter.copyWith(isSubscribed: v),
          ),
        ],
      ),
    ),
  );

  ref.read(forumFilterProvider.notifier).update((_) => filter);
}
