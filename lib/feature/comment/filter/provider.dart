import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/comment/filter/model.dart';
import 'package:otraku/feature/persistence/provider.dart';

final commentFilterProvider = NotifierProvider.autoDispose<CommentFilterNotifier, CommentFilter>(
  CommentFilterNotifier.new,
);

class CommentFilterNotifier extends Notifier<CommentFilter> {
  @override
  CommentFilter build() => ref.watch(persistenceProvider.select((s) => s.commentFilter));

  @override
  set state(CommentFilter newState) {
    ref.read(persistenceProvider.notifier).setCommentFilter(newState);
  }
}
