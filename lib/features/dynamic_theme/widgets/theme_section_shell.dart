import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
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
    this.mark,
    this.usualTitle,
    this.hasHeading = true,
    this.hasParts = false,
  });

  final ThemeSectionSchema section;
  final Widget child;

  /// A small picture before the heading, such as the mark of the brand it is about.
  final Widget? mark;

  /// The title of a section its merchant gave none.
  final String? usualTitle;

  /// A "view all" affordance or similar, aligned with the heading.
  final Widget? trailing;

  /// False for a section whose words are its own drawing, and not a heading above it.
  final bool hasHeading;

  /// Whether [child] wraps each thing it holds in a [SectionPart].
  final bool hasParts;

  /// What a side measures until a merchant moves it. The look then says how far apart the sections
  /// of a phone's page stand.
  static const int _untouched = 40;

  /// The air around a box, and the air inside it above and below what it holds.
  static const double _aroundBox = 12;
  static const double _insideBox = 18;

  /// How wide a narrow section grows on a wide screen, as on the website.
  static const double _narrow = 820;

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

    // The flash deal reads as a MOMENT, not another white band: with no merchant background it
    // sits on a soft brand wash — the one deliberate interruption in the page's rhythm.
    final asked = style.color(settings.string('background'));
    final band = (isBoxed ? null : asked) ??
        (hasOwnColours
            ? look.palette.background
            : section.type == 'flash_deal' && !isBoxed
                ? style.primary.withValues(alpha: .05)
                : null);
    final title = hasHeading ? section.title ?? usualTitle : null;
    final eyebrow = hasHeading ? section.eyebrow : null;
    final subtitle = hasHeading ? section.subtitle : null;

    final page = MediaQuery.sizeOf(context);
    final widest = settings.string('width') == 'narrow'
        ? math.min(page.width, _narrow)
        : page.width;
    final inside = isBoxed ? widest - _aroundBox * 2 : widest;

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
                    bottom: 12,
                  ),
                  child: _Heading(
                    eyebrow: eyebrow,
                    title: title,
                    subtitle: subtitle,
                    alignment: settings.string('alignment') ?? 'start',
                    headingStyle: settings.string('heading_style') ?? 'standard',
                    trailing: trailing,
                    mark: mark,
                  ),
                ),
      body: SectionEdge(
        isBare: settings.string('width') == 'full' ||
            // A look whose banners go from edge to edge, but for one that stands in a box.
            !isBoxed &&
                !look.components.bannerIsSoft &&
                const {'split_banner', 'banner_strip'}.contains(section.type),
        child: child,
      ),
      frame: (inside) => isBoxed
          ? _Box(settings: settings, background: asked, child: inside)
          : inside,
    );

    return Container(
      width: double.infinity,
      color: band,
      padding: EdgeInsets.only(
        top: _side(look, settings, 'padding_top'),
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
  });

  final Widget? mark;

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
            ? TextAlign.end
            : TextAlign.start;

    final heading =
        LavkooLook.of(context).typography.headingWeight;

    final titleStyle = editorial
        ? theme.textTheme.headlineSmall?.copyWith(
            fontWeight: heading, height: 1.15, letterSpacing: -.3)
        : compact
            ? theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700, height: 1.15)
            : theme.textTheme.titleLarge?.copyWith(
                fontWeight: heading, height: 1.15, letterSpacing: -.2);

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
              eyebrow!.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: LavkooLook.of(context).palette.mutedText,
                letterSpacing: directionOf(eyebrow!) == TextDirection.rtl
                    ? 0
                    : 1.1,
                fontWeight: FontWeight.w700,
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
        if (subtitle != null && !compact)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              subtitle!,
              textDirection: directionOf(subtitle!),
              textAlign: aligned,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.hintColor,
                height: 1.3,
              ),
            ),
          ),
      ],
    );

    final text = mark == null
        ? words
        : Row(mainAxisSize: MainAxisSize.min, children: [
            mark!,
            const SizedBox(width: 12),
            Flexible(child: words),
          ]);

    if (trailing == null) {
      return centred ? Center(child: text) : text;
    }

    // What stands at the far end has no room beside it for the link, which goes beneath it.
    if (atEnd) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [text, const SizedBox(height: 4), trailing!],
      );
    }

    // The editorial head is a centred statement; its link sits beneath it rather than
    // fighting the big title for the same row.
    if (editorial) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [text, const SizedBox(height: 4), trailing!],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: text),
        trailing!,
      ],
    );
  }
}
