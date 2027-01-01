import 'package:material_ui/material_ui.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/extension/build_context_extension.dart';
import 'package:otraku/extension/card_extension.dart';
import 'package:otraku/feature/collection/collection_models.dart';
import 'package:otraku/feature/edit/view.dart';
import 'package:otraku/feature/media/media_models.dart';
import 'package:otraku/feature/media/media_route_tile.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/extension/snack_bar_extension.dart';
import 'package:otraku/widget/cached_image.dart';
import 'package:otraku/util/debounce.dart';
import 'package:otraku/widget/dialogs.dart';
import 'package:otraku/widget/grid/sliver_grid_delegates.dart';
import 'package:otraku/widget/input/score_label.dart';
import 'package:otraku/widget/sheets.dart';

class CollectionGrid extends StatelessWidget {
  const CollectionGrid({
    required this.items,
    required this.scoreFormat,
    required this.onProgressUpdated,
    required this.highContrast,
  });

  final List<Entry> items;
  final ScoreFormat scoreFormat;
  final Future<String?> Function(Entry, bool)? onProgressUpdated;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final lineHeight = context.lineHeight(TextTheme.of(context).bodyMedium!);
    final extraHeight = lineHeight * 2 + 38;

    return SliverGrid(
      gridDelegate: SliverGridDelegateWithMinWidthAndExtraHeight(
        minWidth: 100,
        extraHeight: extraHeight,
        rawHWRatio: Theming.coverHtoWRatio,
      ),
      delegate: SliverChildBuilderDelegate(
        childCount: items.length,
        (context, i) => CardExtension.highContrast(highContrast)(
          child: MediaRouteTile(
            id: items[i].mediaId,
            imageUrl: items[i].imageUrl,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Theming.radiusSmall),
                    child: Stack(
                      fit: .expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: ColorScheme.of(context).surfaceContainerHighest,
                          ),
                          child: CachedImage(items[i].imageUrl),
                        ),
                        if (items[i].score > 0)
                          Positioned(
                            right: 5,
                            bottom: 5,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: ColorScheme.of(context).surfaceContainerLow,
                                borderRadius: Theming.borderRadiusSmall,
                              ),
                              child: Padding(
                                padding: const .symmetric(horizontal: 6, vertical: 2),
                                child: ScoreLabel(items[i].score, scoreFormat),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  height: lineHeight * 2 + 8,
                  child: Padding(
                    padding: const .only(left: 5, right: 5, top: 5, bottom: 3),
                    child: Text(items[i].titles[0], overflow: .ellipsis, maxLines: 2),
                  ),
                ),
                _IncrementButton(items[i], onProgressUpdated),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IncrementButton extends StatefulWidget {
  const _IncrementButton(this.item, this.onProgressUpdated);

  final Entry item;
  final Future<String?> Function(Entry, bool)? onProgressUpdated;

  @override
  State<_IncrementButton> createState() => _IncrementButtonState();
}

class _IncrementButtonState extends State<_IncrementButton> {
  final _debounce = Debounce();
  int? _lastProgress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final item = widget.item;

    if (item.progress == item.progressMax) {
      return Tooltip(
        message: l10n.entryProgress,
        child: SizedBox(
          height: 30,
          child: Center(
            child: Text(item.progress.toString(), style: TextTheme.of(context).labelSmall),
          ),
        ),
      );
    }

    final foregroundColor = item.nextEpisode != null && item.progress + 1 < item.nextEpisode!
        ? ColorScheme.of(context).error
        : null;

    if (widget.onProgressUpdated == null) {
      return Tooltip(
        message: l10n.entryProgress,
        child: SizedBox(
          height: 30,
          child: Center(
            child: Text(
              '${item.progress}/${item.progressMax ?? "?"}',
              style: TextTheme.of(context).labelSmall?.copyWith(color: foregroundColor),
            ),
          ),
        ),
      );
    }

    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 30),
        padding: const .symmetric(horizontal: 5),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: foregroundColor,
        iconColor: foregroundColor,
      ),
      onPressed: () {
        _debounce.cancel();

        if (item.progressMax != null && item.progress >= item.progressMax! - 1) {
          _resetProgress();

          showSheet(context, EditView((id: item.mediaId, setComplete: true)));
          return;
        }

        _lastProgress ??= item.progress;
        setState(() => item.progress++);

        _debounce.run(() => _update(l10n));
      },
      child: Tooltip(
        message: l10n.entryProgressIncrement,
        child: Row(
          mainAxisAlignment: .center,
          children: [
            Text(
              '${item.progress}/${item.progressMax ?? "?"}',
              style: const TextStyle(fontSize: Theming.fontSmall),
            ),
            const SizedBox(width: 3),
            const Icon(Ionicons.add_outline, size: Theming.iconSmall),
          ],
        ),
      ),
    );
  }

  void _update(AppLocalizations l10n) async {
    final item = widget.item;
    var updateStatus = false;

    if (_lastProgress == 0 &&
        (item.listStatus == .planning ||
            item.listStatus == .paused ||
            item.listStatus == .dropped)) {
      await ConfirmationDialog.show(
        context,
        title: l10n.entryProgressUpdateStatusQuestion,
        primaryAction: l10n.actionYes,
        secondaryAction: l10n.actionNo,
        onConfirm: () => updateStatus = true,
      );
    }

    final err = await widget.onProgressUpdated!(item, updateStatus);
    if (err == null) {
      _lastProgress = null;
      return;
    }

    _resetProgress();
    if (mounted) {
      SnackBarExtension.show(context, l10n.errorFailedUpdating(err.toString()));
    }
  }

  void _resetProgress() {
    if (_lastProgress == null) return;

    setState(() => widget.item.progress = _lastProgress!);
    _lastProgress = null;
  }
}
