import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/collection/collection_filter_model.dart';
import 'package:otraku/feature/collection/collection_filter_provider.dart';
import 'package:otraku/feature/collection/collection_models.dart';
import 'package:otraku/feature/collection/collection_provider.dart';
import 'package:otraku/feature/tag/model.dart';
import 'package:otraku/feature/tag/provider.dart';

/// The collection's lists filtered by the current search and media filter.
///
/// Empty lists are preserved so that list indices and counts stay aligned.
final collectionFilteredListsProvider = Provider.autoDispose.family<List<EntryList>, CollectionTag>(
  (ref, CollectionTag tag) {
    final filter = ref.watch(collectionFilterProvider(tag));
    final mediaFilter = filter.mediaFilter;
    final search = filter.search.toLowerCase();

    ref
        .watch(collectionProvider(tag).notifier)
        .ensureSorted(mediaFilter.sort, mediaFilter.previewSort);

    final lists = switch (ref.watch(collectionProvider(tag)).unwrapPrevious().value) {
      PreviewCollection c => [c.list],
      FullCollection c => c.lists,
      null => const <EntryList>[],
    };

    final tags = ref.watch(tagsProvider).value;

    return _filter(lists, mediaFilter, search, tags);
  },
);

final collectionEntriesProvider = Provider.autoDispose.family<List<EntryList>, CollectionTag>((
  ref,
  CollectionTag tag,
) {
  final lists = ref.watch(collectionFilteredListsProvider(tag));
  final collection = ref.watch(collectionProvider(tag)).unwrapPrevious().value;

  final nonEmptyLists = lists.where((l) => l.entries.isNotEmpty).toList();

  return switch (collection) {
    PreviewCollection _ => nonEmptyLists,
    FullCollection c when c.index >= 0 && c.index < lists.length =>
      lists[c.index].entries.isEmpty ? const [] : [lists[c.index]],
    FullCollection _ => nonEmptyLists,
    null => const [],
  };
});

List<EntryList> _filter(
  List<EntryList> lists,
  CollectionMediaFilter mediaFilter,
  String search,
  TagCollection? tags,
) {
  final filteredLists = <EntryList>[];
  final releaseStartFrom = mediaFilter.startYearFrom != null
      ? DateTime(mediaFilter.startYearFrom!)
      : DateTime(1920);
  final releaseStartTo = mediaFilter.startYearTo != null
      ? DateTime(mediaFilter.startYearTo! + 1)
      : DateTime.now().add(const Duration(days: 900));

  var tagIdIn = const <int>[];
  var tagIdNotIn = const <int>[];
  if (tags != null) {
    final tagFinder = (String name) => tags.ids[tags.indexByName[name] ?? 0];
    tagIdIn = mediaFilter.tagIn.map(tagFinder).toList();
    tagIdNotIn = mediaFilter.tagNotIn.map(tagFinder).toList();
  }

  for (final l in lists) {
    final entries = <Entry>[];

    for (final entry in l.entries) {
      if (search.isNotEmpty) {
        bool contains = false;
        for (final title in entry.titles) {
          if (title.toLowerCase().contains(search)) {
            contains = true;
            break;
          }
        }

        if (!contains && entry.notes.toLowerCase().contains(search)) {
          contains = true;
        }

        if (!contains) continue;
      }

      if (mediaFilter.country != null && entry.country != mediaFilter.country!.code) {
        continue;
      }

      if (mediaFilter.formats.isNotEmpty && !mediaFilter.formats.contains(entry.format)) {
        continue;
      }

      if (mediaFilter.statuses.isNotEmpty && !mediaFilter.statuses.contains(entry.releaseStatus)) {
        continue;
      }

      if (entry.releaseStart != null) {
        if (releaseStartFrom.isAfter(entry.releaseStart!)) continue;
        if (releaseStartTo.isBefore(entry.releaseStart!)) continue;
      }

      if (mediaFilter.genreIn.isNotEmpty) {
        bool isIn = true;
        for (final genre in mediaFilter.genreIn) {
          if (!entry.genres.contains(genre)) {
            isIn = false;
            break;
          }
        }
        if (!isIn) continue;
      }

      if (mediaFilter.genreNotIn.isNotEmpty) {
        bool isIn = false;
        for (final genre in mediaFilter.genreNotIn) {
          if (entry.genres.contains(genre)) {
            isIn = true;
            break;
          }
        }
        if (isIn) continue;
      }

      if (tagIdIn.isNotEmpty) {
        bool isIn = true;
        for (final tagId in tagIdIn) {
          if (!entry.tagIds.contains(tagId)) {
            isIn = false;
            break;
          }
        }
        if (!isIn) continue;
      }

      if (tagIdNotIn.isNotEmpty) {
        bool isIn = false;
        for (final tagId in tagIdNotIn) {
          if (entry.tagIds.contains(tagId)) {
            isIn = true;
            break;
          }
        }
        if (isIn) continue;
      }

      if (mediaFilter.isPrivate != null && entry.isPrivate != mediaFilter.isPrivate) {
        continue;
      }

      if (mediaFilter.hasNotes != null && entry.notes.isNotEmpty != mediaFilter.hasNotes) {
        continue;
      }

      entries.add(entry);
    }

    filteredLists.add(l.copyWithEntries(entries));
  }

  return filteredLists;
}
