import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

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

    final ground = style.color(settings.string('background')) ?? style.primary;
    final ink = style.color(settings.string('text_color')) ??
        // On a bar of the look's own colour, the letters the look puts on it.
        (settings.string('background') == null
            ? style.look.palette.onPrimary
            : Colors.white);
    final words = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeEight,
      ),
      child: Text(
        settings.string('text')!,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: ink,
          fontSize: Dimensions.fontSizeSmall,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final message = _actions.isNavigable(action)
        ? InkWell(onTap: () => _actions.go(context, action), child: words)
        : words;

    return SectionPart(
      child: _Announcement(
        key: ValueKey('${section.uuid} ${settings.string('text')}'),
        ground: ground,
        ink: ink,
        isDismissible: settings.flag('dismissible', false),
        child: message,
      ),
    );
  }
}

/// The bar, which a customer may put away where its merchant lets them. It stays away until the app
/// is opened again, or until it says something else.
class _Announcement extends StatefulWidget {
  const _Announcement({
    required ValueKey<String> super.key,
    required this.ground,
    required this.ink,
    required this.isDismissible,
    required this.child,
  });

  final Color ground;
  final Color ink;
  final bool isDismissible;
  final Widget child;

  @override
  State<_Announcement> createState() => _AnnouncementState();
}

class _AnnouncementState extends State<_Announcement> {
  static final Set<Key> _putAway = {};

  @override
  Widget build(BuildContext context) {
    if (widget.isDismissible && _putAway.contains(widget.key)) {
      return const SizedBox.shrink();
    }

    return Material(
      color: widget.ground,
      child: SizedBox(
        width: double.infinity,
        child: !widget.isDismissible
            ? widget.child
            : Row(children: [
                // As wide as the button, so the words stay in the middle of the bar.
                const SizedBox(width: kMinInteractiveDimension),
                Expanded(child: widget.child),
                IconButton(
                  onPressed: () =>
                      setState(() => _putAway.add(widget.key!)),
                  tooltip: getTranslated('close', context),
                  icon: Icon(Icons.close_rounded, size: 18, color: widget.ink),
                ),
              ]),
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
