import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/comment/comment_model.dart';
import 'package:otraku/feature/viewer/repository_provider.dart';
import 'package:otraku/util/graphql.dart';
import 'package:otraku/util/paged.dart';

final userCommentsProvider = AsyncNotifierProvider.autoDispose
    .family<UserCommentsNotifier, PagedWithTotal<Comment>, int>(UserCommentsNotifier.new);

class UserCommentsNotifier extends AsyncNotifier<PagedWithTotal<Comment>> {
  UserCommentsNotifier(this.arg);

  final int arg;

  @override
  FutureOr<PagedWithTotal<Comment>> build() => _fetch(const PagedWithTotal());

  Future<void> fetch() async {
    final oldState = state.value ?? const PagedWithTotal();
    if (!oldState.hasNext) return;
    state = await AsyncValue.guard(() => _fetch(oldState));
  }

  Future<PagedWithTotal<Comment>> _fetch(PagedWithTotal<Comment> oldState) async {
    final data = await ref.read(repositoryProvider).request(GqlQuery.commentPage, {
      'userId': arg,
      'page': oldState.next,
    });

    final items = <Comment>[];
    for (final c in data['Page']['threadComments']) {
      items.add(Comment(c));
    }

    return oldState.withNext(
      items,
      data['Page']['pageInfo']['hasNextPage'] ?? false,
      data['Page']['pageInfo']['total'],
    );
  }
}
