import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/thread_page/filter/model.dart';

final forumFilterProvider = NotifierProvider.autoDispose<ForumFilterNotifier, ThreadFilter>(
  ForumFilterNotifier.new,
);

class ForumFilterNotifier extends Notifier<ThreadFilter> {
  @override
  ThreadFilter build() =>
      const ThreadFilter(search: '', category: null, isSubscribed: false, sort: .lastRepliedTo);

  void update(ThreadFilter Function(ThreadFilter) callback) => state = callback(state);
}
