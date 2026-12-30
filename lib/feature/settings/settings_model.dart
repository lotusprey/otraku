import 'package:otraku/feature/collection/collection_models.dart';
import 'package:otraku/feature/media/media_models.dart';
import 'package:otraku/feature/notification_page/model.dart';
import 'package:otraku/localizations/gen.dart';

/// Some fields are modifiable to allow for quick and simple edits.
/// But to apply those edits, the [SettingsNotifier] should be used.
class Settings {
  Settings._({
    required this.unreadNotifications,
    required this.scoreFormat,
    required this.defaultSort,
    required this.titleLanguage,
    required this.personNaming,
    required this.activityMergeTime,
    required this.splitCompletedAnime,
    required this.splitCompletedManga,
    required this.displayAdultContent,
    required this.includeAdultContentInSearch,
    required this.includeAdultContentInQuickSearch,
    required this.displayAdultActivities,
    required this.airingNotifications,
    required this.advancedScoringEnabled,
    required this.restrictMessagesToFollowing,
    required this.advancedScoreSections,
    required this.animeCustomLists,
    required this.mangaCustomLists,
    required this.disabledListActivity,
    required this.notificationOptions,
  });

  factory Settings(Map<String, dynamic> map) => Settings._(
    unreadNotifications: map['unreadNotificationCount'] ?? 0,
    scoreFormat: ScoreFormat.from(map['mediaListOptions']?['scoreFormat']),
    defaultSort: EntrySort.fromRowOrder(map['mediaListOptions']?['rowOrder']),
    titleLanguage: TitleLanguage.from(map['options']?['titleLanguage']),
    personNaming: PersonNaming.from(map['options']?['staffNameLanguage']),
    activityMergeTime: map['options']?['activityMergeTime'] ?? 720,
    splitCompletedAnime:
        map['mediaListOptions']?['animeList']?['splitCompletedSectionByFormat'] ?? false,
    splitCompletedManga:
        map['mediaListOptions']?['mangaList']?['splitCompletedSectionByFormat'] ?? false,
    displayAdultContent: map['options']?['displayAdultContent'] ?? false,
    includeAdultContentInSearch: map['options']?['includeAdultContentInSearch'] ?? false,
    includeAdultContentInQuickSearch: map['options']?['includeAdultContentInQuickSearch'] ?? false,
    displayAdultActivities: map['options']?['displayAdultActivities'] ?? false,
    airingNotifications: map['options']?['airingNotifications'] ?? true,
    advancedScoringEnabled:
        map['mediaListOptions']?['animeList']?['advancedScoringEnabled'] ?? false,
    restrictMessagesToFollowing: map['options']?['restrictMessagesToFollowing'] ?? false,
    advancedScoreSections: _nonNullElements(
      map['mediaListOptions']?['animeList']?['advancedScoring'],
    ),
    animeCustomLists: CustomLists(map['mediaListOptions']?['animeList']?['customLists']),
    mangaCustomLists: CustomLists(map['mediaListOptions']?['mangaList']?['customLists']),
    disabledListActivity: {
      for (var activity in map['options']?['disabledListActivity'] ?? const [])
        ?ListStatus.from(activity['type']): activity['disabled'] ?? false,
    },
    notificationOptions: {
      for (var option in map['options']?['notificationOptions'] ?? const [])
        ?NotificationType.from(option['type']): option['enabled'] ?? true,
    },
  );

  static List<String> _nonNullElements(List<dynamic>? names) => [...?names?.whereType<String>()];

  factory Settings.empty() => Settings._(
    unreadNotifications: 0,
    scoreFormat: .point10,
    defaultSort: .title,
    titleLanguage: .romaji,
    personNaming: .romajiWestern,
    activityMergeTime: 720,
    splitCompletedAnime: false,
    splitCompletedManga: false,
    displayAdultContent: false,
    includeAdultContentInSearch: false,
    includeAdultContentInQuickSearch: false,
    displayAdultActivities: false,
    airingNotifications: true,
    advancedScoringEnabled: false,
    restrictMessagesToFollowing: false,
    advancedScoreSections: const [],
    animeCustomLists: CustomLists(null),
    mangaCustomLists: CustomLists(null),
    disabledListActivity: const {},
    notificationOptions: const {},
  );

  ScoreFormat scoreFormat;
  EntrySort defaultSort;
  TitleLanguage titleLanguage;
  PersonNaming personNaming;
  int activityMergeTime;
  bool splitCompletedAnime;
  bool splitCompletedManga;
  bool displayAdultContent;
  bool includeAdultContentInSearch;
  bool includeAdultContentInQuickSearch;
  bool displayAdultActivities;
  bool airingNotifications;
  bool advancedScoringEnabled;
  bool restrictMessagesToFollowing;
  final int unreadNotifications;
  final List<String> advancedScoreSections;
  final CustomLists animeCustomLists;
  final CustomLists mangaCustomLists;
  final Map<ListStatus, bool> disabledListActivity;
  final Map<NotificationType, bool> notificationOptions;

  /// AniList leaves it to clients to apply this preference to media searches.
  bool get excludesAdultMediaFromSearch => !displayAdultContent || !includeAdultContentInSearch;

  Settings copy({int unreadNotifications = 0}) => Settings._(
    unreadNotifications: unreadNotifications,
    scoreFormat: scoreFormat,
    defaultSort: defaultSort,
    titleLanguage: titleLanguage,
    personNaming: personNaming,
    activityMergeTime: activityMergeTime,
    splitCompletedAnime: splitCompletedAnime,
    splitCompletedManga: splitCompletedManga,
    displayAdultContent: displayAdultContent,
    includeAdultContentInSearch: includeAdultContentInSearch,
    includeAdultContentInQuickSearch: includeAdultContentInQuickSearch,
    displayAdultActivities: displayAdultActivities,
    airingNotifications: airingNotifications,
    advancedScoringEnabled: advancedScoringEnabled,
    restrictMessagesToFollowing: restrictMessagesToFollowing,
    advancedScoreSections: [...advancedScoreSections],
    animeCustomLists: animeCustomLists.copy(),
    mangaCustomLists: mangaCustomLists.copy(),
    disabledListActivity: {...disabledListActivity},
    notificationOptions: {...notificationOptions},
  );

  Map<String, dynamic> toGraphQlVariables() => {
    'titleLanguage': titleLanguage.value,
    'staffNameLanguage': personNaming.value,
    'activityMergeTime': activityMergeTime,
    'displayAdultContent': displayAdultContent,
    'includeAdultContentInSearch': includeAdultContentInSearch,
    'includeAdultContentInQuickSearch': includeAdultContentInQuickSearch,
    'displayAdultActivities': displayAdultActivities,
    'scoreFormat': scoreFormat.value,
    'rowOrder': defaultSort.toRowOrder(),
    'advancedScoring': advancedScoreSections,
    'advancedScoringEnabled': advancedScoringEnabled,
    if (animeCustomLists.needsUpdate) 'animeCustomLists': animeCustomLists.toGraphQlVariable(),
    if (mangaCustomLists.needsUpdate) 'mangaCustomLists': mangaCustomLists.toGraphQlVariable(),
    'splitCompletedAnime': splitCompletedAnime,
    'splitCompletedManga': splitCompletedManga,
    'restrictMessagesToFollowing': restrictMessagesToFollowing,
    'airingNotifications': airingNotifications,
    'disabledListActivity': disabledListActivity.entries
        .map((e) => {'type': e.key.value, 'disabled': e.value})
        .toList(),
    'notificationOptions': notificationOptions.entries
        .map((e) => {'type': e.key.value, 'enabled': e.value})
        .toList(),
  };
}

/// The names of the viewer's custom lists, along with the pending edits to them.
///
/// When the names are updated, AniList matches entries to lists by position. So the order must
/// be preserved and removed lists must be deleted separately, before the names are updated.
class CustomLists {
  CustomLists(List<dynamic>? names)
    : _lists = [
        for (final name in names ?? const [])
          name is String ? (savedName: name, name: name) : (savedName: null, name: null),
      ],
      _removed = [];

  CustomLists._(this._lists, this._removed);

  /// [savedName] is what AniList knows the list by and it's `null`, if the list is new.
  /// If AniList returns a malformed list, [name] is `null` and only holds the list's position.
  final List<({String? savedName, String? name})> _lists;
  final List<String> _removed;

  List<String> get names => [for (final list in _lists) ?list.name];

  /// The saved names of lists that are yet to be deleted.
  List<String> get removed => [..._removed];

  /// If there are new or renamed lists.
  bool get needsUpdate => _lists.any((list) => list.name != list.savedName);

  void add(String name) => _lists.add((savedName: null, name: name));

  void rename(String name, String newName) {
    final i = _lists.indexWhere((list) => list.name == name);
    if (i >= 0) _lists[i] = (savedName: _lists[i].savedName, name: newName);
  }

  void remove(String name) {
    final i = _lists.indexWhere((list) => list.name == name);
    if (i < 0) return;

    final savedName = _lists.removeAt(i).savedName;
    if (savedName != null) _removed.add(savedName);
  }

  /// Should be called after AniList has deleted the list.
  void confirmRemoval(String savedName) => _removed.remove(savedName);

  CustomLists copy() => CustomLists._([..._lists], [..._removed]);

  List<String?> toGraphQlVariable() => [for (final list in _lists) list.name];
}

enum TitleLanguage {
  romaji('ROMAJI'),
  english('ENGLISH'),
  native('NATIVE');

  const TitleLanguage(this.value);

  final String value;

  static TitleLanguage from(String? value) =>
      TitleLanguage.values.firstWhere((v) => v.value == value, orElse: () => romaji);

  String localize(AppLocalizations l10n) => switch (this) {
    romaji => l10n.settingsMediaTitleLanguageRomaji,
    english => l10n.settingsMediaTitleLanguageEnglish,
    native => l10n.settingsMediaTitleLanguageNative,
  };
}

enum PersonNaming {
  romajiWestern('ROMAJI_WESTERN'),
  romaji('ROMAJI'),
  native('NATIVE');

  const PersonNaming(this.value);

  final String value;

  static PersonNaming from(String? value) =>
      PersonNaming.values.firstWhere((v) => v.value == value, orElse: () => romajiWestern);

  String localize(AppLocalizations l10n) => switch (this) {
    romajiWestern => l10n.settingsMediaPersonNamingRomajiWestern,
    romaji => l10n.settingsMediaPersonNamingRomaji,
    native => l10n.settingsMediaPersonNamingNative,
  };
}
