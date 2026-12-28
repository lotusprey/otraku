import 'package:material_ui/material_ui.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/extension/snack_bar_extension.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/markdown.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/cached_image.dart';
import 'package:otraku/widget/loaders.dart';
import 'package:otraku/widget/dialogs.dart';
import 'package:otraku/widget/sheets.dart';

class HtmlContent extends StatefulWidget {
  const HtmlContent(this.text, {this.renderMode = .column});

  final String text;
  final RenderMode renderMode;

  @override
  State<HtmlContent> createState() => _HtmlContentState();
}

class _HtmlContentState extends State<HtmlContent> {
  /// The ids of inline spoilers, whose content is shown in place of their label.
  final _revealedSpoilers = <String>{};

  @override
  void didUpdateWidget(covariant HtmlContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) _revealedSpoilers.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final spoilerColor = ColorScheme.of(context).surfaceContainerHighest;
    final spoilerStyles = {'background-color': _toCssColor(spoilerColor)};

    return HtmlWidget(
      widget.text,
      renderMode: widget.renderMode,
      rebuildTriggers: [_revealedSpoilers.length, spoilerColor],
      textStyle: TextTheme.of(context).bodyMedium,
      onTapUrl: (url) {
        if (url.startsWith(spoilerScheme)) {
          setState(() => _revealedSpoilers.add(url.substring(spoilerScheme.length)));
          return true;
        }

        for (final matcher in _routeMatchers.entries) {
          final match = matcher.key.firstMatch(url)?.group(1);
          if (match != null) {
            context.push(matcher.value(match));
            return true;
          }
        }

        return SnackBarExtension.launch(context, url);
      },
      onTapImage: (metadata) {
        final source = metadata.sources.firstOrNull?.url;
        if (source != null) {
          showDialog(context: context, builder: (context) => ImageDialog(source));
        }
      },
      onLoadingBuilder: (_, _, _) => const Center(child: Loader()),
      onErrorBuilder: (_, element, err) => Center(
        child: Tooltip(
          triggerMode: .tap,
          message: l10n.errorFailedLoading(element.localName ?? '?'),
          child: const Icon(Icons.error_outline_rounded),
        ),
      ),
      customStylesBuilder: (element) {
        final spoilerId = element.attributes[spoilerAttribute];
        if (spoilerId != null) {
          return _revealedSpoilers.contains(spoilerId) ? spoilerStyles : _hiddenStyles;
        }

        final url = element.attributes['href'];
        if (url != null && url.startsWith(spoilerScheme)) {
          return _revealedSpoilers.contains(url.substring(spoilerScheme.length))
              ? _hiddenStyles
              : {...spoilerStyles, 'text-decoration': 'none'};
        }

        return switch (element.localName) {
          'br' => const {'line-height': '15px'},
          'i' || 'em' => const {'font-style': 'italic'},
          'b' || 'strong' => const {'font-weight': '500'},
          'h1' => const {'font-size': '20px', 'font-weight': '400'},
          'h2' => const {'font-size': '18px', 'font-weight': '400'},
          'h3' => const {'font-size': '17px', 'font-weight': '400'},
          'h5' => const {'font-size': '13px', 'font-weight': '400'},
          'h4' || 'h6' => const {'font-weight': '400'},
          'a' => const {'text-decoration': 'none'},
          'img' =>
            element.attributes['width'] != null ? {'width': element.attributes['width']!} : null,
          _ => const {},
        };
      },
      customWidgetBuilder: (element) {
        if (element.localName == 'hr') {
          return Container(
            height: 5,
            width: .infinity,
            margin: const .symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: ColorScheme.of(context).surfaceContainerHighest,
              borderRadius: Theming.borderRadiusSmall,
            ),
          );
        }

        if (element.localName == 'youtube') {
          return GestureDetector(
            onTap: () =>
                SnackBarExtension.launch(context, 'https://youtube.com/watch?v=${element.text}'),
            child: Stack(
              alignment: .center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 240, maxHeight: 135),
                  child: CachedImage('https://img.youtube.com/vi/${element.text}/0.jpg'),
                ),
                const Icon(Ionicons.logo_youtube, color: Color(0xFFFF0000), size: 40),
              ],
            ),
          );
        }

        if (element.localName == 'video') {
          final source = element.children.firstWhere((e) => e.localName == 'source');
          final url = source.attributes['src'] ?? '';
          return SizedBox(
            width: .infinity,
            child: Center(
              child: IconButton(
                tooltip: l10n.actionOpenVideoInBrowser,
                icon: const Icon(Ionicons.videocam, size: 50),
                onPressed: () => showSheet(context, SimpleSheet.link(context, url)),
              ),
            ),
          );
        }

        return null;
      },
    );
  }
}

const _hiddenStyles = {'display': 'none'};

String _toCssColor(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

final _routeMatchers = {
  RegExp(r'anilist.co\/(?:anime|manga)\/(\d+)'): (String id) => Routes.media(int.parse(id)),
  RegExp(r'anilist.co\/user\/([A-Za-z0-9]+)'): (String name) => Routes.userByName(name),
  RegExp(r'anilist.co\/character\/(\d+)'): (String id) => Routes.character(int.parse(id)),
  RegExp(r'anilist.co\/staff\/(\d+)'): (String id) => Routes.staff(int.parse(id)),
  RegExp(r'anilist.co\/studio\/(\d+)'): (String id) => Routes.studio(int.parse(id)),
  RegExp(r'anilist.co\/review\/(\d+)'): (String id) => Routes.review(int.parse(id)),
  RegExp(r'anilist.co\/activity\/(\d+)'): (String id) => Routes.activity(int.parse(id)),
  RegExp(r'anilist.co\/forum\/thread\/\d+\/comment\/(\d+)'): (String id) =>
      Routes.comment(int.parse(id)),
  RegExp(r'anilist.co\/forum\/thread\/(\d+)'): (String id) => Routes.thread(int.parse(id)),
};
