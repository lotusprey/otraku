import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/extension/build_context_extension.dart';
import 'package:otraku/extension/card_extension.dart';
import 'package:otraku/feature/auth/widgets/login_instructions.dart';
import 'package:otraku/feature/viewer/persistence_provider.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/extension/snack_bar_extension.dart';
import 'package:otraku/widget/layout/adaptive_scaffold.dart';
import 'package:otraku/feature/user/user_model.dart';
import 'package:otraku/feature/user/user_providers.dart';
import 'package:otraku/feature/user/user_header.dart';
import 'package:otraku/widget/html_content.dart';
import 'package:otraku/widget/layout/constrained_view.dart';
import 'package:otraku/widget/loaders.dart';

class UserView extends StatelessWidget {
  const UserView(this.tag, this.avatarUrl);

  final UserTag tag;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) => AdaptiveScaffold(child: _UserView(tag, avatarUrl));
}

/// The home page has app bars,
/// but the one on the user tab should be transparent
/// and the padding should be removed.
class UserHomeView extends StatelessWidget {
  const UserHomeView(
    this.tag,
    this.avatarUrl, {
    this.homeScrollCtrl,
    required this.removableTopPadding,
  });

  final UserTag? tag;
  final String? avatarUrl;
  final ScrollController? homeScrollCtrl;
  final double removableTopPadding;

  @override
  Widget build(BuildContext context) {
    final body = tag != null
        ? _UserView(tag!, avatarUrl, homeScrollCtrl)
        : CustomScrollView(
            controller: homeScrollCtrl,
            physics: Theming.bouncyPhysics,
            slivers: [
              UserHeader(
                id: null,
                user: null,
                isViewer: true,
                imageUrl: null,
                toggleFollow: ([_]) async => null,
                cancelFollowRequest: () async => null,
              ),
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(padding: Theming.paddingAll, child: LoginInstructions()),
                ),
              ),
              const SliverFooter(),
            ],
          );

    final mediaQuery = MediaQuery.of(context);
    return MediaQuery(
      data: mediaQuery.copyWith(
        padding: mediaQuery.padding.copyWith(top: mediaQuery.padding.top - removableTopPadding),
      ),
      child: body,
    );
  }
}

class _UserView extends StatelessWidget {
  const _UserView(this.tag, this.avatarUrl, [this.scrollCtrl]);

  final UserTag tag;
  final String? avatarUrl;
  final ScrollController? scrollCtrl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Consumer(
      builder: (context, ref, _) {
        final persistence = ref.watch(persistenceProvider);
        final highContrast = persistence.options.highContrast;
        final viewer = persistence.accountGroup.account;

        final isViewer =
            viewer != null && (tag.id != null ? tag.id == viewer.id : tag.name == viewer.name);

        ref.listen<AsyncValue<User>>(
          userProvider(tag),
          (_, s) => s.whenOrNull(
            data: (data) {
              if (!isViewer) return;

              ref.read(persistenceProvider.notifier).refreshViewerDetails(data.name, data.imageUrl);
            },
            error: (error, _) => SnackBarExtension.show(context, error.toString()),
          ),
        );

        final user = ref.watch(userProvider(tag));

        final header = UserHeader(
          id: tag.id,
          user: user.value,
          isViewer: isViewer,
          imageUrl: avatarUrl ?? user.value?.imageUrl,
          toggleFollow: ([note]) => ref.read(userProvider(tag).notifier).toggleFollow(note),
          cancelFollowRequest: () => ref.read(userProvider(tag).notifier).cancelFollowRequest(),
        );

        final mediaQuery = MediaQuery.of(context);

        final refreshControl = MediaQuery(
          data: mediaQuery.copyWith(padding: mediaQuery.padding.copyWith(top: 0)),
          child: SliverRefreshControl(onRefresh: () => ref.invalidate(userProvider(tag))),
        );

        return user.unwrapPrevious().when(
          error: (err, _) => CustomScrollView(
            physics: Theming.bouncyPhysics,
            slivers: [
              header,
              refreshControl,
              SliverFillRemaining(
                child: Center(child: Text(l10n.errorFailedLoading(err.toString()))),
              ),
            ],
          ),
          loading: () => CustomScrollView(
            slivers: [
              header,
              const SliverFillRemaining(child: Center(child: Loader())),
            ],
          ),
          data: (data) => SelectionArea(
            child: CustomScrollView(
              controller: scrollCtrl,
              physics: Theming.bouncyPhysics,
              slivers: [
                header,
                refreshControl,
                if (data.isLocked)
                  const _LockedMessage()
                else
                  _ButtonRow(data.id, isViewer, highContrast),
                if (data.description.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: Theming.offset)),
                  SliverConstrainedView(
                    sliver: HtmlContent(data.description, renderMode: .sliverList),
                  ),
                ],
                const SliverFooter(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LockedMessage extends StatelessWidget {
  const _LockedMessage();

  @override
  Widget build(BuildContext context) => SliverConstrainedView(
    sliver: SliverToBoxAdapter(
      child: Padding(
        padding: Theming.paddingAll,
        child: Column(
          spacing: Theming.offset,
          children: [
            const Icon(Ionicons.lock_closed_outline),
            Text(AppLocalizations.of(context)!.userLocked, textAlign: .center),
          ],
        ),
      ),
    ),
  );
}

class _ButtonRow extends StatelessWidget {
  const _ButtonRow(this.userId, this.isViewer, this.highContrast);

  final int userId;
  final bool isViewer;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final buttonHeight =
        Theming.iconBig +
        context.lineHeight(TextTheme.of(context).bodyMedium!) +
        Theming.offset * 2.5;

    final buttons = [
      _Button(
        label: l10n.mediaTypeAnime,
        icon: Ionicons.film,
        highContrast: highContrast,
        onTap: () => isViewer
            ? context.go(Routes.home(.anime))
            : context.push(Routes.animeCollection(userId)),
      ),
      _Button(
        label: l10n.mediaTypeManga,
        icon: Ionicons.book,
        highContrast: highContrast,
        onTap: () => isViewer
            ? context.go(Routes.home(.manga))
            : context.push(Routes.mangaCollection(userId)),
      ),
      _Button(
        label: l10n.social,
        icon: Ionicons.chatbubbles,
        highContrast: highContrast,
        onTap: () => context.push(Routes.social(userId)),
      ),
      _Button(
        label: l10n.follows,
        icon: Ionicons.people_circle,
        highContrast: highContrast,
        onTap: () => context.push(Routes.follows(userId)),
      ),
      _Button(
        label: l10n.favorites,
        icon: Icons.favorite,
        highContrast: highContrast,
        onTap: () => context.push(Routes.favorites(userId)),
      ),
      _Button(
        label: l10n.statistics,
        icon: Ionicons.stats_chart,
        highContrast: highContrast,
        onTap: () => context.push(Routes.statistics(userId)),
      ),
      _Button(
        label: l10n.reviews,
        icon: Icons.rate_review,
        highContrast: highContrast,
        onTap: () => context.push(Routes.reviews(userId)),
      ),
    ];

    return SliverConstrainedView(
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: Theming.offset,
          crossAxisSpacing: Theming.offset,
          mainAxisExtent: buttonHeight,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) => buttons[i],
          childCount: buttons.length,
        ),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.icon,
    required this.highContrast,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool highContrast;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    return CardExtension.highContrast(highContrast)(
      child: InkWell(
        onTap: onTap,
        borderRadius: Theming.borderRadiusSmall,
        child: Padding(
          padding: Theming.paddingAll,
          child: Column(mainAxisAlignment: .spaceBetween, children: [Icon(icon), Text(label)]),
        ),
      ),
    );
  }
}
