import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/follows/follows_model.dart';
import 'package:otraku/feature/user/user_item_model.dart';
import 'package:otraku/feature/viewer/repository_provider.dart';
import 'package:otraku/util/graphql.dart';

final followsProvider = AsyncNotifierProvider.autoDispose.family<FollowsNotifier, Follows, int>(
  FollowsNotifier.new,
);

class FollowsNotifier extends AsyncNotifier<Follows> {
  FollowsNotifier(this.arg);

  final int arg;

  @override
  FutureOr<Follows> build() => _fetch(const Follows(), null);

  Future<void> fetch(FollowsTab tab) async {
    final oldState = state.value ?? const Follows();
    switch (tab) {
      case .following:
        if (!oldState.following.hasNext) return;
      case .followers:
        if (!oldState.followers.hasNext) return;
    }
    state = await AsyncValue.guard(() => _fetch(oldState, tab));
  }

  Future<Follows> _fetch(Follows oldState, FollowsTab? tab) async {
    final variables = <String, dynamic>{'userId': arg};

    switch (tab) {
      case null:
        variables['withFollowing'] = true;
        variables['withFollowers'] = true;
        break;
      case .following:
        variables['withFollowing'] = true;
        variables['page'] = oldState.following.next;
        break;
      case .followers:
        variables['withFollowers'] = true;
        variables['page'] = oldState.followers.next;
        break;
    }

    final data = await ref.read(repositoryProvider).request(GqlQuery.follows, variables);

    var following = oldState.following;
    var followers = oldState.followers;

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

    return Follows(following: following, followers: followers);
  }
}
