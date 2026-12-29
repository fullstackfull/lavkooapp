import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_reveal.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

/// How [settings] ask their section to come into place, or null where it follows the theme.
///
/// The server has checked every value; what cannot be read here is as if it were not asked for.
Arrival? arrivalOf(ThemeSettings settings) {
  final entrance = Entrance.values
      .where((entrance) => entrance.name == settings.string('section_motion'))
      .firstOrNull;
  if (entrance == null) return null;

  final time = settings.integer('motion_duration', 0);

  return Arrival(
    entrance: entrance,
    way: EntranceWay.of(settings.string('motion_direction')),
    power: switch (settings.string('motion_intensity')) {
      'gentle' => .5,
      'strong' => 1.8,
      _ => 1,
    },
    time: time <= 0 ? null : Duration(milliseconds: time.clamp(100, 2000)),
    wait: Duration(
        milliseconds: settings.integer('motion_delay', 0).clamp(0, 2000)),
    curve: ExperienceContract.easings[settings.string('motion_easing')],
    isAtOnce: settings.string('motion_trigger') == 'page_opens',
    isAgain: settings.string('motion_trigger') != 'page_opens' &&
        settings.string('motion_repeat') == 'every_time',
    isTogether: !settings.flag('motion_stagger', true),
  );
}

/// Where one section stands: in the look its merchant asked for this section alone, and with the
/// way its parts come into place.
///
/// A section that asks for nothing stands in the page exactly as it would without this.
class SectionStage extends StatelessWidget {
  const SectionStage({super.key, required this.section, required this.builder});

  final ThemeSectionSchema section;
  final Widget Function(BuildContext context, ThemeSectionSchema section)
      builder;

  @override
  Widget build(BuildContext context) {
    final page = LavkooLook.of(context);
    final settings = section.settings;
    final own = page.forSection(
      scheme: settings.string('section_scheme'),
      glass: settings.string('section_glass'),
      imageRatio: settings.string('image_ratio'),
    );
    // Whether the page is dark decides which picture is shown, as it does on the website: a
    // section on the brand's own colour in a page by daylight keeps the picture made for the day.
    final drawn = page.isDark ? section.inTheDark : section;

    Widget stage = Builder(builder: (context) => builder(context, drawn));
    if (arrivalOf(settings) case final arrival?) {
      stage = _Arriving(arrival: arrival, from: 0, child: stage);
    }
    if (own == page) return stage;

    final theme = signatureTheme(own,
        languageCode: Localizations.localeOf(context).languageCode);
    return Theme(
      data: theme,
      child: ThemeStyle(
        fallback: theme,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: own.palette.text),
          child: stage,
        ),
      ),
    );
  }
}

/// The night for a part of a section that stands on a stage, whatever the light of its page is.
class SectionNight extends StatelessWidget {
  const SectionNight({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LavkooNight(
        child: ThemeStyle(
          fallback: LavkooNight.themeOf(context),
          child: child,
        ),
      );
}

/// How the parts of a section come in, and how many came before the ones below here.
class _Arriving extends InheritedWidget {
  const _Arriving(
      {required this.arrival, required this.from, required super.child});

  /// Null once what holds them has come in with them.
  final Arrival? arrival;
  final int from;

  static _Arriving? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Arriving>();

  @override
  bool updateShouldNotify(_Arriving old) =>
      old.arrival != arrival || old.from != from;
}

/// One part of a section, which comes into place after the [index] parts before it.
///
/// Where the section follows the theme, or comes in as one, it is only its [child].
class SectionPart extends StatelessWidget {
  const SectionPart({super.key, this.index = 0, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final arriving = _Arriving.maybeOf(context);
    final arrival = arriving?.arrival;
    if (arrival == null) return child;

    return LavkooReveal.asked(
      arrival: arrival,
      index: arriving!.from + index,
      // What is inside arrives with it.
      child: _Arriving(arrival: null, from: 0, child: child),
    );
  }
}

/// The heading and the body of a section as they come in: one after the other, or, where the
/// merchant asked for that, as one.
class SectionParts extends StatelessWidget {
  const SectionParts({
    super.key,
    required this.heading,
    required this.body,
    required this.hasParts,
    required this.frame,
  });

  final Widget? heading;
  final Widget body;

  /// Whether [body] brings in what it holds itself, part by part.
  final bool hasParts;

  /// What stands around both, which arrives only with a section that comes as one.
  final Widget Function(Widget inside) frame;

  @override
  Widget build(BuildContext context) {
    final isTogether = _Arriving.maybeOf(context)?.arrival?.isTogether ?? false;
    final arrival = _Arriving.maybeOf(context)?.arrival;

    final after = heading == null ? 0 : 1;
    final body = arrival == null || isTogether
        ? this.body
        : hasParts
            ? _Arriving(arrival: arrival, from: after, child: this.body)
            : SectionPart(index: after, child: this.body);

    final whole = frame(Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading != null)
          isTogether ? heading! : SectionPart(child: heading!),
        body,
      ],
    ));

    return isTogether ? SectionPart(child: whole) : whole;
  }
}
