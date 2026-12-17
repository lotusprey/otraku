import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/extension/scroll_controller_extension.dart';
import 'package:otraku/feature/activity/activities_model.dart';
import 'package:otraku/feature/activity/activities_provider.dart';
import 'package:otraku/feature/activity/activities_view.dart';
import 'package:otraku/feature/collection/collection_entries_provider.dart';
import 'package:otraku/feature/collection/collection_floating_action.dart';
import 'package:otraku/feature/collection/collection_models.dart';
import 'package:otraku/feature/collection/collection_top_bar.dart';
import 'package:otraku/feature/discover/discover_floating_action.dart';
import 'package:otraku/feature/discover/discover_provider.dart';
import 'package:otraku/feature/discover/discover_top_bar.dart';
import 'package:otraku/feature/feed/feed_floating_action.dart';
import 'package:otraku/feature/feed/feed_top_bar.dart';
import 'package:otraku/feature/home/home_model.dart';
import 'package:otraku/feature/home/home_provider.dart';
import 'package:otraku/feature/settings/settings_provider.dart';
import 'package:otraku/feature/tag/tag_provider.dart';
import 'package:otraku/feature/user/user_providers.dart';
import 'package:otraku/feature/user/user_view.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/paged_controller.dart';
import 'package:otraku/feature/discover/discover_view.dart';
import 'package:otraku/feature/collection/collection_view.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/layout/adaptive_scaffold.dart';
import 'package:otraku/widget/layout/hiding_floating_action_button.dart';
import 'package:otraku/widget/layout/top_bar.dart';

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key, this.tab});

  final HomeTab? tab;

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> with SingleTickerProviderStateMixin {
  final _animeFocusNode = FocusNode();
  final _mangaFocusNode = FocusNode();
  final _discoverFocusNode = FocusNode();

  final _animeScrollCtrl = ScrollController();
  final _mangaScrollCtrl = ScrollController();
  late final _feedScrollCtrl = PagedController(
    loadMore: () => ref.read(activitiesProvider(HomeActivitiesTag.instance).notifier).fetch(),
  );
  late final _discoverScrollCtrl = PagedController(
    loadMore: () => ref.read(discoverProvider(ref.read(viewerIdProvider)).notifier).fetch(),
  );

  late final _tabCtrl = TabController(length: HomeTab.values.length, vsync: this);
  late int _visualIndex = _tabCtrl.index;
  var _isWrapping = false;

  @override
  void initState() {
    super.initState();
    final persistence = ref.read(persistenceProvider);

    _tabCtrl.index = persistence.options.homeTab.index;
    if (widget.tab != null) _tabCtrl.index = widget.tab!.index;

    _tabCtrl.addListener(
      () => WidgetsBinding.instance.addPostFrameCallback((_) {
        final tab = HomeTab.values[_tabCtrl.index];
        if (tab != .anime) _animeFocusNode.unfocus();
        if (tab != .manga) _mangaFocusNode.unfocus();
        if (tab != .discover) _discoverFocusNode.unfocus();
        context.go(Routes.home(tab));
      }),
    );

    _tabCtrl.animation?.addListener(() {
      final i = _tabCtrl.animation!.value.round();
      if (i != _visualIndex) setState(() => _visualIndex = i);
    });
  }

  @override
  void didUpdateWidget(covariant HomeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tab != null) _tabCtrl.index = widget.tab!.index;
  }

  @override
  void dispose() {
    _animeFocusNode.dispose();
    _mangaFocusNode.dispose();
    _discoverFocusNode.dispose();

    _animeScrollCtrl.dispose();
    _mangaScrollCtrl.dispose();
    _feedScrollCtrl.dispose();
    _discoverScrollCtrl.dispose();

    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ref.watch(settingsProvider.select((_) => null));
    ref.watch(tagsProvider.select((_) => null));

    UserTag? userTag;
    CollectionTag? animeCollectionTag;
    CollectionTag? mangaCollectionTag;

    final viewerId = ref.watch(viewerIdProvider);
    if (viewerId != null) {
      userTag = idUserTag(viewerId);
      animeCollectionTag = (userId: viewerId, ofAnime: true);
      mangaCollectionTag = (userId: viewerId, ofAnime: false);

      ref.watch(userProvider(userTag).select((_) => null));
      ref.watch(collectionEntriesProvider(animeCollectionTag).select((_) => null));
      ref.watch(collectionEntriesProvider(mangaCollectionTag).select((_) => null));
    }

    final home = ref.watch(homeProvider);
    final primaryScrollCtrl = PrimaryScrollController.of(context);
    final formFactor = Theming.of(context).formFactor;

    final topBar = TopBarAnimatedSwitcher(switch (_visualIndex) {
      0 => TopBar(
        key: Key('feedTopBar'),
        title: l10n.feed,
        trailing: [FeedTopBarTrailingContent()],
      ),
      1 when animeCollectionTag != null => TopBar(
        key: const Key('animeCollectionTopBar'),
        trailing: [CollectionTopBarTrailingContent(animeCollectionTag, _animeFocusNode)],
      ),
      2 when mangaCollectionTag != null => TopBar(
        key: const Key('mangaCollectionTopBar'),
        trailing: [CollectionTopBarTrailingContent(mangaCollectionTag, _mangaFocusNode)],
      ),
      3 => TopBar(
        key: const Key('discoverTobBar'),
        trailing: [DiscoverTopBarTrailingContent(_discoverFocusNode)],
      ),
      _ => const EmptyTopBar() as PreferredSizeWidget,
    });

    final navigationConfig = NavigationConfig(
      items: {
        l10n.feed: Ionicons.file_tray_outline,
        l10n.mediaTypeAnime: Ionicons.film_outline,
        l10n.mediaTypeManga: Ionicons.book_outline,
        l10n.discover: Ionicons.compass_outline,
        l10n.profile: Ionicons.person_outline,
      },
      selected: _visualIndex,
      onChanged: (i) => context.go(Routes.home(HomeTab.values[i])),
      onSame: (i) {
        final tab = HomeTab.values[i];

        switch (tab) {
          case .feed:
            _feedScrollCtrl.scrollToTop();
          case .anime:
            if (_animeScrollCtrl.position.pixels > 0) {
              _animeScrollCtrl.scrollToTop();
              return;
            }

            _toggleSearchFocus(_animeFocusNode);
          case .manga:
            if (_mangaScrollCtrl.position.pixels > 0) {
              _mangaScrollCtrl.scrollToTop();
              return;
            }

            _toggleSearchFocus(_mangaFocusNode);
          case .discover:
            if (_discoverScrollCtrl.position.pixels > 0) {
              _discoverScrollCtrl.scrollToTop();
              return;
            }

            _toggleSearchFocus(_discoverFocusNode);
            return;
          case .profile:
            if (primaryScrollCtrl.positions.last.pixels > 0) {
              primaryScrollCtrl.scrollToTop();
              return;
            }

            context.push(Routes.settings);
        }
      },
    );

    final floatingAction = switch (_visualIndex) {
      0 => HidingFloatingActionButton(
        key: const Key('feed'),
        scrollCtrl: _feedScrollCtrl,
        child: FeedFloatingAction(ref),
      ),
      1 =>
        (formFactor == .phone || !home.didExpandAnimeCollection) && animeCollectionTag != null
            ? HidingFloatingActionButton(
                key: const Key('anime'),
                scrollCtrl: _animeScrollCtrl,
                child: CollectionFloatingAction(animeCollectionTag),
              )
            : null,
      2 =>
        (formFactor == .phone || !home.didExpandMangaCollection) && mangaCollectionTag != null
            ? HidingFloatingActionButton(
                key: const Key('manga'),
                scrollCtrl: _mangaScrollCtrl,
                child: CollectionFloatingAction(mangaCollectionTag),
              )
            : null,
      3 =>
        formFactor == .phone
            ? HidingFloatingActionButton(
                key: const Key('discover'),
                scrollCtrl: _discoverScrollCtrl,
                child: const DiscoverFloatingAction(),
              )
            : null,
      _ => null,
    };

    final loopHomeTabs = ref.watch(persistenceProvider.select((s) => s.options.loopHomeTabs));

    final child = NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (!loopHomeTabs || _isWrapping || _tabCtrl.indexIsChanging) return false;
        if (notification.depth != 0 || notification.metrics.axis != Axis.horizontal) return false;

        final lastIndex = HomeTab.values.length - 1;
        int? targetIndex;

        // Android (ClampingScrollPhysics)
        if (notification is OverscrollNotification && notification.dragDetails != null) {
          if (_tabCtrl.index == 0 && notification.overscroll < 0) {
            targetIndex = lastIndex;
          } else if (_tabCtrl.index == lastIndex && notification.overscroll > 0) {
            targetIndex = 0;
          }
        }
        // iOS / macOS (BouncingScrollPhysics)
        else if (notification is ScrollUpdateNotification && notification.dragDetails != null) {
          final metrics = notification.metrics;
          if (_tabCtrl.index == 0 && metrics.pixels < metrics.minScrollExtent - 20) {
            targetIndex = lastIndex;
          } else if (_tabCtrl.index == lastIndex && metrics.pixels > metrics.maxScrollExtent + 20) {
            targetIndex = 0;
          }
        }

        if (targetIndex != null) {
          _isWrapping = true;
          _tabCtrl.animateTo(targetIndex);
          Future.delayed(kTabScrollDuration, () {
            if (mounted) _isWrapping = false;
          });
          return true;
        }

        return false;
      },
      child: TabBarView(
        controller: _tabCtrl,
        children: [
          ActivitiesSubView(HomeActivitiesTag.instance, _feedScrollCtrl),
          CollectionSubview(
            scrollCtrl: _animeScrollCtrl,
            tag: animeCollectionTag,
            formFactor: formFactor,
            key: Key(true.toString()),
          ),
          CollectionSubview(
            scrollCtrl: _mangaScrollCtrl,
            tag: mangaCollectionTag,
            formFactor: formFactor,
            key: Key(false.toString()),
          ),
          DiscoverSubview(_discoverScrollCtrl, formFactor),
          UserHomeView(
            userTag,
            null,
            homeScrollCtrl: primaryScrollCtrl,
            removableTopPadding: topBar.preferredSize.height,
          ),
        ],
      ),
    );

    return AdaptiveScaffold(
      topBar: topBar,
      floatingAction: floatingAction,
      navigationConfig: navigationConfig,
      child: child,
    );
  }

  void _toggleSearchFocus(FocusNode node) => node.hasFocus ? node.unfocus() : node.requestFocus();
}
