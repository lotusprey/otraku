import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/forum/forum_model.dart';
import 'package:otraku/feature/viewer/repository_provider.dart';
import 'package:otraku/util/graphql.dart';
import 'package:otraku/util/paged.dart';

final userThreadsProvider = AsyncNotifierProvider.autoDispose
    .family<UserThreadsNotifier, PagedWithTotal<ThreadItem>, int>(UserThreadsNotifier.new);

class UserThreadsNotifier extends AsyncNotifier<PagedWithTotal<ThreadItem>> {
  UserThreadsNotifier(this.arg);

  final int arg;

  @override
  FutureOr<PagedWithTotal<ThreadItem>> build() => _fetch(const PagedWithTotal());

  Future<void> fetch() async {
    final oldState = state.value ?? const PagedWithTotal();
    if (!oldState.hasNext) return;
    state = await AsyncValue.guard(() => _fetch(oldState));
  }

  Future<PagedWithTotal<ThreadItem>> _fetch(PagedWithTotal<ThreadItem> oldState) async {
    final data = await ref.read(repositoryProvider).request(GqlQuery.threadPage, {
      'userId': arg,
      'page': oldState.next,
      'sort': 'ID_DESC',
    });

    final items = <ThreadItem>[];
    for (final t in data['Page']['threads']) {
      items.add(ThreadItem(t));
    }

    return oldState.withNext(
      items,
      data['Page']['pageInfo']['hasNextPage'] ?? false,
      data['Page']['pageInfo']['total'],
    );
  }
}
