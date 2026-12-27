import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:otraku/extension/card_extension.dart';
import 'package:otraku/extension/snack_bar_extension.dart';
import 'package:otraku/feature/follows/follows_model.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/cached_image.dart';

class FollowRequestList extends StatefulWidget {
  const FollowRequestList(this.items, {required this.highContrast, required this.answer});

  final List<FollowRequest> items;
  final bool highContrast;
  final Future<Object?> Function(int userId, {required bool approve}) answer;

  @override
  State<FollowRequestList> createState() => _FollowRequestListState();
}

class _FollowRequestListState extends State<FollowRequestList> {
  /// Users, whose requests are currently being answered.
  final _loadingIds = <int>{};

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: widget.items.length,
      itemBuilder: (context, i) {
        final item = widget.items[i];

        return _Tile(
          item,
          highContrast: widget.highContrast,
          answer: _loadingIds.contains(item.user.id)
              ? null
              : ({required approve}) => _answer(item.user.id, approve: approve),
        );
      },
    );
  }

  void _answer(int userId, {required bool approve}) async {
    setState(() => _loadingIds.add(userId));

    final err = await widget.answer(userId, approve: approve);

    if (!mounted) return;
    setState(() => _loadingIds.remove(userId));
    if (err != null) SnackBarExtension.show(context, err.toString());
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.item, {required this.highContrast, required this.answer});

  final FollowRequest item;
  final bool highContrast;

  /// If `null`, the buttons are disabled.
  final void Function({required bool approve})? answer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = item.user;

    return Padding(
      padding: const .only(bottom: Theming.offset),
      child: CardExtension.highContrast(highContrast)(
        child: Padding(
          padding: Theming.paddingAll,
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: Theming.offset,
            children: [
              Row(
                spacing: Theming.offset,
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: .opaque,
                      onTap: () => context.push(Routes.user(user.id, user.imageUrl)),
                      child: Row(
                        spacing: Theming.offset,
                        children: [
                          Hero(
                            tag: user.id,
                            child: ClipRRect(
                              borderRadius: Theming.borderRadiusSmall,
                              child: CachedImage(user.imageUrl, height: 50, width: 50),
                            ),
                          ),
                          Expanded(child: Text(user.name, overflow: .ellipsis, maxLines: 2)),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.actionDecline,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: answer == null ? null : () => answer!(approve: false),
                  ),
                  IconButton.filledTonal(
                    tooltip: l10n.actionApprove,
                    icon: const Icon(Icons.check_rounded),
                    onPressed: answer == null ? null : () => answer!(approve: true),
                  ),
                ],
              ),
              if (item.note.isNotEmpty) Text(item.note),
            ],
          ),
        ),
      ),
    );
  }
}
