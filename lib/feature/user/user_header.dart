import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:ionicons_plus/ionicons_plus.dart';
import 'package:otraku/feature/auth/widgets/account_picker.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/feature/user/user_model.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/widget/layout/content_header.dart';
import 'package:otraku/widget/dialogs.dart';
import 'package:otraku/extension/snack_bar_extension.dart';
import 'package:otraku/widget/text_rail.dart';

class UserHeader extends StatelessWidget {
  const UserHeader({
    required this.id,
    required this.isViewer,
    required this.user,
    required this.imageUrl,
    required this.toggleFollow,
    required this.cancelFollowRequest,
  });

  final int? id;
  final bool isViewer;
  final User? user;
  final String? imageUrl;
  final Future<Object?> Function([String? note]) toggleFollow;
  final Future<Object?> Function() cancelFollowRequest;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textRailItems = <String, bool>{};
    if (user != null) {
      if (user!.modRoles.isNotEmpty) textRailItems[user!.modRoles[0]] = false;
      if (user!.donatorTier > 0) textRailItems[user!.donatorBadge] = true;
    }

    return ContentHeader(
      imageUrl: user?.imageUrl ?? imageUrl,
      imageHeightToWidthRatio: 1,
      imageHeroTag: id ?? '',
      imageFit: .contain,
      bannerUrl: user?.bannerUrl,
      siteUrl: user?.siteUrl,
      title: user?.name,
      details: [
        GestureDetector(
          behavior: .opaque,
          onTap: () {
            if (user?.modRoles.isNotEmpty ?? false) {
              showDialog(
                context: context,
                builder: (context) =>
                    TextDialog(title: l10n.roles, text: user!.modRoles.join(', ')),
              );
            }
          },
          child: TextRail(textRailItems, style: TextTheme.of(context).labelMedium),
        ),
        if (user?.createdAt != null)
          Text(l10n.usersJoinedAt(user!.createdAt!), style: TextTheme.of(context).labelSmall),
      ],
      trailingTopButtons: [
        if (isViewer) ...[
          IconButton(
            tooltip: l10n.accountSwitch,
            icon: const Icon(Icons.manage_accounts_outlined),
            onPressed: () =>
                showDialog(context: context, builder: (context) => const AccountPicker()),
          ),
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Ionicons.cog_outline),
            onPressed: () => context.push(Routes.settings),
          ),
        ] else if (user != null)
          _FollowButton(l10n, user!, toggleFollow, cancelFollowRequest),
      ],
    );
  }
}

class _FollowButton extends StatefulWidget {
  const _FollowButton(this.l10n, this.user, this.toggleFollow, this.cancelFollowRequest);

  final AppLocalizations l10n;
  final User user;
  final Future<Object?> Function([String? note]) toggleFollow;
  final Future<Object?> Function() cancelFollowRequest;

  @override
  State<_FollowButton> createState() => __FollowButtonState();
}

class __FollowButtonState extends State<_FollowButton> {
  var _loading = false;

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;

    final (icon, text) = switch (widget.user) {
      User(isFollowed: true, isFollower: true) => (
        Ionicons.person_remove_outline,
        l10n.followingEachOther,
      ),
      User(isFollowed: true) => (Ionicons.person_remove_outline, l10n.followingThem),
      User(isFollowRequested: true) => (Ionicons.time_outline, l10n.followRequested),
      User(requiresFollowRequest: true) => (Ionicons.person_add_outline, l10n.followRequest),
      User(isFollower: true) => (Ionicons.person_add_outline, l10n.followingYou),
      _ => (Ionicons.person_add_outline, l10n.followedAdd),
    };

    return Padding(
      padding: const .all(Theming.offset),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: Theming.iconSmall),
        label: Text(text),
        onPressed: _loading ? null : _onPressed,
      ),
    );
  }

  void _onPressed() {
    final user = widget.user;

    if (user.isFollowed) {
      _run(widget.toggleFollow);
    } else if (user.isFollowRequested) {
      ConfirmationDialog.show(
        context,
        title: widget.l10n.followRequestCancelQuestion,
        primaryAction: widget.l10n.actionYes,
        secondaryAction: widget.l10n.actionNo,
        onConfirm: () => _run(widget.cancelFollowRequest),
      );
    } else if (user.requiresFollowRequest) {
      showDialog<String>(context: context, builder: (context) => const _FollowRequestDialog()).then(
        (note) {
          if (note != null) _run(() => widget.toggleFollow(note.isNotEmpty ? note : null));
        },
      );
    } else {
      _run(widget.toggleFollow);
    }
  }

  void _run(Future<Object?> Function() action) async {
    if (!mounted) return;
    setState(() => _loading = true);

    final err = await action();

    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) SnackBarExtension.show(context, err.toString());
  }
}

/// Pops with the note, which may be empty, or with `null`, if cancelled.
class _FollowRequestDialog extends StatefulWidget {
  const _FollowRequestDialog();

  @override
  State<_FollowRequestDialog> createState() => _FollowRequestDialogState();
}

class _FollowRequestDialogState extends State<_FollowRequestDialog> {
  final _textCtrl = TextEditingController();

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.followRequest),
      content: TextField(
        controller: _textCtrl,
        minLines: 1,
        maxLines: 5,
        maxLength: 400,
        decoration: InputDecoration(
          hintText: l10n.followRequestNote,
          border: const OutlineInputBorder(borderRadius: Theming.borderRadiusSmall),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.actionGoBack)),
        TextButton(
          onPressed: () => Navigator.pop(context, _textCtrl.text.trim()),
          child: Text(l10n.actionConfirm),
        ),
      ],
    );
  }
}
