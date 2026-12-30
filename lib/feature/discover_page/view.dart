import 'package:go_router/go_router.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/feature/character/character_item_grid.dart';
import 'package:otraku/feature/discover_page/filter/provider.dart';
import 'package:otraku/feature/discover_page/filter/view.dart';
import 'package:otraku/feature/discover_page/widgets/media_grid.dart';
import 'package:otraku/feature/discover_page/widgets/media_simple_grid.dart';
import 'package:otraku/feature/discover_page/model.dart';
import 'package:otraku/feature/discover_page/provider.dart';
import 'package:otraku/feature/discover_page/widgets/recommendations_grid.dart';
import 'package:otraku/feature/review_page/filter/view.dart';
import 'package:otraku/feature/staff/staff_item_grid.dart';
import 'package:otraku/feature/studio/studio_item_grid.dart';
import 'package:otraku/feature/user_page/widgets/item_grid.dart';
import 'package:otraku/feature/review_page/widgets/item_grid.dart';
import 'package:otraku/feature/persistence/provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/debounce.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/input/pill_selector.dart';
import 'package:otraku/widget/input/search_field.dart';
import 'package:otraku/widget/paged_view.dart';
import 'package:otraku/widget/sheets.dart';

class DiscoverSubview extends StatefulWidget {
  const DiscoverSubview(this.scrollCtrl, this.formFactor);

  final ScrollController scrollCtrl;
  final FormFactor formFactor;

  @override
  State<DiscoverSubview> createState() => _DiscoverSubviewState();
}

class _DiscoverSubviewState extends State<DiscoverSubview> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;

    return Consumer(
      builder: (context, ref, _) {
        final provider = discoverProvider(ref.watch(viewerIdProvider));
        final options = ref.watch(persistenceProvider.select((s) => s.options));
        final type = ref.watch(discoverFilterProvider.select((s) => s.type));
        final onRefresh = (invalidate) => invalidate(provider);

        final content = switch (type) {
          .anime => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverAnimeItems).pages),
            ),
            onData: (data) => options.discoverItemView == .simple
                ? DiscoverMediaSimpleGrid(data.items, highContrast: options.highContrast)
                : DiscoverMediaGrid(data.items, highContrast: options.highContrast),
          ),
          .manga => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverMangaItems).pages),
            ),
            onData: (data) => options.discoverItemView == .simple
                ? DiscoverMediaSimpleGrid(data.items, highContrast: options.highContrast)
                : DiscoverMediaGrid(data.items, highContrast: options.highContrast),
          ),
          .character => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverCharacterItems).pages),
            ),
            onData: (data) => CharacterItemGrid(data.items, highContrast: options.highContrast),
          ),
          .staff => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverStaffItems).pages),
            ),
            onData: (data) => StaffItemGrid(data.items, highContrast: options.highContrast),
          ),
          .studio => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverStudioItems).pages),
            ),
            onData: (data) => StudioItemGrid(data.items, highContrast: options.highContrast),
          ),
          .user => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverUserItems).pages),
            ),
            onData: (data) => UserItemGrid(data.items, highContrast: options.highContrast),
          ),
          .review => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverReviewItems).pages),
            ),
            onData: (data) => ReviewGrid(data.items, options.highContrast),
          ),
          .recommendation => PagedView(
            scrollCtrl: widget.scrollCtrl,
            onRefresh: onRefresh,
            provider: provider.select(
              (s) => s.whenData((data) => (data as DiscoverRecommendationItems).pages),
            ),
            onData: (data) => DiscoverRecommendationsGrid(
              data.items,
              onRate: (mediaId, recommendedMediaId, rating) => ref
                  .read(provider.notifier)
                  .rateRecommendation(mediaId, recommendedMediaId, rating),
              highContrast: options.highContrast,
            ),
          ),
        };

        if (widget.formFactor == .phone) return content;

        return Row(
          children: [
            PillSelector(
              selected: type.index,
              maxWidth: 180,
              items: DiscoverType.values.map((v) => Text(v.localize(l10n))).toList(),
              onTap: (i) => ref
                  .read(discoverFilterProvider.notifier)
                  .update((s) => s.copyWith(type: DiscoverType.values[i])),
            ),
            Expanded(child: content),
          ],
        );
      },
    );
  }
}

class DiscoverTopBarTrailingContent extends StatelessWidget {
  const DiscoverTopBarTrailingContent(this.focusNode);

  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Consumer(
      builder: (context, ref, _) {
        final filter = ref.watch(discoverFilterProvider);
        final highContrast = ref.watch(persistenceProvider.select((s) => s.options.highContrast));

        late final filterIcon = IconButton(
          tooltip: l10n.filter,
          icon: const Icon(Ionicons.funnel_outline),
          onPressed: () => showSheet(
            context,
            DiscoverMediaFilterView(
              ofAnime: filter.type == .anime,
              filter: filter.mediaFilter,
              onChanged: (mediaFilter) => ref
                  .read(discoverFilterProvider.notifier)
                  .update((s) => s.copyWith(mediaFilter: mediaFilter)),
            ),
          ),
        );

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: switch (filter.type) {
                  .review => Text(
                    l10n.reviews,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: TextTheme.of(context).bodyMedium,
                  ),
                  .recommendation => Text(
                    l10n.recommendations,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: TextTheme.of(context).bodyMedium,
                  ),
                  _ => SearchField(
                    debounce: Debounce(),
                    focusNode: focusNode,
                    hint: filter.type.localize(l10n),
                    value: filter.search,
                    onChanged: (search) => ref
                        .read(discoverFilterProvider.notifier)
                        .update((s) => s.copyWith(search: search)),
                  ),
                },
              ),
              if (filter.type == .anime)
                IconButton(
                  tooltip: l10n.calendar,
                  icon: const Icon(Ionicons.calendar_outline),
                  onPressed: () => context.push(Routes.calendar),
                ),
              switch (filter.type) {
                .anime || .manga =>
                  filter.mediaFilter.isActive
                      ? Badge(
                          smallSize: 10,
                          alignment: .topLeft,
                          backgroundColor: ColorScheme.of(context).primary,
                          child: filterIcon,
                        )
                      : filterIcon,
                .character || .staff => _BirthdayFilter(ref),
                .review => IconButton(
                  tooltip: l10n.filter,
                  icon: const Icon(Ionicons.funnel_outline),
                  onPressed: () => showReviewsFilterSheet(
                    context: context,
                    filter: filter.reviewsFilter,
                    highContrast: highContrast,
                    onDone: (filter) {
                      final discoverFilter = ref.read(discoverFilterProvider);
                      if (filter != discoverFilter.reviewsFilter) {
                        ref
                            .read(discoverFilterProvider.notifier)
                            .update((s) => s.copyWith(reviewsFilter: filter));
                      }
                    },
                  ),
                ),
                .recommendation => IconButton(
                  tooltip: l10n.filter,
                  icon: const Icon(Ionicons.funnel_outline),
                  onPressed: () => showRecommendationsFilterSheet(
                    context: context,
                    filter: filter.recommendationsFilter,
                    highContrast: highContrast,
                    onDone: (filter) {
                      final discoverFilter = ref.read(discoverFilterProvider);
                      if (filter != discoverFilter.recommendationsFilter) {
                        ref
                            .read(discoverFilterProvider.notifier)
                            .update((s) => s.copyWith(recommendationsFilter: filter));
                      }
                    },
                  ),
                ),
                _ => const SizedBox(width: Theming.offset),
              },
            ],
          ),
        );
      },
    );
  }
}

class _BirthdayFilter extends StatelessWidget {
  const _BirthdayFilter(this.ref);

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasBirthday = ref.watch(discoverFilterProvider.select((s) => s.hasBirthday));

    final icon = IconButton(
      tooltip: hasBirthday ? l10n.filterShowAll : l10n.filterShowBirthdayPeople,
      icon: const Icon(Icons.cake_outlined),
      onPressed: () => ref
          .read(discoverFilterProvider.notifier)
          .update((s) => s.copyWith(hasBirthday: !hasBirthday)),
    );

    return hasBirthday
        ? Badge(
            smallSize: 10,
            alignment: .topLeft,
            backgroundColor: ColorScheme.of(context).primary,
            child: icon,
          )
        : icon;
  }
}
