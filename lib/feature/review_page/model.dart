class ReviewItem {
  ReviewItem._({
    required this.id,
    required this.mediaTitle,
    required this.userName,
    required this.summary,
    required this.rating,
    required this.bannerUrl,
  });

  factory ReviewItem(Map<String, dynamic> map) => ReviewItem._(
    id: map['id'],
    mediaTitle: map['media']['title']['userPreferred'],
    userName: map['user']['name'],
    summary: map['summary'],
    rating: '${map['rating']}/${map['ratingAmount']}',
    bannerUrl: map['media']['bannerImage'],
  );

  final int id;
  final String mediaTitle;
  final String userName;
  final String summary;
  final String rating;
  final String? bannerUrl;
}
