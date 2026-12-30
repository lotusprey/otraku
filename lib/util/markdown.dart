import 'package:markdown/markdown.dart';

/// Parses markdown into HTML nodes.
///
/// Block spoilers become `details` nodes, which [HtmlContent] already handles.
///
/// Inline spoilers need special handling and an id to track which of them are open.
/// They become links with a custom scheme and id, followed by a span with a custom attribute with a matching id:
/// `<a href="spoiler:0">Ep 5</a><span data-spoiler="0">he dies</span>`
String parseMarkdown(String markdown) {
  if (markdown.isEmpty) return '';

  // In case there's raw text, everything is wrapped in a paragraph tag.
  final nodes = [Element('p', document.parse(_markSpoilers(markdown)))];

  _numberInlineSpoilers(nodes, 0);

  return renderToHtml(nodes)
      // Some spoiler marks can remain, if another inline syntax has split a spoiler apart.
      .replaceAll(_spoilerStart, '~!')
      .replaceAll(_spoilerEnd, '!~')
      .replaceAll(_spoilerLineBreak, '\n');
}

const spoilerScheme = 'spoiler:';
const spoilerAttribute = 'data-spoiler';

/// The marks are unicode non-characters, meant for internal use, so they don't appear in real text.
const _spoilerStart = '\uFDD0';
const _spoilerEnd = '\uFDD1';
const _spoilerLineBreak = '\uFDD2';
const _maxSpoilerDepth = 3;

final _spoilerMarkPattern = RegExp('[$_spoilerStart$_spoilerEnd$_spoilerLineBreak]');
final _quotePattern = RegExp(r'(?: {0,3}>)+ ?');
final _spoilerTokenPattern = RegExp(r'^ {0,3}(`{3,})[^`\n]*$|`+|~!|!~', multiLine: true);
final _codeSpanEndPattern = RegExp(r'`+|\n[ \t]*\n');
final _tildesPattern = RegExp('~*');
final _spoilerLabelPattern = RegExp('\\{([^{}<>$_spoilerStart$_spoilerEnd$_spoilerLineBreak]*)\\}');

/// Replaces the delimiters of valid spoilers with [_spoilerStart] and [_spoilerEnd],
/// and the line breaks inside with [_spoilerLineBreak]. This way, each spoiler is on a single line
/// and can't be split by the other block syntaxes, e.g. when it's in a list item.
/// Delimiters that are in code, don't have a pair or are nested too deeply remain as plain text.
String _markSpoilers(String markdown) {
  final text = markdown.replaceAll(_spoilerMarkPattern, '').replaceAll('\r\n', '\n');
  final openings = <int>[];
  final closings = <int, int>{};

  int position = 0;
  while (true) {
    final match = _spoilerTokenPattern.allMatches(text, position).firstOrNull;
    if (match == null) break;

    position = match.end;
    final fence = match.group(1);
    final token = match.group(0)!;

    if (fence != null) {
      final end = RegExp('^ {0,3}`{${fence.length},}[ \\t]*\$', multiLine: true);
      position = end.allMatches(text, position).firstOrNull?.end ?? text.length;
    } else if (token.startsWith('`')) {
      for (final end in _codeSpanEndPattern.allMatches(text, position)) {
        if (end.group(0)!.startsWith('\n')) break;
        if (end.end - end.start != token.length) continue;
        position = end.end;
        break;
      }
    } else if (token == '~!') {
      // Spoilers can end with a tilde, which looks like the start of another spoiler.
      // Exactly 1 tilde is left from the end delimiter and 3 more would come from a centered block.
      final tildes = _tildesPattern.matchAsPrefix(text, position)!.group(0)!.length;
      if (openings.isNotEmpty && (tildes == 1 || tildes == 4)) {
        closings[openings.removeLast()] = match.start + 1;
        position++;
      } else {
        openings.add(match.start);
      }
    } else if (openings.isNotEmpty) {
      closings[openings.removeLast()] = match.start;
    }
  }

  if (closings.isEmpty) return text;

  // Maps the start of each replaced range to its end and replacement.
  final marks = <int, (int, String)>{};
  final parents = <({int end, bool isQuoted})>[];
  final starts = closings.keys.toList()..sort();
  int nextStart = 0;
  int lineStart = text.lastIndexOf('\n', starts.first) + 1;

  for (int i = starts.first; i < text.length; i++) {
    while (parents.isNotEmpty && parents.last.end < i) {
      parents.removeLast();
    }

    if (nextStart < starts.length && starts[nextStart] == i) {
      nextStart++;
      final end = closings[i]!;
      parents.add((end: end, isQuoted: _quotePattern.matchAsPrefix(text, lineStart) != null));

      // The tildes of invalid spoilers are escaped to not be mistaken for a strikethrough.
      final isValid = parents.length <= _maxSpoilerDepth;
      marks[i] = (i + 2, isValid ? _spoilerStart : '&#126;!');
      marks[end] = (end + 2, isValid ? _spoilerEnd : '!&#126;');
    } else if (text[i] == '\n') {
      lineStart = i + 1;
      if (parents.isEmpty) continue;

      // If the spoiler is in a quote, the quote markers aren't a part of its content.
      final quote = parents.last.isQuoted ? _quotePattern.matchAsPrefix(text, i + 1) : null;
      marks[i] = (quote?.end ?? i + 1, _spoilerLineBreak);
    }
  }

  final buffer = StringBuffer();
  position = 0;
  for (final start in marks.keys.toList()..sort()) {
    final (end, mark) = marks[start]!;
    buffer
      ..write(text.substring(position, start))
      ..write(mark);
    position = end;
  }

  return (buffer..write(text.substring(position))).toString();
}

/// Gives each inline spoiler an id. Returns the first id that isn't taken.
int _numberInlineSpoilers(List<Node> nodes, int nextId) {
  int id = nextId;
  for (final node in nodes) {
    if (node is! Element) continue;

    if (node.attributes['href'] == spoilerScheme) {
      node.attributes['href'] = '$spoilerScheme$id';
    } else if (node.attributes.containsKey(spoilerAttribute)) {
      // The content is always right after the label.
      node.attributes[spoilerAttribute] = '$id';
      id++;
    }

    id = _numberInlineSpoilers(node.children ?? const [], id);
  }

  return id;
}

/// Finds the end of the spoiler starting at [start].
/// There's no need to look past the line, as [_markSpoilers] puts each spoiler on a single one.
int? _findSpoilerEnd(String text, int start) {
  int depth = 0;
  for (int i = start; i < text.length && text[i] != '\n'; i++) {
    if (text[i] == _spoilerStart) {
      depth++;
    } else if (text[i] == _spoilerEnd && --depth == 0) {
      return i;
    }
  }

  return null;
}

/// Separates the optional label from the rest of the spoiler.
(String label, String body) _splitSpoilerLabel(String content) {
  final match = _spoilerLabelPattern.matchAsPrefix(content);
  final label = match?.group(1)!.trim() ?? '';

  return (
    label.isNotEmpty ? label.replaceAll('&', '&amp;') : 'Spoiler',
    content.substring(match?.end ?? 0).trim(),
  );
}

final document = Document(
  blockSyntaxes: const [
    _HeaderSyntax(),
    _CenterBlockSyntax(),
    _FencedCodeBlockSyntax(),
    HorizontalRuleSyntax(),
    BlockquoteSyntax(),
    UnorderedListSyntax(),
    OrderedListSyntax(),
    _SpoilerBlockSyntax(),
  ],
  inlineSyntaxes: [
    _SpoilerInlineSyntax(),
    _HtmlCodeSyntax(),
    EmphasisSyntax.asterisk(),
    EmphasisSyntax.underscore(),
    StrikethroughSyntax(),
    CodeSyntax(),
    LinkSyntax(),
    _AutolinkSyntax(),
    ImageSyntax(),
    _ImageSyntax(),
    _YouTubeSyntax(),
    _VideoSyntax(),
    _MentionSyntax(),
    _LineBreakSyntax(),
    _UnderlineSyntax(),
  ],
  encodeHtml: false,
  withDefaultBlockSyntaxes: false,
  withDefaultInlineSyntaxes: false,
  extensionSet: null,
  linkResolver: null,
  imageLinkResolver: null,
);

/// AniList allows empty spaces to be skipped after the sequence of "#".
class _HeaderSyntax extends HeaderSyntax {
  const _HeaderSyntax();

  static final _pattern = RegExp(r'^ {0,3}(#{1,6})(?:.*?)?(?:(#*)\s*)?$');

  @override
  RegExp get pattern => _pattern;

  @override
  Node parse(BlockParser parser) {
    final node = super.parse(parser) as Element;

    // Directly parse inner content.
    final children = node.children;
    if (children != null && children.isNotEmpty) {
      final parsedContent = BlockParser([
        Line(children[0].textContent),
      ], parser.document).parseLines();

      children.clear();
      children.addAll(parsedContent);
    }

    return node;
  }
}

/// A spoiler, which had multiple lines before [_markSpoilers] or takes up a whole line.
/// The line can also contain text and other spoilers, so all of it is parsed at once.
/// This must be the last block syntax, so that headers, quotes and lists can contain spoilers.
class _SpoilerBlockSyntax extends BlockSyntax {
  const _SpoilerBlockSyntax();

  static final _pattern = RegExp(_spoilerStart);
  static final _indentPattern = RegExp(' *');

  @override
  RegExp get pattern => _pattern;

  @override
  bool canParse(BlockParser parser) =>
      super.canParse(parser) && _find(parser.current.content, 0) != null;

  @override
  Node parse(BlockParser parser) {
    final line = parser.current.content;
    final nodes = <Node>[];

    void addText(String text) {
      if (text.trim().isNotEmpty) nodes.addAll(_parseLines([text], parser.document));
    }

    int position = 0;
    while (true) {
      final spoiler = _find(line, position);
      if (spoiler == null) break;

      addText(line.substring(position, spoiler.start));
      nodes.add(_parseSpoiler(line.substring(spoiler.start + 1, spoiler.end), parser.document));
      position = spoiler.end + 1;
    }

    addText(line.substring(position));
    parser.advance();
    return nodes.length == 1 ? nodes[0] : Element('div', nodes);
  }

  static Element _parseSpoiler(String content, Document document) {
    final (label, body) = _splitSpoilerLabel(content);

    // Only restore the line breaks that don't belong to a nested spoiler.
    final lines = <String>[];
    int depth = 0;
    int position = 0;
    for (int i = 0; i < body.length; i++) {
      if (body[i] == _spoilerStart) {
        depth++;
      } else if (body[i] == _spoilerEnd) {
        depth--;
      } else if (body[i] == _spoilerLineBreak && depth == 0) {
        lines.add(body.substring(position, i));
        position = i + 1;
      }
    }
    lines.add(body.substring(position));

    // The spoiler may be indented, because of being in a list item.
    int? indent;
    for (final line in lines.skip(1)) {
      if (line.trim().isEmpty) continue;
      final lineIndent = _indentPattern.matchAsPrefix(line)!.end;
      if (indent == null || lineIndent < indent) indent = lineIndent;
    }
    for (int i = 1; i < lines.length; i++) {
      lines[i] = lines[i].trim().isEmpty ? '' : lines[i].substring(indent!);
    }

    lines.first = lines.first.trim();
    while (lines.isNotEmpty && lines.last.trim().isEmpty) {
      lines.removeLast();
    }
    final firstLine = lines.indexWhere((line) => line.isNotEmpty);

    return Element('details', [
      Element.text('summary', label),
      if (firstLine >= 0) ..._parseLines(lines.sublist(firstLine), document),
    ]);
  }

  static List<Node> _parseLines(List<String> lines, Document document) =>
      BlockParser(lines.map(Line.new).toList(), document).parseLines();

  /// Finds the first block spoiler at or after [from]. The ones it skips are inline spoilers.
  static ({int start, int end})? _find(String line, int from) {
    final firstStart = line.indexOf(_spoilerStart);
    int start = line.indexOf(_spoilerStart, from);
    int lineBreak = line.indexOf(_spoilerLineBreak, from);
    while (start >= 0) {
      final end = _findSpoilerEnd(line, start);
      if (end == null) return null;

      if (lineBreak >= 0 && lineBreak < start) lineBreak = line.indexOf(_spoilerLineBreak, start);
      if (lineBreak >= 0 && lineBreak < end) return (start: start, end: end);

      // Only the first spoiler could take up the whole line, as the others come after it.
      if (start == firstStart &&
          line.substring(0, start).trim().isEmpty &&
          line.substring(end + 1).trim().isEmpty) {
        return (start: start, end: end);
      }

      if (lineBreak < 0 && start != firstStart) return null;
      start = line.indexOf(_spoilerStart, end);
    }

    return null;
  }
}

/// A spoiler without line breaks, which is on the same line as other text.
/// The label acts as a link and when tapped, [HtmlContent] replaces it with its content.
class _SpoilerInlineSyntax extends InlineSyntax {
  _SpoilerInlineSyntax() : super(_spoilerStart);

  @override
  bool onMatch(InlineParser parser, Match match) {
    final end = _findSpoilerEnd(parser.source, match.start);
    if (end == null) {
      parser.addNode(Text(_spoilerStart));
      return true;
    }

    final (label, body) = _splitSpoilerLabel(parser.source.substring(match.start + 1, end));
    // The ids are filled in by [_numberInlineSpoilers].
    parser.addNode(Element.text('a', label)..attributes['href'] = spoilerScheme);
    parser.addNode(
      Element('span', InlineParser(body, parser.document).parse())
        ..attributes[spoilerAttribute] = '',
    );

    parser.consume(end + 1 - match.start);
    return false;
  }
}

/// Text in <code> html elements isn't formatted, unless there's a spoiler in it.
class _HtmlCodeSyntax extends InlineSyntax {
  _HtmlCodeSyntax()
    : super('<code>([^\\n$_spoilerStart$_spoilerEnd]*?)</code>', startCharacter: 60);

  @override
  bool onMatch(InlineParser parser, Match match) {
    parser.addNode(Element.text('code', match.group(1)!));
    return true;
  }
}

/// Links can be right next to a spoiler, but the default syntax doesn't know about the marks.
class _AutolinkSyntax extends AutolinkExtensionSyntax {
  @override
  bool tryMatch(InlineParser parser, [int? startMatchPos]) {
    final start = startMatchPos ?? parser.pos;
    if (start > 0 && parser.source[start - 1] == _spoilerEnd) {
      final match = pattern.matchAsPrefix(parser.source, start);

      // The first group is for urls. Emails are already allowed after any character.
      if (match?.group(1) != null) {
        parser.writeText();
        return onMatch(parser, match!);
      }
    }

    return super.tryMatch(parser, startMatchPos);
  }

  @override
  bool onMatch(InlineParser parser, Match match) {
    final markIndex = match.group(0)!.indexOf(_spoilerMarkPattern);
    if (markIndex < 0) return super.onMatch(parser, match);

    // The url ends where the spoiler starts.
    final text = parser.source.substring(0, match.start + markIndex);
    final urlMatch = pattern.matchAsPrefix(text, match.start);
    return urlMatch != null && super.onMatch(parser, urlMatch);
  }
}

class _CenterBlockSyntax extends BlockSyntax {
  const _CenterBlockSyntax();

  static const _delimiter = '~~~';
  static final _pattern = RegExp(_delimiter);

  @override
  RegExp get pattern => _pattern;

  @override
  bool canParse(BlockParser parser) {
    final text = parser.current.content;
    final start = _findDelimiter(text);
    if (start < 0) return false;
    if (_findDelimiter(text.substring(start + _delimiter.length)) >= 0) return true;

    // Without an end delimiter, this is just text.
    for (int i = 1; ; i++) {
      final line = parser.peek(i);
      if (line == null) return false;
      if (_findDelimiter(line.content) >= 0) return true;
    }
  }

  @override
  Node parse(BlockParser parser) {
    final lines = parseChildLines(parser);

    final prefix = lines.first.content.isNotEmpty
        ? BlockParser([lines.first], parser.document).parseLines()
        : const [];
    final postfix = lines.last.content.isNotEmpty
        ? BlockParser([lines.last], parser.document).parseLines()
        : const [];
    final children = BlockParser(lines.sublist(1, lines.length - 1), parser.document).parseLines();

    final element = Element('center', children);
    return prefix.isEmpty && postfix.isEmpty
        ? element
        : Element('p', [...prefix, element, ...postfix]);
  }

  @override
  List<Line> parseChildLines(BlockParser parser) {
    final childLines = <Line>[];
    final text = parser.current.content;

    int startIndex = _findDelimiter(text);
    childLines.add(Line(text.substring(0, startIndex)));

    startIndex += _delimiter.length;
    if (startIndex < text.length) {
      final lineEnd = Line(text.substring(startIndex));
      if (_close(parser, childLines, lineEnd)) return childLines;
    } else {
      parser.advance();
    }

    while (!parser.isDone) {
      if (_close(parser, childLines, parser.current)) return childLines;
    }

    return childLines;
  }

  bool _close(BlockParser parser, List<Line> childLines, Line line) {
    final text = line.content;
    int endIndex = _findDelimiter(text);

    if (endIndex < 0) {
      childLines.add(line);
      parser.advance();
      return false;
    }

    childLines.add(Line(text.substring(0, endIndex)));
    childLines.add(Line(text.substring(endIndex + _delimiter.length)));

    parser.advance();
    return true;
  }

  /// Delimiters inside of a spoiler are a part of its content, so they're skipped.
  static int _findDelimiter(String text) {
    int index = text.indexOf(_delimiter);
    int start = text.indexOf(_spoilerStart);

    while (start >= 0 && start < index) {
      final end = _findSpoilerEnd(text, start);
      if (end == null) return index;
      if (index < end) index = text.indexOf(_delimiter, end);
      start = text.indexOf(_spoilerStart, end);
    }

    return index;
  }
}

/// AniList markdown treats content surrounded with "~~~" as centered,
/// instead of code, so it should be excluded from this pattern.
class _FencedCodeBlockSyntax extends FencedCodeBlockSyntax {
  const _FencedCodeBlockSyntax();

  static final _pattern = RegExp(r'^([ ]{0,3})(?<backtick>`{3,})(?<backtickInfo>[^`]*)$');

  @override
  RegExp get pattern => _pattern;
}

/// AniList always accepts a line break, unlike standard markdown.
class _LineBreakSyntax extends InlineSyntax {
  _LineBreakSyntax() : super(r'\n', startCharacter: 10);

  @override
  bool onMatch(InlineParser parser, Match match) {
    parser.addNode(Element.empty('br'));
    return true;
  }
}

/// Anilist uses both <u> and <ins> html elements for underlining.
class _UnderlineSyntax extends InlineSyntax {
  _UnderlineSyntax() : super(r'<(u|ins)>(.*?)</\1>', startCharacter: 60);

  @override
  bool onMatch(InlineParser parser, Match match) {
    final content = match[2]!;
    final children = InlineParser(content, parser.document).parse();
    parser.addNode(Element('u', children));
    return true;
  }
}

/// Besides the standard markdown image syntax,
/// AniList allows for an additional way to embed images.
class _ImageSyntax extends InlineSyntax {
  _ImageSyntax() : super(r'img((?:\d+%?)?)\(((?:https:\/\/)[^)]+)\)', caseSensitive: false);

  @override
  bool onMatch(InlineParser parser, Match match) {
    parser.addNode(
      Element.empty('img')
        ..attributes['width'] = match.group(1)!
        ..attributes['src'] = match.group(2)!,
    );
    return true;
  }
}

/// YouTube videos are embedded with syntax different from other web videos.
class _YouTubeSyntax extends InlineSyntax {
  _YouTubeSyntax()
    : super(
        r'youtube\s?\(\s*(?:(?:https:\/\/)?(?:www\.)?(?:(?:(?:music\.)?youtube\.com\/watch\?v=)|(?:youtu\.be\/)))?([^?&#)]+)(?:[^)]*)\)',
        caseSensitive: false,
      );

  @override
  bool onMatch(InlineParser parser, Match match) {
    parser.addNode(Element.text('youtube', match.group(1)!));
    return true;
  }
}

class _VideoSyntax extends InlineSyntax {
  _VideoSyntax() : super(r'webm\(([^)]+)\)', caseSensitive: false);

  @override
  bool onMatch(InlineParser parser, Match match) {
    parser.addNode(
      Element('video', [Element.empty('source')..attributes['src'] = match.group(1)!]),
    );
    return true;
  }
}

class _MentionSyntax extends InlineSyntax {
  _MentionSyntax() : super(r'\B@([A-Za-z0-9]+)', startCharacter: 64);

  @override
  bool onMatch(InlineParser parser, Match match) {
    final name = match.group(1)!;
    parser.addNode(
      Element.text('a', '@$name')..attributes['href'] = 'https://anilist.co/user/$name',
    );
    return true;
  }
}
