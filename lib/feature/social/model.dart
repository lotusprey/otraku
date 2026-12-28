import 'package:otraku/localizations/gen.dart';

enum SocialTab {
  activities,
  threads,
  comments;

  String localize(AppLocalizations l10n) => switch (this) {
    .activities => l10n.activities,
    .threads => l10n.threads,
    .comments => l10n.comments,
  };
}
