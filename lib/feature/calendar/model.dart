import 'package:flutter/widgets.dart';
import 'package:otraku/extension/color_extension.dart';
import 'package:otraku/extension/date_time_extension.dart';
import 'package:otraku/feature/viewer/persistence_model.dart';
import 'package:otraku/feature/collection/collection_models.dart';

class CalendarItem {
  const CalendarItem._({
    required this.mediaId,
    required this.title,
    required this.cover,
    required this.episode,
    required this.airingAt,
    required this.entryStatus,
    required this.streamingServices,
  });

  factory CalendarItem(Map<String, dynamic> map, ImageQuality imageQuality) {
    final streamingServices = <StreamingService>[];
    if (map['media']['externalLinks'] != null) {
      for (final link in map['media']['externalLinks']) {
        if (link['type'] == 'STREAMING') {
          streamingServices.add((
            url: link['url'],
            site: link['site'],
            color: link['color'] != null ? ColorExtension.fromHexString(link['color']) : null,
          ));
        }
      }
    }

    return CalendarItem._(
      mediaId: map['mediaId'],
      title: map['media']['title']['userPreferred'],
      cover: map['media']['coverImage'][imageQuality.value],
      episode: map['episode'],
      airingAt: DateTimeExtension.fromSecondsSinceEpoch(map['airingAt']),
      entryStatus: ListStatus.from(map['media']['mediaListEntry']?['status']),
      streamingServices: streamingServices,
    );
  }

  final int mediaId;
  final String title;
  final String cover;
  final int episode;
  final DateTime airingAt;
  final ListStatus? entryStatus;
  final List<StreamingService> streamingServices;
}

typedef StreamingService = ({String url, String site, Color? color});
