import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// What the shop wrote last, and what its customers look for: both come with the page.
class ReadingSectionRenderer extends SectionRenderer {
  const ReadingSectionRenderer();

  @override
  List<String> get types => const ['blog_posts', 'trending_searches'];

  @override
  bool canRender(ThemeSectionSchema section) => switch (section.type) {
        'blog_posts' => _Post.of(section).isNotEmpty,
        _ => _Term.of(section).isNotEmpty,
      };

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      switch (section.type) {
        'blog_posts' => _BlogPosts(section: section, posts: _Post.of(section)),
        _ => _TrendingSearches(section: section, terms: _Term.of(section)),
      };
}

class _Post {
  const _Post(
      {required this.title,
      required this.image,
      required this.day,
      required this.action});

  final String title;
  final String image;
  final DateTime? day;
  final ThemeAction action;

  static List<_Post> of(ThemeSectionSchema section) => [
        for (final post in section.settings.parts('posts'))
          if (post.string('title') case final title?)
            _Post(
              title: title,
              image: post.string('image') ?? '',
              day: DateTime.tryParse(post.string('published_at') ?? ''),
              action: post.action,
            ),
      ];
}

class _BlogPosts extends StatelessWidget {
  const _BlogPosts({required this.section, required this.posts});

  final ThemeSectionSchema section;
  final List<_Post> posts;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) => ThemeSectionShell(
        section: section,
        usualTitle: getTranslated('from_the_blog', context),
        trailing: ThemeViewAll.forSection(section),
        hasParts: true,
        child: Builder(
          builder: (context) => Padding(
            padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
            child: switch (section.variant) {
              'list' => SectionColumns(columns: 1, gap: 10, children: [
                  for (final post in posts) _PostInALine(post: post),
                ]),
              'featured' => _featured(context),
              _ => _cards(context, posts, _across(context)),
            },
          ),
        ),
      );

  int _across(BuildContext context) =>
      section.settings.forScreen(context, 'columns')?.clamp(1, 8) ??
      (MediaQuery.sizeOf(context).width < 600
          ? 2
          : section.settings.integer('columns', 3).clamp(1, 8));

  Widget _cards(BuildContext context, List<_Post> posts, int across) {
    // Large letters are given the whole row before a word of them is cut.
    final isLarge = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return SectionColumns(
      columns: isLarge && MediaQuery.sizeOf(context).width < 600 ? 1 : across,
      gap: _gap,
      children: [for (final post in posts) _PostCard(post: post)],
    );
  }

  Widget _featured(BuildContext context) => Column(children: [
        SectionPart(child: _PostCard(post: posts.first, shape: 21 / 9)),
        if (posts.length > 1) ...[
          const SizedBox(height: _gap),
          _cards(context, posts.sublist(1),
              MediaQuery.sizeOf(context).width < 600 ? 1 : 2),
        ],
      ]);
}

/// The day a post came out and what it is called.
class _PostWords extends StatelessWidget {
  const _PostWords({required this.post});

  final _Post post;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (post.day case final day?)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(DateConverter.estimatedDate(day.toLocal()),
              style: TextStyle(
                  color: style.primary,
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w600)),
        ),
      Text(post.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          textDirection: directionOf(post.title),
          textAlign: beginningOf(context),
          style: TextStyle(
              color: style.textPrimary,
              fontSize: 14.5,
              height: 1.45,
              fontWeight: FontWeight.w700)),
    ]);
  }
}

class _PostTouch extends StatelessWidget {
  const _PostTouch({required this.post, required this.child});

  final _Post post;
  final Widget child;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return MergeSemantics(
      child: Semantics(
        link: _actions.isNavigable(post.action),
        child: Material(
          color: style.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
              borderRadius: style.look.cardCorners,
              side: BorderSide(color: style.border)),
          child: InkWell(
            onTap: _actions.isNavigable(post.action)
                ? () => _actions.go(context, post.action)
                : null,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post, this.shape = 16 / 10});

  final _Post post;
  final double shape;

  @override
  Widget build(BuildContext context) => _PostTouch(
        post: post,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooGoingOver(
            into: ThemeStyle.of(context).surface,
            child: AspectRatio(
                aspectRatio: shape,
                child: CustomImageWidget(image: post.image)),
          ),
          Padding(
              padding: const EdgeInsets.all(14), child: _PostWords(post: post)),
        ]),
      );
}

class _PostInALine extends StatelessWidget {
  const _PostInALine({required this.post});

  final _Post post;

  @override
  Widget build(BuildContext context) => _PostTouch(
        post: post,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            ClipRRect(
              borderRadius: ThemeStyle.of(context).look.innerCorners,
              child: SizedBox(
                  width: 96,
                  height: 70,
                  child: CustomImageWidget(image: post.image)),
            ),
            const SizedBox(width: 12),
            Expanded(child: _PostWords(post: post)),
          ]),
        ),
      );
}

class _Term {
  const _Term(this.words, this.searches, this.action);

  final String words;

  /// How often it was searched for, or null for a phrase the merchant wrote.
  final int? searches;

  /// Where a phrase the merchant wrote leads, where it does not search for itself.
  final ThemeAction action;

  static List<_Term> of(ThemeSectionSchema section) => [
        for (final term in section.settings.parts('terms'))
          if (term.string('term') case final words?)
            _Term(
                words,
                term.has('searches') ? term.integer('searches', 0) : null,
                term.action),
      ];
}

class _TrendingSearches extends StatelessWidget {
  const _TrendingSearches({required this.section, required this.terms});

  final ThemeSectionSchema section;
  final List<_Term> terms;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  static void _look(BuildContext context, _Term term) =>
      _actions.isNavigable(term.action)
          ? _actions.go(context, term.action)
          : RouterHelper.getSearchRoute(
              action: RouteAction.push, words: term.words);

  @override
  Widget build(BuildContext context) => ThemeSectionShell(
        section: section,
        hasParts: true,
        child: Builder(
          builder: (context) => Padding(
            padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
            child: section.variant == 'ranked'
                ? SectionColumns(
                    columns: MediaQuery.sizeOf(context).width < 600 ? 1 : 2,
                    gap: 6,
                    children: [
                      for (final (place, term) in terms.indexed)
                        _RankedTerm(
                            term: term,
                            rank: place + 1,
                            onTap: () => _look(context, term)),
                    ],
                  )
                : Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final (place, term) in terms.indexed)
                      SectionPart(
                          index: place,
                          child: _TermChip(
                              words: term.words,
                              onTap: () => _look(context, term))),
                  ]),
          ),
        ),
      );
}

class _TermChip extends StatelessWidget {
  const _TermChip({required this.words, required this.onTap});

  final String words;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Semantics(
      button: true,
      child: Material(
        color: style.surface,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(side: BorderSide(color: style.border)),
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(words,
                  textDirection: directionOf(words),
                  style: TextStyle(
                      color: style.textPrimary,
                      fontSize: 14.5,
                      height: 1.3,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ),
    );
  }
}

class _RankedTerm extends StatelessWidget {
  const _RankedTerm(
      {required this.term, required this.rank, required this.onTap});

  final _Term term;
  final int rank;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: style.border))),
            child: Row(children: [
              Container(
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                    color: style.look.palette.surfaceAlt,
                    borderRadius: BorderRadius.circular(9)),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text('$rank',
                      style: TextStyle(
                          color: style.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(term.words,
                    textDirection: directionOf(term.words),
                    textAlign: Directionality.of(context) == TextDirection.rtl
                        ? TextAlign.right
                        : TextAlign.left,
                    style: TextStyle(
                        color: style.textPrimary,
                        fontSize: 15,
                        height: 1.35,
                        fontWeight: FontWeight.w600)),
              ),
              if (term.searches case final searches?) ...[
                const SizedBox(width: 12),
                Text('$searches',
                    style: TextStyle(color: style.mutedText, fontSize: 13)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
