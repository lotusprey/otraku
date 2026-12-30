import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/persistence/provider.dart';
import 'package:otraku/feature/repository/provider.dart';
import 'package:otraku/util/graphql.dart';
import 'package:otraku/feature/collection/collection_provider.dart';
import 'package:otraku/feature/settings/settings_model.dart';

final settingsProvider = AsyncNotifierProvider.autoDispose<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<Settings> {
  @override
  FutureOr<Settings> build() async {
    final viewerId = ref.watch(viewerIdProvider);
    if (viewerId == null) return .empty();

    return _fetch();
  }

  Future<Settings> _fetch() async {
    final data = await ref.read(repositoryProvider).request(GqlQuery.settings);
    return Settings(data['Viewer']);
  }

  /// Update settings and if necessary
  /// restart collections to reflect the changes.
  Future<void> updateSettings(Settings other) async {
    final viewerId = ref.watch(viewerIdProvider);
    if (viewerId == null) return;

    final prev = state.value;
    final variables = other.toGraphQlVariables();

    // Sending `displayAdultContent: true` seems to make AniList enable all of its sub-options,
    // so it should only be sent when it has changed.
    if (other.displayAdultContent == prev?.displayAdultContent) {
      variables.remove('displayAdultContent');
    }

    var invalidateAnimeCollection = false;
    var invalidateMangaCollection = false;

    state = await AsyncValue.guard(() async {
      // Updating the names while a removed list still exists would shift the entries of the lists after it,
      // so all deletions must succeed first.
      for (final name in other.animeCustomLists.removed) {
        await _deleteCustomList(name, 'ANIME');
        other.animeCustomLists.confirmRemoval(name);
        invalidateAnimeCollection = true;
      }

      for (final name in other.mangaCustomLists.removed) {
        await _deleteCustomList(name, 'MANGA');
        other.mangaCustomLists.confirmRemoval(name);
        invalidateMangaCollection = true;
      }

      final data = await ref
          .read(repositoryProvider)
          .request(GqlMutation.updateSettings, variables);

      return Settings(data['UpdateUser']);
    });

    // If only some of the changes were saved, fetch the current state of the settings.
    if (state.hasError && (invalidateAnimeCollection || invalidateMangaCollection)) {
      final refetched = await AsyncValue.guard(_fetch);
      if (refetched.hasValue) state = refetched;
    }

    final next = state.value;
    if (prev == null || next == null) return;

    if (prev.scoreFormat != next.scoreFormat || prev.titleLanguage != next.titleLanguage) {
      invalidateAnimeCollection = true;
      invalidateMangaCollection = true;
    } else {
      if (prev.splitCompletedAnime != next.splitCompletedAnime ||
          !listEquals(prev.animeCustomLists.names, next.animeCustomLists.names)) {
        invalidateAnimeCollection = true;
      }

      if (prev.splitCompletedManga != next.splitCompletedManga ||
          !listEquals(prev.mangaCustomLists.names, next.mangaCustomLists.names)) {
        invalidateMangaCollection = true;
      }
    }

    if (invalidateAnimeCollection) {
      ref.invalidate(collectionProvider((userId: viewerId, ofAnime: true)));
    }

    if (invalidateMangaCollection) {
      ref.invalidate(collectionProvider((userId: viewerId, ofAnime: false)));
    }
  }

  Future<void> _deleteCustomList(String name, String type) async {
    final data = await ref.read(repositoryProvider).request(GqlMutation.deleteCustomList, {
      'name': name,
      'type': type,
    });

    if (data['DeleteCustomList']?['deleted'] != true) {
      throw StateError('Failed to delete custom list "$name"');
    }
  }

  Future<void> refetchUnread() async {
    try {
      final data = await ref.read(repositoryProvider).request(GqlQuery.settings, {
        'withData': false,
      });
      state = state.whenData(
        (v) => v.copy(unreadNotifications: data['Viewer']['unreadNotificationCount'] ?? 0),
      );
    } catch (_) {}
  }

  void clearUnread() => state = state.whenData((v) => v.copy(unreadNotifications: 0));
}
