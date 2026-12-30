import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/localizations/gen.dart';
import 'package:otraku/util/routes.dart';
import 'package:otraku/util/theming.dart';
import 'package:otraku/extension/snack_bar_extension.dart';
import 'package:otraku/widget/layout/constrained_view.dart';
import 'package:otraku/feature/review/model.dart';
import 'package:otraku/feature/review/provider.dart';
import 'package:otraku/widget/html_content.dart';
import 'package:otraku/widget/layout/content_header.dart';

class ReviewView extends StatelessWidget {
  const ReviewView(this.id, this.bannerUrl);

  final int id;
  final String? bannerUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          final data = ref.watch(reviewProvider(id).select((s) => s.value));

          return SelectionArea(
            child: CustomScrollView(
              slivers: [
                _ReviewHeader(id: id, review: data, bannerUrl: bannerUrl),
                if (data != null) ...[
                  SliverConstrainedView(
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        data.summary,
                        style: TextTheme.of(context).labelMedium,
                        textAlign: .center,
                      ),
                    ),
                  ),
                  SliverConstrainedView(sliver: HtmlContent(data.text, renderMode: .sliverList)),
                  SliverToBoxAdapter(
                    child: Center(
                      child: Container(
                        margin: Theming.paddingAll,
                        padding: Theming.paddingAll,
                        decoration: BoxDecoration(
                          color: ColorScheme.of(context).primary,
                          borderRadius: Theming.borderRadiusBig,
                        ),
                        child: Text(
                          '${data.score}/100',
                          style: TextTheme.of(
                            context,
                          ).bodyMedium?.copyWith(color: ColorScheme.of(context).onPrimary),
                        ),
                      ),
                    ),
                  ),
                  _RateButtons(data, ref.read(reviewProvider(id).notifier).rate),
                  SliverPadding(
                    padding: .only(
                      top: 20,
                      bottom: MediaQuery.viewPaddingOf(context).bottom + Theming.offset,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        data.createdAt,
                        style: TextTheme.of(context).labelMedium,
                        textAlign: .center,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RateButtons extends StatefulWidget {
  const _RateButtons(this.review, this.rate);

  final Review review;
  final Future<Object?> Function(bool?) rate;

  @override
  _RateButtonsState createState() => _RateButtonsState();
}

class _RateButtonsState extends State<_RateButtons> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final review = widget.review;

    return SliverToBoxAdapter(
      child: Column(
        mainAxisSize: .min,
        children: [
          Row(
            mainAxisAlignment: .center,
            children: [
              IconButton(
                icon: Icon(review.viewerRating == true ? Icons.thumb_up : Icons.thumb_up_outlined),
                color: review.viewerRating == true ? ColorScheme.of(context).primary : null,
                onPressed: () => _rate(review.viewerRating != true ? true : null),
              ),
              IconButton(
                icon: Icon(
                  review.viewerRating == false ? Icons.thumb_down : Icons.thumb_down_outlined,
                ),
                color: review.viewerRating == false ? ColorScheme.of(context).error : null,
                onPressed: () => _rate(review.viewerRating != false ? false : null),
              ),
            ],
          ),
          Text(
            l10n.reviewsRatingValue(review.rating, review.totalRating),
            style: TextTheme.of(context).labelMedium,
            textAlign: .center,
          ),
        ],
      ),
    );
  }

  void _rate(bool? rating) async {
    final review = widget.review;
    final oldRating = review.rating;
    final oldTotalRating = review.totalRating;
    final oldViewerRating = review.viewerRating;

    setState(() {
      if (rating == null) {
        if (oldViewerRating == true) {
          review.rating--;
        }
        review.totalRating--;
      } else if (rating) {
        if (oldViewerRating == null) {
          review.totalRating++;
        }
        review.rating++;
      } else {
        if (oldViewerRating == null) {
          review.totalRating++;
        } else {
          review.rating--;
        }
      }

      review.viewerRating = rating;
    });

    final err = await widget.rate(rating);
    if (err == null) return;

    setState(() {
      review.rating = oldRating;
      review.totalRating = oldTotalRating;
      review.viewerRating = oldViewerRating;
    });
    if (mounted) SnackBarExtension.show(context, err.toString());
  }
}

class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader({required this.id, required this.review, required this.bannerUrl});

  final int id;
  final Review? review;
  final String? bannerUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return CustomContentHeader(
      title: review?.mediaTitle,
      siteUrl: review?.siteUrl,
      bannerUrl: review?.banner ?? bannerUrl,
      content: PreferredSize(
        preferredSize: const .fromHeight(100),
        child: Column(
          crossAxisAlignment: .stretch,
          children: review != null
              ? [
                  Flexible(
                    child: GestureDetector(
                      onTap: () => context.push(Routes.media(review!.mediaId, review!.mediaCover)),
                      child: Text(
                        review!.mediaTitle,
                        overflow: .fade,
                        textAlign: .center,
                        style: TextTheme.of(context).bodyMedium,
                      ),
                    ),
                  ),
                  Flexible(
                    child: GestureDetector(
                      behavior: .opaque,
                      onTap: () => context.push(Routes.user(review!.userId, review!.userAvatar)),
                      child: Text.rich(
                        textAlign: .center,
                        TextSpan(
                          style: TextTheme.of(context).bodyMedium,
                          children: [
                            TextSpan(
                              text: l10n.reviewsBy,
                              style: TextTheme.of(context).labelMedium,
                            ),
                            TextSpan(text: review!.userName),
                          ],
                        ),
                      ),
                    ),
                  ),
                ]
              : const [],
        ),
      ),
    );
  }
}
