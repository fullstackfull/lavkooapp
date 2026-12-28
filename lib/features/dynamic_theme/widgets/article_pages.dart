import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One article of the shop's magazine, as the page brings it.
class Article {
  const Article(
      {required this.title,
      required this.image,
      required this.day,
      required this.action});

  final String title;
  final String image;
  final DateTime? day;
  final ThemeAction action;

  static List<Article> of(ThemeSectionSchema section) => [
        for (final post in section.settings.parts('posts'))
          if (post.string('title') case final title?)
            Article(
              title: title,
              image: post.string('image') ?? '',
              day: DateTime.tryParse(post.string('published_at') ?? '')
                  ?.toLocal(),
              action: post.action,
            ),
      ];
}

/// Articles as pages of a magazine laid beside each other: the day at the head of each, its headline, and its picture down to the foot of
/// the paper, with a corner that is turned over.
class ArticlePages extends StatelessWidget {
  const ArticlePages(this.articles, {super.key, required this.columns});

  final List<Article> articles;
  final int columns;

  @override
  Widget build(BuildContext context) => SectionColumns(
        columns: columns,
        gap: 14,
        isLevel: true,
        children: [for (final article in articles) _Page(article)],
      );
}

/// The newest article over the whole page, its headline on the paper that lies on its picture, and what else is in the magazine under it.
class LeadingArticle extends StatelessWidget {
  const LeadingArticle(this.articles, {super.key});

  final List<Article> articles;

  @override
  Widget build(BuildContext context) => LavkooPane(
        kind: PaneKind.solid,
        outline: RoundOutline.all(8),
        padding: EdgeInsets.zero,
        child: Column(children: [
          SectionPart(child: _Lead(articles.first)),
          if (articles.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Contents(articles.sublist(1), first: 1),
            ),
        ]),
      );
}

/// What is in the magazine, line under line: the day large at the beginning of each, its headline, and a small picture at its end.
class Contents extends StatelessWidget {
  const Contents(this.articles, {super.key, this.first = 0});

  final List<Article> articles;

  /// How many parts of the section came before them.
  final int first;

  @override
  Widget build(BuildContext context) {
    final line = LavkooLook.of(context).garden.line;

    return Column(children: [
      for (final (at, article) in articles.indexed)
        SectionPart(
          index: first + at,
          child: DecoratedBox(
            decoration:
                BoxDecoration(border: Border(top: BorderSide(color: line))),
            child: _Line(article),
          ),
        ),
    ]);
  }
}

class _Touch extends StatelessWidget {
  const _Touch(this.article, {required this.outline, required this.child});

  final Article article;
  final PaneOutline outline;
  final Widget child;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          link: _actions.isNavigable(article.action),
          child: LavkooPress(
            outline: outline,
            onTap: _actions.isNavigable(article.action)
                ? () => _actions.go(context, article.action)
                : null,
            child: child,
          ),
        ),
      );
}

/// The picture of an article, or a corner of the garden where nobody gave it one.
class _Picture extends StatelessWidget {
  const _Picture(this.article);

  final Article article;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: article.image.trim().isEmpty
            ? LavkooDrawnStage(seed: seedOf(article.title))
            : CustomImageWidget(image: article.image),
      );
}

class _Headline extends StatelessWidget {
  const _Headline(this.article, {required this.size, this.lines = 4});

  final Article article;
  final double size;
  final int lines;

  @override
  Widget build(BuildContext context) => LavkooWholeWords(Text(
        article.title,
        maxLines: hasLargeLetters(context) ? null : lines,
        overflow: hasLargeLetters(context) ? null : TextOverflow.ellipsis,
        textDirection: directionOf(article.title),
        textAlign: beginningOf(context),
        style: tajawalBlack.copyWith(
            fontSize: size,
            height: 1.32,
            color: LavkooLook.of(context).palette.text),
      ));
}

class _Page extends StatelessWidget {
  const _Page(this.article);

  final Article article;

  static const double _corner = 26;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return _Touch(
      article,
      outline: RoundOutline.all(6),
      child: Stack(children: [
        ClipPath(
          clipper: _TurnedClip(_corner, Directionality.of(context)),
          child: LavkooPane(
            kind: PaneKind.solid,
            outline: RoundOutline.all(6),
            padding: EdgeInsets.zero,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (article.day case final day?)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                  end: _corner - 4),
                              child: _DayLine(day),
                            ),
                          const SizedBox(height: 9),
                          _Headline(article, size: 16),
                          const SizedBox(height: 14),
                        ]),
                  ),
                  const Spacer(),
                  AspectRatio(aspectRatio: 1.08, child: _Picture(article)),
                ]),
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: CustomPaint(
            size: const Size.square(_corner),
            painter: _TurnedCorner(
              paper: Color.lerp(look.palette.surface, look.garden.sand,
                  look.isDark ? .3 : .24)!,
              line: look.garden.strongLine,
              direction: Directionality.of(context),
            ),
          ),
        ),
      ]),
    );
  }
}

/// The day of an article at the head of its page.
class _DayLine extends StatelessWidget {
  const _DayLine(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) => Text(
        DateConverter.estimatedDate(day),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textMedium.copyWith(
            fontSize: 13,
            height: 1.35,
            color: LavkooLook.of(context).garden.sandText),
      );
}

class _Lead extends StatelessWidget {
  const _Lead(this.article);

  final Article article;

  static const double _over = 34;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return _Touch(
      article,
      outline: RoundOutline.all(8),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        child: Stack(children: [
          Positioned.fill(
            bottom: null,
            child: AspectRatio(aspectRatio: 4 / 3, child: _Picture(article)),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // As high as the picture less what the paper covers of it.
            LayoutBuilder(
                builder: (context, box) =>
                    SizedBox(height: box.maxWidth * 3 / 4 - _over)),
            Container(
              margin: const EdgeInsetsDirectional.only(end: 34),
              padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 18),
              decoration: BoxDecoration(
                color: look.palette.surface,
                borderRadius: const BorderRadiusDirectional.only(
                    topEnd: Radius.circular(8)),
              ),
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (article.day case final day?) ...[
                      _DayFigure(day, size: 44),
                      const SizedBox(width: 16),
                    ],
                    Flexible(child: _Headline(article, size: 22)),
                  ]),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.article);

  final Article article;

  static const Size _photo = Size(64, 72);

  @override
  Widget build(BuildContext context) => _Touch(
        article,
        outline: RoundOutline.all(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(children: [
            if (article.day case final day?) ...[
              ConstrainedBox(
                constraints: BoxConstraints(
                    minWidth: MediaQuery.textScalerOf(context).scale(44)),
                child: _DayFigure(day, size: 30),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(child: _Headline(article, size: 16, lines: 3)),
            const SizedBox(width: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox.fromSize(size: _photo, child: _Picture(article)),
            ),
          ]),
        ),
      );
}

/// The day of the month large, and the month under it.
class _DayFigure extends StatelessWidget {
  const _DayFigure(this.day, {required this.size});

  final DateTime day;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      label: DateConverter.estimatedDate(day),
      excludeSemantics: true,
      child: Column(children: [
        Text('${day.day}',
            style: look
                .figure(size, color: look.garden.sandText)
                .copyWith(height: 1)),
        const SizedBox(height: 4),
        Text(DateConverter.monthOf(day),
            style: textMedium.copyWith(
                fontSize: 13, height: 1.3, color: look.palette.mutedText)),
      ]),
    );
  }
}

/// All of the paper but the corner that is turned over.
class _TurnedClip extends CustomClipper<Path> {
  const _TurnedClip(this.corner, this.direction);

  final double corner;
  final TextDirection direction;

  /// What the shade of the paper needs around it.
  static const double _shade = 40;

  @override
  Path getClip(Size size) {
    final isLeft = direction == TextDirection.rtl;
    double x(double fromTheEnd) =>
        isLeft ? fromTheEnd : size.width - fromTheEnd;

    return Path.combine(
      PathOperation.difference,
      Path()..addRect((Offset.zero & size).inflate(_shade)),
      Path()
        ..addPolygon([
          Offset(x(corner), 0),
          Offset(x(corner), -_shade),
          Offset(x(-_shade), -_shade),
          Offset(x(-_shade), corner),
          Offset(x(0), corner),
        ], true),
    );
  }

  @override
  bool shouldReclip(_TurnedClip old) =>
      old.corner != corner || old.direction != direction;
}

/// The back of the paper where its corner is turned over.
class _TurnedCorner extends CustomPainter {
  const _TurnedCorner(
      {required this.paper, required this.line, required this.direction});

  final Color paper;
  final Color line;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final fold = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(math.min(5, size.width), size.height)
      ..arcToPoint(Offset(0, size.height - 5), radius: const Radius.circular(5))
      ..close();
    canvas
      ..drawShadow(fold, const Color(0xFF000000), 2, false)
      ..drawPath(fold, Paint()..color = paper)
      ..drawLine(
          Offset.zero,
          Offset(size.width, size.height),
          Paint()
            ..color = line
            ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_TurnedCorner old) =>
      old.paper != paper || old.line != line || old.direction != direction;
}
