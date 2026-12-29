import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_lead.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The announcement bar: a thin message strip the merchant can put above everything.
///
/// Not wrapped in the section shell, deliberately. The shell exists to give content sections
/// consistent padding and a heading; a bar that adopted either would stop being a bar.
class AnnouncementSectionRenderer extends SectionRenderer {
  const AnnouncementSectionRenderer();

  static const ThemeActionResolver _actions = ThemeActionResolver();

  @override
  List<String> get types => const ['announcement_bar'];

  @override
  bool canRender(ThemeSectionSchema section) =>
      section.settings.string('text') != null;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) {
    final style = ThemeStyle.of(context);
    final settings = section.settings;
    final action = settings.action;

    // On the picture that leads the page it wears the night of that picture.
    final look = LavkooLead.of(context)?.look ?? style.look;
    final ground = style.color(settings.string('background'));
    final ink = style.color(settings.string('text_color')) ??
        (ground == null ? look.palette.text : style.inkOn(ground));
    final said = settings.string('text')!;
    final words = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Text(
        said,
        textDirection: directionOf(said),
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: ink,
          fontSize: 13,
          height: 1.35,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final message = _actions.isNavigable(action)
        ? InkWell(onTap: () => _actions.go(context, action), child: words)
        : words;

    return SectionPart(
      child: _Announcement(
        key: ValueKey('${section.uuid} $said'),
        ground: ground ??
            look.garden.paneOver.withValues(alpha: look.isDark ? .62 : .7),
        line: ground == null ? look.garden.line : null,
        ink: ink,
        isDismissible: settings.flag('dismissible', false),
        child: message,
      ),
    );
  }
}

/// The bar: a slip of glass over the page. A customer may put it away where its merchant lets them;
/// it stays away until the app is opened again, or until it says something else.
class _Announcement extends StatefulWidget {
  const _Announcement({
    required ValueKey<String> super.key,
    required this.ground,
    required this.line,
    required this.ink,
    required this.isDismissible,
    required this.child,
  });

  final Color ground;
  final Color? line;
  final Color ink;
  final bool isDismissible;
  final Widget child;

  @override
  State<_Announcement> createState() => _AnnouncementState();
}

class _AnnouncementState extends State<_Announcement> {
  static final Set<Key> _putAway = {};
  static const double _corners = 22;
  static const double _button = 44;

  @override
  Widget build(BuildContext context) {
    if (widget.isDismissible && _putAway.contains(widget.key)) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Material(
        color: widget.ground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_corners),
          side: widget.line == null
              ? BorderSide.none
              : BorderSide(color: widget.line!),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: double.infinity,
          child: !widget.isDismissible
              ? widget.child
              : Row(children: [
                  Expanded(child: widget.child),
                  SizedBox(
                    width: _button,
                    height: _button,
                    child: IconButton(
                      onPressed: () =>
                          setState(() => _putAway.add(widget.key!)),
                      tooltip: getTranslated('close', context),
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.close_rounded,
                          size: 18, color: widget.ink),
                    ),
                  ),
                ]),
        ),
      ),
    );
  }
}

/// Deliberate empty space between two sections.
///
/// The smallest possible renderer, and worth having: without it a merchant who wants breathing
/// room has to fake it by padding a neighbouring section, which then behaves differently the next
/// time that section is moved.
class SpacerSectionRenderer extends SectionRenderer {
  const SpacerSectionRenderer();

  @override
  List<String> get types => const ['spacer'];

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) {
    final height = section.settings.integer('height', 24).clamp(0, 400).toDouble();
    if (height == 0) return null;

    return Container(
      height: height,
      color: ThemeStyle.of(context).color(section.settings.string('background')),
    );
  }
}
