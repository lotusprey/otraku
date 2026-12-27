import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/extension/build_context_extension.dart';
import 'package:otraku/extension/card_extension.dart';
import 'package:otraku/extension/snack_bar_extension.dart';
import 'package:otraku/feature/notification/notifications_filter_model.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/feature/notification/notifications_filter_provider.dart';
import 'package:otraku/feature/notification/notifications_model.dart';
import 'package:otraku/feature/notification/notifications_provider.dart';
import 'package:otraku/util/background_worker.dart';
import 'package:otraku/util/paged_controller.dart';
import 'package:otraku/feature/edit/edit_view.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/input/pill_selector.dart';
import 'package:otraku/widget/layout/adaptive_scaffold.dart';
import 'package:otraku/widget/layout/hiding_floating_action_button.dart';
import 'package:otraku/widget/layout/top_bar.dart';
import 'package:otraku/widget/cached_image.dart';
import 'package:otraku/widget/html_content.dart';
import 'package:otraku/widget/dialogs.dart';
import 'package:otraku/widget/sheets.dart';
import 'package:otraku/widget/paged_view.dart';
import 'package:otraku/widget/timestamp.dart';

class NotificationsView extends ConsumerStatefulWidget {
  const NotificationsView();

  @override
  ConsumerState<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends ConsumerState<NotificationsView> {
  late final _scrollCtrl = PagedController(
    loadMore: () => ref.read(notificationsProvider.notifier).fetch(),
  );

  @override
  void initState() {
    super.initState();
    BackgroundWorker.clearNotifications();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final unreadCount = ref.watch(notificationsProvider.select((s) => s.value?.total ?? 0));
    final filter = ref.watch(notificationsFilterProvider);
    final options = ref.watch(persistenceProvider.select((s) => s.options));

    final content = _Content(
      unreadCount: unreadCount,
      analogClock: options.analogClock,
      highContrast: options.highContrast,
      scrollCtrl: _scrollCtrl,
    );

    final formFactor = Theming.of(context).formFactor;

    return AdaptiveScaffold(
      topBar: TopBar(title: l10n.notifications),
      floatingAction: formFactor == .phone
          ? HidingFloatingActionButton(
              key: const Key('filter'),
              scrollCtrl: _scrollCtrl,
              child: FloatingActionButton(
                tooltip: l10n.filter,
                onPressed: () => _showFilterSheet(l10n),
                child: const Icon(Ionicons.funnel_outline),
              ),
            )
          : null,
      child: formFactor == .phone
          ? content
          : Row(
              children: [
                PillSelector(
                  selected: filter.index,
                  maxWidth: 120,
                  onTap: (i) => ref.read(notificationsFilterProvider.notifier).state =
                      NotificationsFilter.values[i],
                  items: NotificationsFilter.values.map((v) => Text(v.localize(l10n))).toList(),
                ),
                Expanded(child: content),
              ],
            ),
    );
  }

  void _showFilterSheet(AppLocalizations l10n) {
    showSheet(
      context,
      Consumer(
        builder: (context, ref, _) {
          final index = ref.read(notificationsFilterProvider.notifier).state.index;

          return SimpleSheet(
            initialHeight: PillSelector.expectedMinHeight(NotificationsFilter.values.length),
            builder: (context, scrollCtrl) => PillSelector(
              scrollCtrl: scrollCtrl,
              selected: index,
              onTap: (i) {
                ref.read(notificationsFilterProvider.notifier).state =
                    NotificationsFilter.values[i];
                Navigator.pop(context);
              },
              items: NotificationsFilter.values.map((v) => Text(v.localize(l10n))).toList(),
            ),
          );
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.unreadCount,
    required this.analogClock,
    required this.highContrast,
    required this.scrollCtrl,
  });

  final int unreadCount;
  final bool analogClock;
  final bool highContrast;
  final ScrollController scrollCtrl;

  @override
  Widget build(BuildContext context) {
    return PagedView<SiteNotification>(
      scrollCtrl: scrollCtrl,
      onRefresh: (invalidate) => invalidate(notificationsProvider),
      provider: notificationsProvider,
      onData: (data) => SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) =>
              _NotificationItem(data.items[i], i < unreadCount, analogClock, highContrast),
          childCount: data.items.length,
        ),
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  const _NotificationItem(this.item, this.unread, this.analogClock, this.highContrast);

  final SiteNotification item;
  final bool unread;
  final bool analogClock;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final textTheme = TextTheme.of(context);
    final bodyMediumStyle = textTheme.bodyMedium!;
    final accentedStyle = bodyMediumStyle.copyWith(color: ColorScheme.of(context).primary);

    final bodyMediumLineHeight = context.lineHeight(textTheme.bodyMedium!);
    final labelSmallLineHeight = context.lineHeight(textTheme.labelSmall!);
    final height = bodyMediumLineHeight * 2 + max(labelSmallLineHeight, Theming.iconSmall) + 23;

    return SizedBox(
      height: height + 10,
      child: CardExtension.highContrast(highContrast)(
        margin: const .only(bottom: Theming.offset),
        child: ClipRRect(
          borderRadius: Theming.borderRadiusSmall,
          child: Row(
            children: [
              if (item.imageUrl != null)
                GestureDetector(
                  behavior: .opaque,
                  onTap: () => switch (item) {
                    FollowNotification item => context.push(
                      Routes.user(item.userId, item.imageUrl),
                    ),
                    FollowRequestNotification item => context.push(
                      Routes.user(item.userId, item.imageUrl),
                    ),
                    ActivityNotification item => context.push(
                      Routes.user(item.userId, item.imageUrl),
                    ),
                    ThreadNotification item => context.push(
                      Routes.user(item.userId, item.imageUrl),
                    ),
                    ThreadCommentNotification item => context.push(
                      Routes.user(item.userId, item.imageUrl),
                    ),
                    MediaReleaseNotification item => context.push(
                      Routes.media(item.mediaId, item.imageUrl),
                    ),
                    MediaChangeNotification item => context.push(
                      Routes.media(item.mediaId, item.imageUrl),
                    ),
                    MediaDeletionNotification _ => null,
                    MediaSubmissionUpdateNotification item =>
                      item.itemId != null ? context.push(Routes.media(item.itemId!)) : null,
                    CharacterSubmissionUpdateNotification item =>
                      item.itemId != null ? context.push(Routes.character(item.itemId!)) : null,
                    StaffSubmissionUpdateNotification item =>
                      item.itemId != null ? context.push(Routes.staff(item.itemId!)) : null,
                  },
                  onLongPress: () => switch (item) {
                    MediaReleaseNotification item => showSheet(
                      context,
                      EditView((id: item.mediaId, setComplete: false)),
                    ),
                    MediaChangeNotification item => showSheet(
                      context,
                      EditView((id: item.mediaId, setComplete: false)),
                    ),
                    _ => null,
                  },
                  child: ClipRRect(
                    borderRadius: const BorderRadius.horizontal(left: Theming.radiusSmall),
                    child: CachedImage(item.imageUrl!, width: height / Theming.coverHtoWRatio),
                  ),
                ),
              Flexible(
                child: GestureDetector(
                  behavior: .opaque,
                  onTap: () => switch (item) {
                    FollowNotification item => context.push(
                      Routes.user(item.userId, item.imageUrl),
                    ),
                    FollowRequestNotification item =>
                      item.isPending
                          ? showDialog(
                              context: context,
                              builder: (context) => _FollowRequestDialog(item),
                            )
                          : context.push(Routes.user(item.userId, item.imageUrl)),
                    ActivityNotification item => context.push(Routes.activity(item.activityId)),
                    ThreadNotification item => context.push(Routes.thread(item.threadId)),
                    ThreadCommentNotification item => context.push(Routes.comment(item.commentId)),
                    MediaReleaseNotification item => context.push(
                      Routes.media(item.mediaId, item.imageUrl),
                    ),
                    MediaChangeNotification _ ||
                    MediaDeletionNotification _ ||
                    MediaSubmissionUpdateNotification _ ||
                    CharacterSubmissionUpdateNotification _ ||
                    StaffSubmissionUpdateNotification _ => showDialog(
                      context: context,
                      builder: (context) => _NotificationDialog(item),
                    ),
                  },
                  onLongPress: () => switch (item) {
                    MediaReleaseNotification item => showSheet(
                      context,
                      EditView((id: item.mediaId, setComplete: false)),
                    ),
                    MediaChangeNotification item => showSheet(
                      context,
                      EditView((id: item.mediaId, setComplete: false)),
                    ),
                    _ => null,
                  },
                  child: Padding(
                    padding: Theming.paddingAll,
                    child: Column(
                      mainAxisAlignment: .spaceEvenly,
                      crossAxisAlignment: .stretch,
                      spacing: 3,
                      children: [
                        Flexible(
                          child: Text.rich(
                            overflow: .ellipsis,
                            maxLines: 2,
                            TextSpan(
                              children: [
                                for (int i = 0; i < item.texts.length; i++)
                                  TextSpan(
                                    text: item.texts[i],
                                    style: (i % 2 == 0) ? accentedStyle : bodyMediumStyle,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Timestamp(item.createdAt, analogClock),
                      ],
                    ),
                  ),
                ),
              ),
              if (unread)
                Container(
                  height: height,
                  width: Theming.offset,
                  color: ColorScheme.of(context).primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowRequestDialog extends ConsumerStatefulWidget {
  const _FollowRequestDialog(this.item);

  final FollowRequestNotification item;

  @override
  ConsumerState<_FollowRequestDialog> createState() => _FollowRequestDialogState();
}

class _FollowRequestDialogState extends ConsumerState<_FollowRequestDialog> {
  var _loading = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final item = widget.item;

    return AlertDialog(
      scrollable: true,
      title: Text(item.texts.join()),
      content: item.note.isNotEmpty ? SelectableText(item.note) : null,
      actions: [
        TextButton(
          onPressed: _loading ? null : () => _answer(approve: false),
          child: Text(l10n.actionDecline),
        ),
        TextButton(
          onPressed: _loading ? null : () => _answer(approve: true),
          child: Text(l10n.actionApprove),
        ),
      ],
    );
  }

  void _answer({required bool approve}) async {
    setState(() => _loading = true);

    final err = await ref
        .read(notificationsProvider.notifier)
        .answerFollowRequest(widget.item.userId, approve: approve);

    if (!mounted) return;
    if (err != null) SnackBarExtension.show(context, err.toString());
    Navigator.pop(context);
  }
}

class _NotificationDialog extends StatelessWidget {
  const _NotificationDialog(this.item);

  final SiteNotification item;

  @override
  Widget build(BuildContext context) {
    final bodyMediumStyle = TextTheme.of(context).bodyMedium!;
    final accentedStyle = bodyMediumStyle.copyWith(color: ColorScheme.of(context).primary);
    final imageHeight = context.lineHeight(bodyMediumStyle) * 6;

    return DialogBox(
      Padding(
        padding: const EdgeInsetsGeometry.symmetric(
          vertical: Theming.offset,
          horizontal: Theming.offset * 2,
        ),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          spacing: Theming.offset,
          children: [
            if (item.imageUrl != null)
              Center(
                child: ClipRRect(
                  borderRadius: Theming.borderRadiusSmall,
                  child: CachedImage(
                    item.imageUrl!,
                    height: imageHeight,
                    width: imageHeight / Theming.coverHtoWRatio,
                  ),
                ),
              ),
            Text.rich(
              overflow: .ellipsis,
              TextSpan(
                children: [
                  for (int i = 0; i < item.texts.length; i++)
                    TextSpan(
                      text: item.texts[i],
                      style: (i % 2 == 0) ? accentedStyle : bodyMediumStyle,
                    ),
                ],
              ),
            ),
            ?switch (item) {
              MediaChangeNotification item => SelectionArea(child: HtmlContent(item.reason)),
              MediaDeletionNotification item => SelectionArea(child: HtmlContent(item.reason)),
              SubmissionUpdateNotification item => Text(item.notes),
              _ => null,
            },
          ],
        ),
      ),
    );
  }
}
