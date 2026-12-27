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
    animeCustomLists: _nonNullElements(map['mediaListOptions']?['animeList']?['customLists']),
    mangaCustomLists: _nonNullElements(map['mediaListOptions']?['mangaList']?['customLists']),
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
    animeCustomLists: const [],
    mangaCustomLists: const [],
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
  final List<String> animeCustomLists;
  final List<String> mangaCustomLists;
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
    animeCustomLists: [...animeCustomLists],
    mangaCustomLists: [...mangaCustomLists],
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
    'animeCustomLists': animeCustomLists,
    'mangaCustomLists': mangaCustomLists,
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
