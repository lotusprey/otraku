import 'package:otraku/feature/user/user_item_model.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/paged.dart';

class Follows {
  const Follows({this.following = const PagedWithTotal(), this.followers = const PagedWithTotal()});

  final PagedWithTotal<UserItem> following;
  final PagedWithTotal<UserItem> followers;

  int getCount(FollowsTab tab) => switch (tab) {
    .following => following.total,
    .followers => followers.total,
  };
}

enum FollowsTab {
  following,
  followers;

  String localize(AppLocalizations l10n) => switch (this) {
    .following => l10n.followed,
    .followers => l10n.followers,
  };
}
