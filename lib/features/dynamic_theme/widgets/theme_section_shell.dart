import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_lead.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The frame every section shares: background, spacing, box, width, motion, and an optional heading.
///
/// Written once because these are the settings the builder puts on EVERY section — a merchant who
/// sets `padding_top` on a product rail expects it to behave exactly as it does on a banner row.
/// A renderer that drew its own padding would be the reason two sections with identical settings
/// look different, and that is the kind of inconsistency a builder makes very visible.
class ThemeSectionShell extends StatelessWidget {
  const ThemeSectionShell({
    super.key,
    required this.section,
    required this.child,
    this.trailing,
    this.lead,
    this.mark,
    this.usualTitle,
    this.usualEyebrow,
    this.hasHeading = true,
    this.isCentred = false,
    this.hasParts = false,
  });

  final ThemeSectionSchema section;
  final Widget child;

  /// What stands above the heading, such as the banner of the category it is about.
  final Widget? lead;

  /// A picture before the heading, such as the door of the department it is about. The link to all of it then stands under the words.
  final Widget? mark;

  /// The title of a section its merchant gave none.
  final String? usualTitle;

  /// The small line above it, where its merchant wrote none.
  final String? usualEyebrow;

  /// A "view all" affordance or similar, aligned with the heading.
  final Widget? trailing;

  /// False for a section whose words are its own drawing, and not a heading above it.
  final bool hasHeading;

  /// Whether the heading stands in the middle unless its merchant put it at the far end.
  final bool isCentred;

  /// Whether [child] wraps each thing it holds in a [SectionPart].
  final bool hasParts;

  /// The words that stand above it, or null where none do.
  String? get written => hasHeading ? section.title ?? usualTitle : null;

  /// What a side measures until a merchant moves it. The look then says how far apart the sections
  /// of a phone's page stand.
  static const int _untouched = 40;

  /// Whether a section with [settings] stands on the page itself, as wide as it and without air of its own above it.
  static bool isBare(ThemeSettings settings) =>
      settings.string('frame') != 'box' &&
      settings.string('width') != 'narrow' &&
      settings.string('background') == null &&
      settings.integer('padding_top', _untouched) == _untouched;

  /// The air around a box, and the air inside it above and below what it holds.
  static const double _aroundBox = 12;
  static const double _insideBox = 18;

  /// How wide a narrow section grows on a wide screen, as on the website.
  static const double _narrow = 820;

  /// The kinds whose heading, where it stands in the middle, has a short line of the brand under it.
  static const Set<String> _ruled = {
    'testimonials',
    'stats_bar',
    'before_after',
    'category_grid',
  };

  String _alignment(ThemeSettings settings) {
    final asked = settings.string('alignment') ?? 'start';
    return isCentred && asked == 'start' ? 'center' : asked;
  }

  static double _side(LavkooLook look, ThemeSettings settings, String key) {
    final asked = settings.integer(key, _untouched);
    return asked == _untouched
        ? look.layout.sectionSpacing / 2
        : asked.clamp(0, 240).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final style = ThemeStyle.of(context);
    final look = style.look;
    final isBoxed = settings.string('frame') == 'box';
    final hasOwnColours =
        const {'light', 'dark', 'brand'}.contains(settings.string('section_scheme'));

    final asked = style.color(settings.string('background'));
    final band = (isBoxed ? null : asked) ??
        (hasOwnColours ? look.palette.background : null);
    final title = written;
    final eyebrow = hasHeading ? section.eyebrow ?? usualEyebrow : null;
    final subtitle = hasHeading ? section.subtitle : null;

    final page = MediaQuery.sizeOf(context);
    final widest = settings.string('width') == 'narrow'
        ? math.min(page.width, _narrow)
        : page.width;
    final inside = isBoxed ? widest - _aroundBox * 2 : widest;

    // A look whose banners go from edge to edge, but for one that stands in a box.
    final isBare = settings.string('width') == 'full' ||
        !isBoxed &&
            !look.components.bannerIsSoft &&
            const {'split_banner', 'banner_strip'}.contains(section.type);

    final whole = SectionParts(
      hasParts: hasParts,
      // A section can carry its "view all" link without a title — the storefront draws that head
      // row too, and dropping it here would leave the app's rail with no way past the merchant's
      // limit.
      heading:
          title == null &&
                  eyebrow == null &&
                  subtitle == null &&
                  mark == null &&
                  trailing == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(
                    left: Dimensions.paddingSizeDefault,
                    right: Dimensions.paddingSizeDefault,
                    bottom: 18,
                  ),
                  child: _Heading(
                    eyebrow: eyebrow,
                    title: title,
                    subtitle: subtitle,
                    alignment: _alignment(settings),
                    hasRule: _ruled.contains(section.type),
                    headingStyle: settings.string('heading_style') ?? 'standard',
                    trailing: trailing,
                    mark: mark,
                  ),
                ),
      body: SectionEdge(
        isBare: isBare,
        child: child,
      ),
      frame: (inside) {
        final held = lead == null
            ? inside
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [SectionEdge(isBare: isBare, child: lead!), inside],
              );
        return isBoxed
            ? _Box(settings: settings, background: asked, child: held)
            : held;
      },
    );

    return Container(
      width: double.infinity,
      color: band,
      padding: EdgeInsets.only(
        top: LavkooLead.of(context) == null
            ? _side(look, settings, 'padding_top')
            : 0,
        bottom: _side(look, settings, 'padding_bottom'),
      ),
      child: inside == page.width
          ? whole
          : Center(
              child: SizedBox(
                width: inside,
                // What measures itself by the page is given the part of it that it stands in.
                child: MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(size: Size(inside, page.height)),
                  child: whole,
                ),
              ),
            ),
    );
  }
}

/// Whether the pictures, the cards and the rows of a section reach the edge of the screen.
///
/// Its words never do: letters against the edge of a phone cannot be read.
class SectionEdge extends InheritedWidget {
  const SectionEdge({super.key, required this.isBare, required super.child});

  final bool isBare;

  /// The air beside what a section shows, which is [usual] unless the merchant asked for none.
  static double of(BuildContext context,
      [double usual = Dimensions.paddingSizeDefault]) {
    final edge = context.dependOnInheritedWidgetOfExactType<SectionEdge>();
    return edge?.isBare ?? false ? 0 : usual;
  }

  @override
  bool updateShouldNotify(SectionEdge old) => old.isBare != isBare;
}

/// The box a section stands in on the page.
class _Box extends StatelessWidget {
  const _Box(
      {required this.settings, required this.background, required this.child});

  final ThemeSettings settings;
  final Color? background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;
    final palette = look.palette;
    final corners = BorderRadius.circular(settings
        .integer('frame_radius', look.glass.radius.round())
        .clamp(0, 60)
        .toDouble());
    final line = switch (settings.string('frame_border')) {
      'line' => Border.all(
          color: palette.border, width: math.max(1, look.shape.borderWidth)),
      'accent' => Border.all(color: palette.accent, width: 2),
      _ => null,
    };
    final shadow = switch (settings.string('frame_shadow')) {
      'soft' => look.softShadow(math.max(.4, look.shape.shadow)),
      'deep' => look.softShadow(1, lift: 1.7),
      _ => const <BoxShadow>[],
    };
    final held = Padding(
      padding: const EdgeInsets.symmetric(
          vertical: ThemeSectionShell._insideBox),
      child: child,
    );
    final isGlass = settings.string('section_glass') == 'glass';

    return Container(
      decoration: BoxDecoration(borderRadius: corners, boxShadow: shadow),
      foregroundDecoration: BoxDecoration(borderRadius: corners, border: line),
      child: isGlass
          ? LavkooGlass(
              look: look, place: GlassPlace.hero, corners: corners, child: held)
          : ClipRRect(
              borderRadius: corners,
              child: ColoredBox(
                  color: background ?? palette.surface, child: held),
            ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.alignment,
    required this.headingStyle,
    required this.trailing,
    required this.mark,
    this.hasRule = false,
  });

  final Widget? mark;

  /// Whether a line stands under the title where it is in the middle.
  final bool hasRule;

  final String? eyebrow;
  final String? title;
  final String? subtitle;
  final String alignment;

  /// The merchant's heading voice: `standard` is the working head every rail wears, `editorial`
  /// is the big centred statement for a moment that deserves one, `compact` is a quiet one-liner
  /// for supporting content. Same fields, three registers — not three layouts to maintain.
  final String headingStyle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editorial = headingStyle == 'editorial';
    final compact = headingStyle == 'compact';
    final centred = editorial || alignment == 'center';
    final atEnd = !centred && alignment == 'end';
    final aligned = centred
        ? TextAlign.center
        : atEnd
            ? endOf(context)
            : beginningOf(context);

    final heading =
        LavkooLook.of(context).typography.headingWeight;

    final titleStyle = editorial
        ? theme.textTheme.headlineSmall?.copyWith(
            fontSize: 26, fontWeight: heading, height: 1.3, letterSpacing: 0)
        : compact
            ? theme.textTheme.titleMedium?.copyWith(
                fontSize: 17, fontWeight: heading, height: 1.3)
            : theme.textTheme.titleLarge?.copyWith(
                fontSize: 24, fontWeight: heading, height: 1.3, letterSpacing: 0);

    final words = Column(
      crossAxisAlignment:
          centred
              ? CrossAxisAlignment.center
              : atEnd
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
      children: [
        if (eyebrow != null && !compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              eyebrow!,
              textDirection: directionOf(eyebrow!),
              textAlign: aligned,
              style: theme.textTheme.labelSmall?.copyWith(
                color: LavkooLook.of(context).palette.mutedText,
                fontSize: 14,
                letterSpacing: 0,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        if (title != null)
          Text(
            title!,
            textDirection: directionOf(title!),
            textAlign: aligned,
            style: titleStyle,
          ),
        if (title != null && hasRule && centred && !compact)
          Container(
            width: 64,
            height: 3,
            margin: const EdgeInsets.only(top: 14, bottom: 2),
            decoration: BoxDecoration(
              color: LavkooLook.of(context).palette.primary,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        if (subtitle != null && !compact)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              subtitle!,
              textDirection: directionOf(subtitle!),
              textAlign: aligned,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.hintColor,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
      ],
    );

    final text = mark == null
        ? words
        : Row(mainAxisSize: MainAxisSize.min, children: [
            mark!,
            const SizedBox(width: 18),
            Flexible(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    words,
                    if (trailing case final trailing?) ...[
                      const SizedBox(height: 8),
                      trailing,
                    ],
                  ]),
            ),
          ]);

    if (trailing == null || mark != null) {
      return centred ? Center(child: text) : text;
    }

    // A heading that does not begin its row has its link beneath it: beside it, the two would
    // fight for the row, and a centred one would not stand in the middle.
    if (centred || atEnd) {
      return Column(
        crossAxisAlignment:
            centred ? CrossAxisAlignment.center : CrossAxisAlignment.end,
        children: [text, const SizedBox(height: 4), trailing!],
      );
    }

    // The link is beside the title where both have room, and beneath it where they have not.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [text, trailing!],
      ),
    );
  }
}
