import 'package:otraku/feature/media/media_models.dart';
import 'package:otraku/localizations/gen.dart';

class ReviewsFilter {
  const ReviewsFilter({this.mediaType, this.sort = .createdAtDesc});

  final MediaType? mediaType;
  final ReviewsSort sort;

  ReviewsFilter copyWith({(MediaType?,)? mediaType, ReviewsSort? sort}) => ReviewsFilter(
    mediaType: mediaType == null ? this.mediaType : mediaType.$1,
    sort: sort ?? this.sort,
  );
}

enum ReviewsSort {
  createdAtDesc('CREATED_AT_DESC'),
  createdAt('CREATED_AT'),
  ratingDesc('RATING_DESC'),
  rating('RATING');

  const ReviewsSort(this.value);

  final String value;

  String localize(AppLocalizations l10n) => switch (this) {
    createdAtDesc => l10n.reviewsSortNewest,
    createdAt => l10n.reviewsSortOldest,
    ratingDesc => l10n.reviewsSortHighestRated,
    rating => l10n.reviewsSortLowestRated,
  };
}
