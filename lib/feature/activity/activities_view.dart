import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:otraku/feature/activity/activities_model.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/feature/activity/activities_provider.dart';
import 'package:otraku/feature/activity/activity_card.dart';
import 'package:otraku/feature/settings/settings_provider.dart';
import 'package:otraku/feature/activity/activity_model.dart';
import 'package:otraku/widget/paged_view.dart';

class ActivitiesSubView extends StatefulWidget {
  const ActivitiesSubView(this.tag, this.scrollCtrl);

  final ActivitiesTag tag;
  final ScrollController scrollCtrl;

  @override
  State<ActivitiesSubView> createState() => _ActivitiesSubViewState();
}

class _ActivitiesSubViewState extends State<ActivitiesSubView> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tag = widget.tag;

    return Consumer(
      builder: (context, ref, _) {
        final viewerId = ref.watch(viewerIdProvider);
        final options = ref.watch(persistenceProvider.select((s) => s.options));

        return PagedView<Activity>(
          provider: activitiesProvider(
            tag,
          ).select((s) => s.unwrapPrevious().whenData((data) => data)),
          scrollCtrl: widget.scrollCtrl,
          onRefresh: (invalidate) {
            invalidate(activitiesProvider(tag));
            if (tag is HomeActivitiesTag) {
              ref.read(settingsProvider.notifier).refetchUnread();
            }
          },
          onData: (data) => SliverList(
            delegate: SliverChildBuilderDelegate(
              childCount: data.items.length,
              (context, i) => ActivityCard(
                withHeader: true,
                analogClock: options.analogClock,
                highContrast: options.highContrast,
                activity: data.items[i],
                footer: ActivityFooter(
                  viewerId: viewerId,
                  activity: data.items[i],
                  toggleLike: () =>
                      ref.read(activitiesProvider(tag).notifier).toggleLike(data.items[i]),
                  toggleSubscription: () =>
                      ref.read(activitiesProvider(tag).notifier).toggleSubscription(data.items[i]),
                  togglePin: () =>
                      ref.read(activitiesProvider(tag).notifier).togglePin(data.items[i]),
                  remove: () => ref.read(activitiesProvider(tag).notifier).remove(data.items[i]),
                  onEdited: (map) {
                    final activity = Activity.maybe(map, viewerId, options.imageQuality);

                    if (activity == null) return;

                    ref.read(activitiesProvider(tag).notifier).replace(activity);
                  },
                  reply: () => context.push(Routes.activity(data.items[i].id, tag)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
