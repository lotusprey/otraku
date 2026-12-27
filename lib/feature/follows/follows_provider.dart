import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/extension/future_extension.dart';
import 'package:otraku/feature/follows/follows_model.dart';
import 'package:otraku/feature/user/user_item_model.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';
import 'package:otraku/feature/viewer/repository_provider.dart';
import 'package:otraku/util/graphql.dart';
import 'package:otraku/util/paged.dart';

final followsProvider = AsyncNotifierProvider.autoDispose.family<FollowsNotifier, Follows, int>(
  FollowsNotifier.new,
);

class FollowsNotifier extends AsyncNotifier<Follows> {
  FollowsNotifier(this.arg);

  /// Must match the page size in [GqlQuery.follows].
  static const _requestsPerPage = 50;

  /// If there are fewer loaded requests, they may not fill the screen
  /// and there would be no way to scroll down and load more.
  static const _minRequests = 20;

  final int arg;

  /// The viewer can only see their own follow requests.
  late bool _isViewer;

  /// Prevents a page, that was requested before an answer
  /// was given, from bringing the answered request back.
  final _answeredIds = <int>{};

  @override
  FutureOr<Follows> build() {
    _isViewer = ref.watch(viewerIdProvider) == arg;
    _answeredIds.clear();
    return _fetch(const Follows(), null);
  }

  Future<void> fetch(FollowsTab tab) async {
    final oldState = state.value ?? const Follows();
    switch (tab) {
      case .following:
        if (!oldState.following.hasNext) return;
      case .mutuals:
        if (!oldState.mutuals.hasNext) return;
      case .followers:
        if (!oldState.followers.hasNext) return;
      case .requests:
        if (!_isViewer || !oldState.requests.hasNext) return;
    }
    state = await AsyncValue.guard(() => _fetch(oldState, tab));
  }

  Future<Follows> _fetch(Follows oldState, FollowsTab? tab) async {
    final variables = <String, dynamic>{'userId': arg};

    switch (tab) {
      case null:
        variables['withFollowing'] = true;
        variables['withMutuals'] = true;
        variables['withFollowers'] = true;
        variables['withRequests'] = _isViewer;
        break;
      case .following:
        variables['withFollowing'] = true;
        variables['page'] = oldState.following.next;
        break;
      case .mutuals:
        variables['withMutuals'] = true;
        variables['page'] = oldState.mutuals.next;
        break;
      case .followers:
        variables['withFollowers'] = true;
        variables['page'] = oldState.followers.next;
        break;
      case .requests:
        // Answered requests are gone from the API, which shifts the remaining ones to earlier pages.
        // The next page depends on how many pending requests are loaded.
        variables['withRequests'] = true;
        variables['page'] = oldState.requests.items.length ~/ _requestsPerPage + 1;
        break;
    }

    final data = await ref.read(repositoryProvider).request(GqlQuery.follows, variables);

    var following = oldState.following;
    var mutuals = oldState.mutuals;
    var followers = oldState.followers;
    var requests = oldState.requests;

    if (tab == null || tab == .following) {
      final map = data['following'];
      final items = <UserItem>[];
      for (final u in map['following']) {
        items.add(UserItem(u));
      }

      following = following.withNext(
        items,
        map['pageInfo']['hasNextPage'] ?? false,
        map['pageInfo']['total'],
      );
    }

    if (tab == null || tab == .mutuals) {
      final map = data['mutuals'];
      final items = <UserItem>[];
      for (final u in map['mutualFollowers']) {
        items.add(UserItem(u));
      }

      mutuals = mutuals.withNext(
        items,
        map['pageInfo']['hasNextPage'] ?? false,
        map['pageInfo']['total'],
      );
    }

    if (tab == null || tab == .followers) {
      final map = data['followers'];
      final items = <UserItem>[];
      for (final u in map['followers']) {
        items.add(UserItem(u));
      }

      followers = followers.withNext(
        items,
        map['pageInfo']['hasNextPage'] ?? false,
        map['pageInfo']['total'],
      );
    }

    if (_isViewer && (tab == null || tab == .requests)) {
      final map = data['requests'];

      // Pages can overlap, so already loaded requests must be skipped.
      final items = {for (final r in requests.items) r.user.id: r};
      for (final u in map['followRequests']) {
        items.putIfAbsent(u['id'], () => FollowRequest(u));
      }
      items.removeWhere((id, _) => _answeredIds.contains(id));

      requests = PagedWithTotal(
        items: items.values.toList(),
        hasNext: map['pageInfo']['hasNextPage'] ?? false,
        next: requests.next + 1,
        total: map['pageInfo']['total'] ?? requests.total,
      );
    }

    return Follows(
      following: following,
      mutuals: mutuals,
      followers: followers,
      requests: requests,
    );
  }

  Future<Object?> answerRequest(int userId, {required bool approve}) async {
    final err = await ref.read(repositoryProvider).request(
      approve ? GqlMutation.approveFollowRequest : GqlMutation.declineFollowRequest,
      {'userId': userId},
    ).getErrorOrNull();

    if (err != null) return err;
    if (!ref.mounted) return null;

    _answeredIds.add(userId);

    final value = state.value;
    if (value == null) return null;

    final requests = PagedWithTotal(
      items: value.requests.items.where((r) => r.user.id != userId).toList(),
      hasNext: value.requests.hasNext,
      next: value.requests.next,
      total: max(0, value.requests.total - 1),
    );

    state = AsyncValue.data(value.withRequests(requests));

    if (requests.hasNext && requests.items.length < _minRequests) {
      await fetch(.requests);
    }
    return null;
  }
}
