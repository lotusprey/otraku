import 'package:otraku/feature/user/user_item_model.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/paged.dart';

class Follows {
  const Follows({
    this.following = const PagedWithTotal(),
    this.mutuals = const PagedWithTotal(),
    this.followers = const PagedWithTotal(),
    this.requests = const PagedWithTotal(),
  });

  final PagedWithTotal<UserItem> following;
  final PagedWithTotal<UserItem> mutuals;
  final PagedWithTotal<UserItem> followers;
  final PagedWithTotal<FollowRequest> requests;

  int getCount(FollowsTab tab) => switch (tab) {
    .following => following.total,
    .mutuals => mutuals.total,
    .followers => followers.total,
    .requests => requests.total,
  };

  Follows withRequests(PagedWithTotal<FollowRequest> requests) =>
      Follows(following: following, mutuals: mutuals, followers: followers, requests: requests);
}

class FollowRequest {
  const FollowRequest._({required this.user, required this.note});

  factory FollowRequest(Map<String, dynamic> map) =>
      FollowRequest._(user: UserItem(map), note: map['followRequestNote'] ?? '');

  final UserItem user;
  final String note;
}

enum FollowsTab {
  following,
  mutuals,
  followers,
  requests;

  String localize(AppLocalizations l10n) => switch (this) {
    .following => l10n.followed,
    .mutuals => l10n.mutuals,
    .followers => l10n.followers,
    .requests => l10n.followRequests,
  };
}
