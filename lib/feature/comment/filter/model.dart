import 'package:otraku/extension/enum_extension.dart';
import 'package:otraku/localizations/gen.dart';

class CommentFilter {
  const CommentFilter({required this.sort});

  factory CommentFilter.empty() => CommentFilter(sort: .createdAt);

  factory CommentFilter.fromPersistenceMap(Map<dynamic, dynamic> map) =>
      CommentFilter(sort: CommentSort.values.getOrFirst(map['sort']));

  final CommentSort sort;

  Map<String, dynamic> toPersistenceMap() => {'sort': sort.index};
}

enum CommentSort {
  createdAt('CREATED_AT'),
  createdAtDesc('CREATED_AT_DESC');

  const CommentSort(this.value);

  final String value;

  String localize(AppLocalizations l10n) => switch (this) {
    createdAt => l10n.commentsSortOldest,
    createdAtDesc => l10n.commentsSortNewest,
  };
}
