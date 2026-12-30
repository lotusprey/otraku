import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/extension/scroll_controller_extension.dart';
import 'package:otraku/feature/follow_page/widgets/follow_request_list.dart';
import 'package:otraku/feature/follow_page/model.dart';
import 'package:otraku/feature/follow_page/provider.dart';
import 'package:otraku/feature/user_page/widgets/item_grid.dart';
import 'package:otraku/feature/persistence/provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/paged_controller.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/layout/adaptive_scaffold.dart';
import 'package:otraku/widget/layout/top_bar.dart';
import 'package:otraku/widget/paged_view.dart';

class FollowsView extends ConsumerStatefulWidget {
  const FollowsView(this.id);

  final int id;

  @override
  ConsumerState<FollowsView> createState() => _FollowsViewState();
}

class _FollowsViewState extends ConsumerState<FollowsView> with SingleTickerProviderStateMixin {
  /// Follow requests are only visible to their recipient.
  late final _tabs = ref.read(viewerIdProvider) == widget.id
      ? FollowsTab.values
      : FollowsTab.values.where((t) => t != .requests).toList();
  late final _tabCtrl = TabController(length: _tabs.length, vsync: this);
  late final _scrollCtrl = PagedController(
    loadMore: () => ref.read(followsProvider(widget.id).notifier).fetch(_tabs[_tabCtrl.index]),
  );
  late int _visualIndex = _tabCtrl.index;

  @override
  void initState() {
    super.initState();
    _tabCtrl.animation?.addListener(() {
      final i = _tabCtrl.animation!.value.round();
      if (i != _visualIndex) setState(() => _visualIndex = i);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tab = _tabs[_visualIndex];

    final options = ref.watch(persistenceProvider.select((s) => s.options));

    final count = ref.watch(followsProvider(widget.id).select((s) => s.value?.getCount(tab) ?? 0));

    final onRefresh = (invalidate) => invalidate(followsProvider(widget.id));

    return AdaptiveScaffold(
      topBar: TopBarAnimatedSwitcher(
        TopBar(
          key: Key('${tab.name}TopBar'),
          title: tab.localize(l10n),
          trailing: [
            if (count > 0)
              Padding(
                padding: const .only(right: Theming.offset),
                child: Text(count.toString(), style: TextTheme.of(context).titleSmall),
              ),
          ],
        ),
      ),
      navigationConfig: NavigationConfig(
        selected: _visualIndex,
        onChanged: (i) => _tabCtrl.index = i,
        onSame: (_) => _scrollCtrl.scrollToTop(),
        items: {
          FollowsTab.following.localize(l10n): Ionicons.people_circle,
          FollowsTab.mutuals.localize(l10n): Ionicons.swap_horizontal,
          FollowsTab.followers.localize(l10n): Ionicons.person_circle,
          FollowsTab.requests.localize(l10n): Ionicons.person_add_outline,
        },
      ),
      child: TabBarView(
        controller: _tabCtrl,
        children: [
          for (final tab in _tabs)
            switch (tab) {
              .following => PagedView(
                scrollCtrl: _scrollCtrl,
                onRefresh: onRefresh,
                provider: followsProvider(
                  widget.id,
                ).select((s) => s.unwrapPrevious().whenData((data) => data.following)),
                onData: (data) => UserItemGrid(data.items, highContrast: options.highContrast),
              ),
              .mutuals => PagedView(
                scrollCtrl: _scrollCtrl,
                onRefresh: onRefresh,
                provider: followsProvider(
                  widget.id,
                ).select((s) => s.unwrapPrevious().whenData((data) => data.mutuals)),
                onData: (data) => UserItemGrid(data.items, highContrast: options.highContrast),
              ),
              .followers => PagedView(
                scrollCtrl: _scrollCtrl,
                onRefresh: onRefresh,
                provider: followsProvider(
                  widget.id,
                ).select((s) => s.unwrapPrevious().whenData((data) => data.followers)),
                onData: (data) => UserItemGrid(data.items, highContrast: options.highContrast),
              ),
              .requests => PagedView(
                scrollCtrl: _scrollCtrl,
                onRefresh: onRefresh,
                provider: followsProvider(
                  widget.id,
                ).select((s) => s.unwrapPrevious().whenData((data) => data.requests)),
                onData: (data) => FollowRequestList(
                  data.items,
                  highContrast: options.highContrast,
                  answer: ref.read(followsProvider(widget.id).notifier).answerRequest,
                ),
              ),
            },
        ],
      ),
    );
  }
}
