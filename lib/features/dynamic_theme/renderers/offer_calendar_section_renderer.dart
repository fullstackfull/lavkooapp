import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The offers a merchant wrote down with their dates. Which of them is on is read from the clock of
/// the phone when they are drawn, because what the server sent may be some minutes old.
class OfferCalendarSectionRenderer extends SectionRenderer {
  const OfferCalendarSectionRenderer();

  @override
  List<String> get types => const ['offer_calendar'];

  @override
  bool canRender(ThemeSectionSchema section) => _Offer.of(section).isNotEmpty;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) {
    final settings = section.settings;
    final isPhone = MediaQuery.sizeOf(context).width < 768;
    final columns = settings.forScreen(context, 'columns')?.clamp(1, 4) ??
        (isPhone ? 1 : settings.integer('columns', 3).clamp(1, 4));
    final gap = settings.integer('gap', 20).clamp(0, 80).toDouble();
    final cards = [
      for (final offer in _Offer.of(section))
        _OfferCard(section: section, offer: offer),
    ];

    return ThemeSectionShell(
      section: section,
      hasParts: true,
      child: isPhone
          ? SectionRail(inView: columns, gap: gap, foot: 14, children: cards)
          : Builder(
              builder: (context) => Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
                child: SectionColumns(
                    columns: columns, gap: gap, isLevel: true, children: cards),
              ),
            ),
    );
  }
}

/// In the order they are shown in.
enum _When { now, coming, over }

class _Offer {
  _Offer(this.card, DateTime now)
      : starts = DateTime.tryParse(card.string('starts_at') ?? ''),
        ends = DateTime.tryParse(card.string('ends_at') ?? '') {
    when = switch (this) {
      _ when ends?.isBefore(now) ?? false => _When.over,
      _ when starts?.isAfter(now) ?? false => _When.coming,
      _ => _When.now,
    };
  }

  final ThemeSettings card;
  final DateTime? starts;
  final DateTime? ends;
  late final _When when;

  static List<_Offer> of(ThemeSectionSchema section) {
    final now = DateTime.now();
    final showsOver = section.settings.flag('show_over', false);
    final offers = [
      for (final block in section.blocks) _Offer(block.settings, now),
    ].where((offer) => showsOver || offer.when != _When.over).toList();
    if (section.settings.string('sort_by') == 'as_written') return offers;

    final written = {for (final (at, offer) in offers.indexed) offer: at};
    return offers
      ..sort((one, other) {
        final state = one.when.index.compareTo(other.when.index);
        if (state != 0) return state;
        final moment = one._moment.compareTo(other._moment);
        return moment != 0 ? moment : written[one]!.compareTo(written[other]!);
      });
  }

  /// What is on by when it ends, what is coming by when it starts, what is over with the last first.
  int get _moment => switch (when) {
        _When.now => ends?.millisecondsSinceEpoch ?? 1 << 52,
        _When.coming => starts!.millisecondsSinceEpoch,
        _When.over => -ends!.millisecondsSinceEpoch,
      };
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.section, required this.offer});

  final ThemeSectionSchema section;
  final _Offer offer;

  /// What a picture looks like without its colours.
  static const ColorFilter _grey = ColorFilter.matrix([
    .2126, .7152, .0722, 0, 0, //
    .2126, .7152, .0722, 0, 0, //
    .2126, .7152, .0722, 0, 0, //
    0, 0, 0, .6, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final look = style.look;
    final side = SectionSide.of(section.settings);
    final card = offer.card;
    final title = card.string('title');
    final body = card.string('body');
    final ground = style.color(card.string('background'));
    final ink = ground == null ? null : style.inkOn(ground);
    final isOver = offer.when == _When.over;
    final link = isOver
        ? null
        : ThemeButton.of(context, card,
            usual: 'read_more', kind: ThemeButtonKind.quiet, color: ink);
    final picture = card.string('image') == null
        ? null
        : AspectRatio(
            aspectRatio: 3 / 2,
            child: ThemePicture(settings: card, section: section.settings),
          );

    return Container(
      decoration: ground == null
          ? PaneDecoration.of(look)
          : BoxDecoration(color: ground, borderRadius: look.cardCorners),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (picture != null)
          isOver ? ColorFiltered(colorFilter: _grey, child: picture) : picture,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: side.cross,
              children: [
                _when(context, style, ground: ground, ink: ink),
                const SizedBox(height: 12),
                if (title != null)
                  Text(title,
                      textDirection: directionOf(title),
                      textAlign: side.linesIn(context),
                      style: TextStyle(
                          color: ink ?? style.textPrimary,
                          fontSize: 19,
                          height: 1.3,
                          fontWeight: look.typography.headingWeight)),
                if (body != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(body,
                        textDirection: directionOf(body),
                        textAlign: side.linesIn(context),
                        style: TextStyle(
                            color: ink ?? style.mutedText,
                            fontSize: 16,
                            height: look.typography.lineHeight)),
                  ),
                if (link != null) ...[const Spacer(), link],
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _when(BuildContext context, ThemeStyle style,
      {Color? ground, Color? ink}) {
    String said(String words, String when) => [
          getTranslated(words, context),
          offer.card.string(when)
        ].nonNulls.join(' ');

    Widget mark(String words, {required Color color, Color? fill}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: fill ?? color),
          ),
          child: Text(words,
              style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.w700)),
        );

    final palette = style.look.palette;
    return switch (offer.when) {
      _When.now => Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            mark(getTranslated('on_now', context) ?? '',
                color: ground ?? palette.onPrimary,
                fill: ink ?? palette.primary),
            if (offer.ends != null)
              Text(said('until', 'ends_said'),
                  style:
                      TextStyle(color: ink ?? style.mutedText, fontSize: 14)),
          ],
        ),
      _When.coming =>
        mark(said('coming_on', 'starts_said'), color: ink ?? style.textPrimary),
      _When.over => mark(getTranslated('this_offer_is_over', context) ?? '',
          color: ink ?? style.mutedText),
    };
  }
}
