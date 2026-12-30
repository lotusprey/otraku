import 'package:otraku/extension/date_time_extension.dart';
import 'package:otraku/extension/string_extension.dart';
import 'package:otraku/util/markdown.dart';
import 'package:otraku/feature/statistics/model.dart';

typedef UserTag = ({int? id, String? name});

UserTag idUserTag(int id) => (id: id, name: null);

UserTag nameUserTag(String name) => (id: null, name: name);

class User {
  User._({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.description,
    required this.imageUrl,
    required this.bannerUrl,
    required this.siteUrl,
    required this.isFollowed,
    required this.isFollower,
    required this.isFollowRequested,
    required this.requiresFollowRequest,
    required this.isLocked,
    required this.isBlocked,
    required this.donatorTier,
    required this.donatorBadge,
    required this.modRoles,
    required this.animeStats,
    required this.mangaStats,
  });

  factory User(Map<String, dynamic> map) {
    final statistics = map['statistics'];

    final modRoles = <String>[];
    if (map['moderatorRoles'] != null) {
      for (String r in map['moderatorRoles']) {
        modRoles.add(r.noScreamingSnakeCase);
      }
    }

    return User._(
      id: map['id'],
      name: map['name'],
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'] * 1000).formattedDate
          : null,
      description: parseMarkdown(map['about'] ?? ''),
      imageUrl: map['avatar']['large'],
      bannerUrl: map['bannerImage'],
      siteUrl: map['siteUrl'],
      isFollowed: map['isFollowing'] ?? false,
      isFollower: map['isFollower'] ?? false,
      isFollowRequested: map['isFollowRequested'] ?? false,
      requiresFollowRequest: map['privacy'] == 'FOLLOWER_REQUESTS',
      isLocked: map['isLocked'] ?? false,
      isBlocked: map['isBlocked'] ?? false,
      donatorTier: map['donatorTier'] ?? 0,
      donatorBadge: map['donatorBadge'] ?? '',
      modRoles: modRoles,
      animeStats: statistics != null ? Statistics(statistics['anime'], true) : .empty(),
      mangaStats: statistics != null ? Statistics(statistics['manga'], false) : .empty(),
    );
  }

  final int id;
  final String name;
  final String? createdAt;
  final String description;
  final String imageUrl;
  final String? bannerUrl;
  final String? siteUrl;
  bool isFollowed;
  final bool isFollower;
  bool isFollowRequested;
  final bool requiresFollowRequest;
  final bool isLocked;
  final bool isBlocked;
  final int donatorTier;
  final String donatorBadge;
  final List<String> modRoles;
  final Statistics animeStats;
  final Statistics mangaStats;
}
