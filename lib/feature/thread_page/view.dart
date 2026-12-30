import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/feature/thread_page/filter/provider.dart';
import 'package:otraku/feature/thread_page/filter/view.dart';
import 'package:otraku/feature/thread_page/provider.dart';
import 'package:otraku/feature/thread_page/widgets/item_list.dart';
import 'package:otraku/feature/persistence/provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/debounce.dart';
import 'package:otraku/util/paged_controller.dart';
import 'package:otraku/widget/input/search_field.dart';
import 'package:otraku/widget/layout/adaptive_scaffold.dart';
import 'package:otraku/widget/layout/top_bar.dart';
import 'package:otraku/widget/paged_view.dart';

class ThreadPageView extends ConsumerStatefulWidget {
  const ThreadPageView();

  @override
  ConsumerState<ThreadPageView> createState() => _ForumViewState();
}

class _ForumViewState extends ConsumerState<ThreadPageView> {
  late final _scrollCtrl = PagedController(
    loadMore: () => ref.read(threadPageProvider.notifier).fetch(),
  );

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final options = ref.watch(persistenceProvider.select((s) => s.options));

    return AdaptiveScaffold(
      topBar: TopBar(
        trailing: [
          Consumer(
            builder: (context, ref, filterButton) {
              return Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: SearchField(
                        debounce: Debounce(),
                        hint: l10n.forum,
                        value: ref.watch(forumFilterProvider.select((s) => s.search)),
                        onChanged: (search) => ref
                            .read(forumFilterProvider.notifier)
                            .update((s) => s.copyWith(search: search.trim())),
                      ),
                    ),
                    filterButton!,
                  ],
                ),
              );
            },
            child: IconButton(
              tooltip: l10n.filter,
              icon: const Icon(Ionicons.funnel_outline),
              onPressed: () => showThreadFilterSheet(context, ref),
            ),
          ),
        ],
      ),
      child: PagedView(
        provider: threadPageProvider,
        scrollCtrl: _scrollCtrl,
        onRefresh: (invalidate) => invalidate(threadPageProvider),
        onData: (data) => ThreadItemList(data.items, options.highContrast, options.analogClock),
      ),
    );
  }
}
