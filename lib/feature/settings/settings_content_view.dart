import 'package:material_ui/material_ui.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/dialogs.dart';
import 'package:otraku/widget/input/stateful_tiles.dart';
import 'package:otraku/widget/input/chip_selector.dart';
import 'package:otraku/feature/media/media_models.dart';
import 'package:otraku/feature/settings/settings_model.dart';
import 'package:otraku/widget/sheets.dart';

class SettingsContentSubview extends StatelessWidget {
  const SettingsContentSubview(this.scrollCtrl, this.settings, this.highContrast);

  final ScrollController scrollCtrl;
  final Settings settings;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final listPadding = MediaQuery.paddingOf(context);
    const tilePadding = EdgeInsets.only(
      bottom: Theming.offset,
      left: Theming.offset,
      right: Theming.offset,
    );

    final sheetInitialHeight = MediaQuery.sizeOf(context).height;

    return ListView(
      controller: scrollCtrl,
      padding: .only(
        top: listPadding.top + Theming.offset,
        bottom: listPadding.bottom + Theming.offset,
      ),
      children: [
        ExpansionTile(
          title: Text(l10n.media),
          initiallyExpanded: true,
          children: [
            Padding(
              padding: tilePadding,
              child: ChipSelector.ensureSelected(
                title: l10n.settingsMediaTitleLanguage,
                items: TitleLanguage.values.map((v) => (v.localize(l10n), v)).toList(),
                value: settings.titleLanguage,
                onChanged: (v) => settings.titleLanguage = v,
                highContrast: highContrast,
              ),
            ),
            Padding(
              padding: tilePadding,
              child: ChipSelector.ensureSelected(
                title: l10n.settingsMediaPersonNaming,
                items: PersonNaming.values.map((v) => (v.localize(l10n), v)).toList(),
                value: settings.personNaming,
                onChanged: (v) => settings.personNaming = v,
                highContrast: highContrast,
              ),
            ),
            Padding(
              padding: tilePadding,
              child: ChipSelector.ensureSelected(
                title: l10n.settingsMediaActivityMergeTime,
                items:
                    (const [0, 30, 60, 120, 180, 360, 720, 1440, 2880, 4320, 10080, 20160, 29160])
                        .map(
                          (mins) => (
                            switch (mins) {
                              0 => l10n.settingsMediaActivityMergeTimeNever,
                              < 60 => l10n.settingsMediaActivityMergeTimeMinutes(mins),
                              < 1440 => l10n.settingsMediaActivityMergeTimeHours(mins ~/ 60),
                              < 10080 => l10n.settingsMediaActivityMergeTimeDays(mins ~/ 1440),
                              < 29160 => l10n.settingsMediaActivityMergeTimeWeeks(mins ~/ 10080),
                              _ => l10n.settingsMediaActivityMergeTimeAlways,
                            },
                            mins,
                          ),
                        )
                        .toList(),
                value: settings.activityMergeTime,
                onChanged: (v) => settings.activityMergeTime = v,
                highContrast: highContrast,
              ),
            ),
            StatefulSwitchListTile(
              title: Text(l10n.settingsMediaAiringAnimeNotifications),
              value: settings.airingNotifications,
              onChanged: (val) => settings.airingNotifications = val,
            ),
            _AdultContentTiles(settings),
          ],
        ),
        ExpansionTile(
          title: Text(l10n.list),
          initiallyExpanded: true,
          children: [
            Padding(
              padding: tilePadding,
              child: ChipSelector.ensureSelected(
                title: l10n.settingsListsScoringSystem,
                items: ScoreFormat.values.map((v) => (v.localize(l10n), v)).toList(),
                value: settings.scoreFormat,
                onChanged: (v) => settings.scoreFormat = v,
                highContrast: highContrast,
              ),
            ),
            Padding(
              padding: tilePadding,
              child: ChipSelector.ensureSelected(
                title: l10n.settingsListsDefaultSiteSort,
                items: EntrySort.rowOrders.map((v) => (v.localize(l10n), v)).toList(),
                value: settings.defaultSort,
                onChanged: (v) => settings.defaultSort = v,
                highContrast: highContrast,
              ),
            ),
            StatefulCheckboxListTile(
              title: Text(l10n.settingsListsSplitAnime),
              value: settings.splitCompletedAnime,
              onChanged: (val) => settings.splitCompletedAnime = val!,
            ),
            ListTile(
              title: Text(
                l10n.settingsListsCustomListsAnime(settings.animeCustomLists.names.length),
              ),
              leading: const Icon(Ionicons.film_outline),
              onTap: () => showSheet(
                context,
                SimpleSheet(
                  initialHeight: sheetInitialHeight,
                  builder: (context, scrollCtrl) => _ListManagement(
                    title: l10n.settingsListsCustomListsAnime(
                      settings.animeCustomLists.names.length,
                    ),
                    label: l10n.settingsListsCustomListsAnime(1),
                    items: () => settings.animeCustomLists.names,
                    onAdded: settings.animeCustomLists.add,
                    onRenamed: settings.animeCustomLists.rename,
                    onRemoved: settings.animeCustomLists.remove,
                    scrollCtrl: scrollCtrl,
                  ),
                ),
              ),
            ),
            StatefulCheckboxListTile(
              title: Text(l10n.settingsListsSplitManga),
              value: settings.splitCompletedManga,
              onChanged: (val) => settings.splitCompletedManga = val!,
            ),
            ListTile(
              title: Text(
                l10n.settingsListsCustomListsManga(settings.mangaCustomLists.names.length),
              ),
              leading: const Icon(Ionicons.book_outline),
              onTap: () => showSheet(
                context,
                SimpleSheet(
                  initialHeight: sheetInitialHeight,
                  builder: (context, scrollCtrl) => _ListManagement(
                    title: l10n.settingsListsCustomListsManga(
                      settings.mangaCustomLists.names.length,
                    ),
                    label: l10n.settingsListsCustomListsManga(1),
                    items: () => settings.mangaCustomLists.names,
                    onAdded: settings.mangaCustomLists.add,
                    onRenamed: settings.mangaCustomLists.rename,
                    onRemoved: settings.mangaCustomLists.remove,
                    scrollCtrl: scrollCtrl,
                  ),
                ),
              ),
            ),
            StatefulSwitchListTile(
              title: Text(l10n.settingsListsScoringAdvanced),
              value: settings.advancedScoringEnabled,
              onChanged: (val) => settings.advancedScoringEnabled = val,
            ),
            ListTile(
              title: Text(
                l10n.settingsListsScoringAdvancedSections(settings.advancedScoreSections.length),
              ),
              leading: const Icon(Ionicons.star_half),
              onTap: () => showSheet(
                context,
                SimpleSheet(
                  initialHeight: sheetInitialHeight,
                  builder: (context, scrollCtrl) => _ListManagement(
                    title: l10n.settingsListsScoringAdvancedSections(
                      settings.advancedScoreSections.length,
                    ),
                    label: l10n.settingsListsScoringAdvancedSections(1),
                    items: () => settings.advancedScoreSections,
                    onAdded: settings.advancedScoreSections.add,
                    onRenamed: (name, newName) {
                      final sections = settings.advancedScoreSections;
                      sections[sections.indexOf(name)] = newName;
                    },
                    onRemoved: settings.advancedScoreSections.remove,
                    scrollCtrl: scrollCtrl,
                  ),
                ),
              ),
            ),
          ],
        ),
        ExpansionTile(
          title: Text(l10n.social),
          initiallyExpanded: true,
          expandedCrossAxisAlignment: .stretch,
          children: [
            for (final e in settings.disabledListActivity.entries)
              StatefulCheckboxListTile(
                title: Text(l10n.settingsSocialActivityCreation(e.key.localize(l10n, null))),
                value: !e.value,
                onChanged: (val) => settings.disabledListActivity[e.key] = !val!,
              ),
            StatefulSwitchListTile(
              title: Text(l10n.settingsSocialLimitMessages),
              subtitle: Text(l10n.settingsSocialLimitMessagesDescription),
              value: settings.restrictMessagesToFollowing,
              onChanged: (val) => settings.restrictMessagesToFollowing = val,
            ),
          ],
        ),
      ],
    );
  }
}

class _AdultContentTiles extends StatefulWidget {
  const _AdultContentTiles(this.settings);

  final Settings settings;

  @override
  State<_AdultContentTiles> createState() => _AdultContentTilesState();
}

class _AdultContentTilesState extends State<_AdultContentTiles> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = widget.settings;
    final enabled = settings.displayAdultContent;

    return Column(
      mainAxisSize: .min,
      children: [
        StatefulSwitchListTile(
          title: Text(l10n.settingsMediaAdult),
          value: settings.displayAdultContent,
          onChanged: (val) => setState(() => settings.displayAdultContent = val),
        ),
        StatefulSwitchListTile(
          title: Text(l10n.settingsMediaAdultInSearch),
          value: settings.includeAdultContentInSearch,
          onChanged: enabled ? (val) => settings.includeAdultContentInSearch = val : null,
        ),
        StatefulSwitchListTile(
          title: Text(l10n.settingsMediaAdultInQuickSearch),
          value: settings.includeAdultContentInQuickSearch,
          onChanged: enabled ? (val) => settings.includeAdultContentInQuickSearch = val : null,
        ),
        StatefulSwitchListTile(
          title: Text(l10n.settingsMediaAdultActivities),
          value: settings.displayAdultActivities,
          onChanged: enabled ? (val) => settings.displayAdultActivities = val : null,
        ),
      ],
    );
  }
}

class _ListManagement extends StatefulWidget {
  const _ListManagement({
    required this.title,
    required this.label,
    required this.items,
    required this.onAdded,
    required this.onRenamed,
    required this.onRemoved,
    required this.scrollCtrl,
  });

  final String title;
  final String label;
  final List<String> Function() items;
  final void Function(String name) onAdded;
  final void Function(String name, String newName) onRenamed;
  final void Function(String name) onRemoved;
  final ScrollController scrollCtrl;

  @override
  State<_ListManagement> createState() => _ListManagementState();
}

class _ListManagementState extends State<_ListManagement> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = widget.items();

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const .only(top: Theming.offset),
          child: Row(
            children: [
              Padding(
                padding: const .symmetric(horizontal: Theming.offset),
                child: Text(widget.title, style: TextTheme.of(context).bodyMedium),
              ),
              const Spacer(),
              IconButton(
                tooltip: l10n.actionAdd,
                icon: const Icon(Icons.add_rounded),
                onPressed: () async {
                  final newItem = await showDialog<String?>(
                    context: context,
                    builder: (context) => TextInputDialog(
                      title: widget.label,
                      initialValue: '',
                      validator: (val) => items.contains(val) ? l10n.errorAlreadyExists : null,
                    ),
                  );

                  if (newItem != null) {
                    setState(() => widget.onAdded(newItem));
                  }
                },
              ),
            ],
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          controller: widget.scrollCtrl,
          itemCount: items.length,
          itemBuilder: (context, i) => ListTile(
            key: Key(items[i]),
            title: Text(items[i]),
            trailing: Row(
              mainAxisSize: .min,
              children: [
                IconButton(
                  tooltip: l10n.actionRemove,
                  icon: const Icon(Icons.delete_rounded),
                  onPressed: () => setState(() => widget.onRemoved(items[i])),
                ),
                IconButton(
                  tooltip: l10n.actionRename,
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () async {
                    final renamedItem = await showDialog<String?>(
                      context: context,
                      builder: (context) => TextInputDialog(
                        title: widget.label,
                        initialValue: items[i],
                        validator: (val) =>
                            items.contains(val) && val != items[i] ? l10n.errorAlreadyExists : null,
                      ),
                    );

                    if (renamedItem != null) {
                      setState(() => widget.onRenamed(items[i], renamedItem));
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
