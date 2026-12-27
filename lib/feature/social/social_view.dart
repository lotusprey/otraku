import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/extension/scroll_controller_extension.dart';
import 'package:otraku/feature/activity/activities_model.dart';
import 'package:otraku/feature/activity/activities_provider.dart';
import 'package:otraku/feature/activity/activities_view.dart';
import 'package:otraku/feature/activity/activity_filter_sheet.dart';
import 'package:otraku/feature/comment/comment_model.dart';
import 'package:otraku/feature/comment/comment_tile.dart';
import 'package:otraku/feature/comment/user_comments_provider.dart';
import 'package:otraku/feature/composition/composition_model.dart';
import 'package:otraku/feature/composition/composition_view.dart';
import 'package:otraku/feature/forum/thread_item_list.dart';
import 'package:otraku/feature/forum/user_threads_provider.dart';
import 'package:otraku/feature/social/social_model.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/paged_controller.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/layout/adaptive_scaffold.dart';
import 'package:otraku/widget/layout/hiding_floating_action_button.dart';
import 'package:otraku/widget/layout/top_bar.dart';
import 'package:otraku/widget/paged_view.dart';
import 'package:otraku/widget/sheets.dart';

class SocialView extends ConsumerStatefulWidget {
  const SocialView(this.id);

  final int id;

  @override
  ConsumerState<SocialView> createState() => _SocialViewState();
}

class _SocialViewState extends ConsumerState<SocialView> with SingleTickerProviderStateMixin {
  late final _activitiesTag = UserActivitiesTag(widget.id);
  late final _tabCtrl = TabController(length: SocialTab.values.length, vsync: this);
  late final _activitiesScrollCtrl = PagedController(
    loadMore: () => ref.read(activitiesProvider(_activitiesTag).notifier).fetch(),
  );
  late final _threadsScrollCtrl = PagedController(
    loadMore: () => ref.read(userThreadsProvider(widget.id).notifier).fetch(),
  );
  late final _commentsScrollCtrl = PagedController(
    loadMore: () => ref.read(userCommentsProvider(widget.id).notifier).fetch(),
  );
  late int _visualIndex = _tabCtrl.index;

  @override
  void initState() {
    super.initState();
    _tabCtrl.animation?.addListener(() {
      // When jumping between distant tabs, the ones in between must not be selected,
      // as that would load their contents.
      final i = _tabCtrl.indexIsChanging ? _tabCtrl.index : _tabCtrl.animation!.value.round();
      if (i != _visualIndex) setState(() => _visualIndex = i);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _activitiesScrollCtrl.dispose();
    _threadsScrollCtrl.dispose();
    _commentsScrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tab = SocialTab.values[_visualIndex];

    final viewerId = ref.watch(viewerIdProvider);

    final count = switch (tab) {
      .activities => 0,
      .threads => ref.watch(userThreadsProvider(widget.id).select((s) => s.value?.total ?? 0)),
      .comments => ref.watch(userCommentsProvider(widget.id).select((s) => s.value?.total ?? 0)),
    };

    return AdaptiveScaffold(
      topBar: TopBarAnimatedSwitcher(
        TopBar(
          key: Key('${tab.name}TopBar'),
          title: tab.localize(l10n),
          trailing: [
            if (tab == .activities)
              IconButton(
                tooltip: l10n.filter,
                icon: const Icon(Ionicons.funnel_outline),
                onPressed: () => showActivityFilterSheet(context, ref, _activitiesTag),
              )
            else if (count > 0)
              Padding(
                padding: const .only(right: Theming.offset),
                child: Text(count.toString(), style: TextTheme.of(context).titleSmall),
              ),
          ],
        ),
      ),
      floatingAction: tab == .activities && viewerId != null
          ? HidingFloatingActionButton(
              key: const Key('post'),
              scrollCtrl: _activitiesScrollCtrl,
              child: FloatingActionButton(
                tooltip: widget.id == viewerId ? l10n.postsAdd : l10n.postsAddMessage,
                child: const Icon(Icons.edit_outlined),
                onPressed: () => showSheet(
                  context,
                  CompositionView(
                    tag: widget.id == viewerId
                        ? const StatusActivityCompositionTag(id: null)
                        : MessageActivityCompositionTag(id: null, recipientId: widget.id),
                    onSaved: (map) =>
                        ref.read(activitiesProvider(_activitiesTag).notifier).prepend(map),
                  ),
                ),
              ),
            )
          : null,
      navigationConfig: NavigationConfig(
        selected: _visualIndex,
        onChanged: (i) => _tabCtrl.index = i,
        onSame: (i) => switch (SocialTab.values[i]) {
          .activities => _activitiesScrollCtrl.scrollToTop(),
          .threads => _threadsScrollCtrl.scrollToTop(),
          .comments => _commentsScrollCtrl.scrollToTop(),
        },
        items: {
          SocialTab.activities.localize(l10n): Ionicons.pulse_outline,
          SocialTab.threads.localize(l10n): Ionicons.chatbubble_outline,
          SocialTab.comments.localize(l10n): Ionicons.chatbubbles_outline,
        },
      ),
      child: TabBarView(
        controller: _tabCtrl,
        children: [
          ActivitiesSubView(_activitiesTag, _activitiesScrollCtrl),
          _ThreadsSubview(widget.id, _threadsScrollCtrl),
          _CommentsSubview(widget.id, _commentsScrollCtrl),
        ],
      ),
    );
  }
}

class _ThreadsSubview extends ConsumerStatefulWidget {
  const _ThreadsSubview(this.userId, this.scrollCtrl);

  final int userId;
  final ScrollController scrollCtrl;

  @override
  ConsumerState<_ThreadsSubview> createState() => _ThreadsSubviewState();
}

class _ThreadsSubviewState extends ConsumerState<_ThreadsSubview>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final options = ref.watch(persistenceProvider.select((s) => s.options));

    return PagedView(
      scrollCtrl: widget.scrollCtrl,
      onRefresh: (invalidate) => invalidate(userThreadsProvider(widget.userId)),
      provider: userThreadsProvider(widget.userId),
      onData: (data) => ThreadItemList(data.items, options.highContrast, options.analogClock),
    );
  }
}

class _CommentsSubview extends ConsumerStatefulWidget {
  const _CommentsSubview(this.userId, this.scrollCtrl);

  final int userId;
  final ScrollController scrollCtrl;

  @override
  ConsumerState<_CommentsSubview> createState() => _CommentsSubviewState();
}

class _CommentsSubviewState extends ConsumerState<_CommentsSubview>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final viewerId = ref.watch(viewerIdProvider);
    final options = ref.watch(persistenceProvider.select((s) => s.options));

    return PagedView(
      scrollCtrl: widget.scrollCtrl,
      onRefresh: (invalidate) => invalidate(userCommentsProvider(widget.userId)),
      provider: userCommentsProvider(widget.userId),
      onData: (data) =>
          _CommentItemList(data.items, viewerId, options.highContrast, options.analogClock),
    );
  }
}

class _CommentItemList extends StatelessWidget {
  const _CommentItemList(this.items, this.viewerId, this.highContrast, this.analogClock);

  final List<Comment> items;
  final int? viewerId;
  final bool highContrast;
  final bool analogClock;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];

        final openThread = () => context.push(Routes.thread(item.threadId));

        return Padding(
          padding: const .only(bottom: Theming.offset),
          child: Column(
            crossAxisAlignment: .start,
            spacing: Theming.offset,
            children: [
              Semantics(
                onTap: openThread,
                child: GestureDetector(
                  onTap: openThread,
                  behavior: .opaque,
                  child: Text(item.threadTitle, style: TextTheme.of(context).bodyMedium),
                ),
              ),
              CommentTile(
                item,
                viewerId: viewerId,
                highContrast: highContrast,
                analogClock: analogClock,
              ),
            ],
          ),
        );
      },
    );
  }
}
