import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/user/user_model.dart';
import 'package:otraku/feature/viewer/repository_provider.dart';
import 'package:otraku/util/graphql.dart';

typedef UserTag = ({int? id, String? name});

UserTag idUserTag(int id) => (id: id, name: null);

UserTag nameUserTag(String name) => (id: null, name: name);

final userProvider = AsyncNotifierProvider.autoDispose.family<UserNotifier, User, UserTag>(
  UserNotifier.new,
);

class UserNotifier extends AsyncNotifier<User> {
  UserNotifier(this.arg);

  final UserTag arg;

  @override
  FutureOr<User> build() async {
    final data = await ref
        .read(repositoryProvider)
        .request(GqlQuery.user, arg.id != null ? {'id': arg.id} : {'name': arg.name});
    return User(data['User']);
  }

  Future<Object?> toggleFollow([String? note]) async {
    final user = state.value;
    if (user == null) return null;

    try {
      final data = await ref.read(repositoryProvider).request(GqlMutation.toggleFollow, {
        'userId': user.id,
        'note': ?note,
      });

      final result = data['ToggleFollow'];
      user.isFollowed = result['isFollowing'] ?? false;
      user.isFollowRequested = result['isFollowRequested'] ?? false;

      // The contents of the profile need to be loaded or hidden.
      if (ref.mounted && result['isLocked'] != user.isLocked) ref.invalidateSelf();

      return null;
    } catch (e) {
      return e;
    }
  }

  Future<Object?> cancelFollowRequest() async {
    final user = state.value;
    if (user == null) return null;

    try {
      final data = await ref.read(repositoryProvider).request(GqlMutation.cancelFollowRequest, {
        'userId': user.id,
      });

      final result = data['CancelFollowRequest'];
      user.isFollowed = result['isFollowing'] ?? false;
      user.isFollowRequested = result['isFollowRequested'] ?? false;

      // The request may have been approved in the meantime.
      if (ref.mounted && result['isLocked'] != user.isLocked) ref.invalidateSelf();

      return null;
    } catch (e) {
      return e;
    }
  }
}
