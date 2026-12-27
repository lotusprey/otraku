import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/extension/future_extension.dart';
import 'package:otraku/feature/notification/notifications_filter_model.dart';
import 'package:otraku/feature/notification/notifications_filter_provider.dart';
import 'package:otraku/feature/notification/notifications_model.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';
import 'package:otraku/util/paged.dart';
import 'package:otraku/feature/viewer/repository_provider.dart';
import 'package:otraku/util/graphql.dart';

final notificationsProvider =
    AsyncNotifierProvider.autoDispose<NotificationsNotifier, PagedWithTotal<SiteNotification>>(
      NotificationsNotifier.new,
    );

class NotificationsNotifier extends AsyncNotifier<PagedWithTotal<SiteNotification>> {
  late NotificationsFilter filter;

  @override
  FutureOr<PagedWithTotal<SiteNotification>> build() async {
    filter = ref.watch(notificationsFilterProvider);
    return await _fetch(const PagedWithTotal());
  }

  Future<void> fetch() async {
    final oldState = state.value ?? const PagedWithTotal();
    if (!oldState.hasNext) return;
    state = await AsyncValue.guard(() => _fetch(oldState));
  }

  Future<Object?> answerFollowRequest(int userId, {required bool approve}) async {
    final err = await ref.read(repositoryProvider).request(
      approve ? GqlMutation.approveFollowRequest : GqlMutation.declineFollowRequest,
      {'userId': userId},
    ).getErrorOrNull();

    if (err != null) return err;
    if (!ref.mounted) return null;

    for (final item in state.value?.items ?? const <SiteNotification>[]) {
      if (item is FollowRequestNotification && item.userId == userId) item.isPending = false;
    }

    return null;
  }

  Future<PagedWithTotal<SiteNotification>> _fetch(PagedWithTotal<SiteNotification> oldState) async {
    final data = await ref.read(repositoryProvider).request(GqlQuery.notifications, {
      'page': oldState.next,
      if (filter == NotificationsFilter.all) ...{
        'withCount': true,
        'resetCount': true,
      } else
        'filter': filter.vars,
    });

    final imageQuality = ref.read(persistenceProvider).options.imageQuality;

    int? unreadCount;
    if (filter.index < 1) {
      unreadCount = data['Viewer']['unreadNotificationCount'] ?? 0;
    }

    final items = <SiteNotification>[];
    for (final n in data['Page']['notifications']) {
      final item = SiteNotification.maybe(n, imageQuality);
      if (item != null) items.add(item);
    }

    return oldState.withNext(items, data['Page']['pageInfo']['hasNextPage'] ?? false, unreadCount);
  }
}
