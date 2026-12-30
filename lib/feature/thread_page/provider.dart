import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/thread_page/filter/model.dart';
import 'package:otraku/feature/thread_page/filter/provider.dart';
import 'package:otraku/feature/thread_page/model.dart';
import 'package:otraku/feature/repository/provider.dart';
import 'package:otraku/util/graphql.dart';
import 'package:otraku/util/paged.dart';

final threadPageProvider = AsyncNotifierProvider.autoDispose<ThreadPageNotifier, Paged<ThreadItem>>(
  ThreadPageNotifier.new,
);

final userThreadPageProvider = AsyncNotifierProvider.autoDispose
    .family<UserThreadPageNotifier, PagedWithTotal<ThreadItem>, int>(UserThreadPageNotifier.new);

class ThreadPageNotifier extends AsyncNotifier<Paged<ThreadItem>> {
  late ThreadFilter _filter;

  @override
  FutureOr<Paged<ThreadItem>> build() {
    _filter = ref.watch(forumFilterProvider);
    return _fetch(const Paged());
  }

  Future<void> fetch() async {
    final oldState = state.value ?? const Paged();
    if (!oldState.hasNext) return;
    state = await AsyncValue.guard(() => _fetch(oldState));
  }

  Future<Paged<ThreadItem>> _fetch(Paged<ThreadItem> oldState) async {
    final data = await ref.read(repositoryProvider).request(GqlQuery.threadPage, {
      'page': oldState.next,
      ..._filter.toGraphQlVariables(),
    });

    final items = <ThreadItem>[];
    for (final t in data['Page']['threads']) {
      items.add(ThreadItem(t));
    }

    return oldState.withNext(items, data['Page']['pageInfo']['hasNextPage'] ?? false);
  }
}

class UserThreadPageNotifier extends AsyncNotifier<PagedWithTotal<ThreadItem>> {
  UserThreadPageNotifier(this.arg);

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
