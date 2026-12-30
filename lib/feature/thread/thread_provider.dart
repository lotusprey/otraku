import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/extension/future_extension.dart';
import 'package:otraku/feature/comment/filter/model.dart';
import 'package:otraku/feature/comment/filter/provider.dart';
import 'package:otraku/feature/thread/thread_model.dart';
import 'package:otraku/feature/persistence/provider.dart';
import 'package:otraku/feature/repository/provider.dart';
import 'package:otraku/util/graphql.dart';

final threadProvider = AsyncNotifierProvider.autoDispose.family<ThreadNotifier, Thread, int>(
  ThreadNotifier.new,
);

class ThreadNotifier extends AsyncNotifier<Thread> {
  ThreadNotifier(this.arg);

  final int arg;
  late CommentFilter filter;

  @override
  FutureOr<Thread> build() async {
    filter = ref.watch(commentFilterProvider);

    final data = await ref.read(repositoryProvider).request(GqlQuery.thread, {
      'id': arg,
      'withInfo': true,
      'sort': filter.sort.value,
    });

    final options = ref.watch(persistenceProvider.select((s) => s.options));
    return Thread(data, options.imageQuality);
  }

  Future<void> changePage(int page) async {
    // Rebuilding replaces the notifier's ref,
    // so the current one is captured to detect if the thread was reloaded while the page was being fetched.
    final ref = this.ref;

    final value = state.value;
    if (value == null) return;

    state = state.whenData((data) => data.withChangingCommentPage(page));
    state = const AsyncValue.loading();

    final next = await AsyncValue.guard(() async {
      final data = await ref.read(repositoryProvider).request(GqlQuery.thread, {
        'id': arg,
        'page': page,
        'sort': filter.sort.value,
      });

      return value.withChangedCommentPage(data);
    });

    if (!ref.mounted) return;
    state = next;

    // After the error is reported, go back to the page that was already loaded.
    if (next.hasError) state = AsyncValue.data(value);
  }

  void addComment(Map<String, dynamic> map, int? parentCommentId) {
    final value = state.value;
    if (value == null) return;

    // If there's a new thread comment, it can only appear on the page with the newest comments.
    if (parentCommentId == null) {
      final isOnNewestPage = switch (filter.sort) {
        .createdAt => value.commentPage == value.totalCommentPages,
        .createdAtDesc => value.commentPage == 1,
      };

      if (!isOnNewestPage) return;
    }

    state = AsyncValue.data(value.withAddedComment(map, parentCommentId, filter.sort));
  }

  Future<Object?> toggleThreadLike() {
    final value = state.value;
    if (value == null) return Future.value(null);

    return ref.read(repositoryProvider).request(GqlMutation.toggleLike, {
      'id': value.info.id,
      'type': 'THREAD',
    }).getErrorOrNull();
  }

  Future<Object?> toggleCommentLike(int commentId) {
    return ref.read(repositoryProvider).request(GqlMutation.toggleLike, {
      'id': commentId,
      'type': 'THREAD_COMMENT',
    }).getErrorOrNull();
  }

  Future<Object?> toggleThreadSubscription() async {
    final value = state.value;
    if (value == null) return null;

    final info = value.info;
    final prevIsSubscribed = info.isSubscribed;
    info.isSubscribed = !prevIsSubscribed;

    final err = await ref.read(repositoryProvider).request(GqlMutation.toggleThreadSubscription, {
      'id': info.id,
      'subscribe': info.isSubscribed,
    }).getErrorOrNull();

    if (err != null) {
      info.isSubscribed = prevIsSubscribed;
      return err;
    }

    return null;
  }

  Future<Object?> delete() =>
      ref.read(repositoryProvider).request(GqlMutation.deleteThread, {'id': arg}).getErrorOrNull();
}
