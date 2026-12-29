import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/widgets/department_doors.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shade_under_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

const ThemeActionResolver _actions = ThemeActionResolver();

/// The door of the department a section shows, beside its heading.
class DepartmentEntrance extends StatelessWidget {
  const DepartmentEntrance({super.key, required this.section});

  /// The door of [section], or null where it is about no department, or the banner of the department stands over it.
  static Widget? of(ThemeSectionSchema section) =>
      section.type != 'category_showcase' ||
              _idOf(section) == 0 ||
              GateOfDepartment.of(section) != null
          ? null
          : DepartmentEntrance(section: section);

  static int _idOf(ThemeSectionSchema section) =>
      section.viewAll.id ?? section.settings.integer('category_id', 0);

  final ThemeSectionSchema section;

  static const Size _size = Size(112, 142);

  @override
  Widget build(BuildContext context) {
    final name = section.viewAll.label ?? section.title ?? '';
    final canOpen = _actions.isNavigable(section.viewAll);

    return SizedBox(
      width: _size.width,
      child: LavkooPress(
        outline: const DoorOutline(),
        gives: .97,
        label: name,
        onTap: canOpen ? () => _actions.go(context, section.viewAll) : null,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox.fromSize(
            size: _size,
            child: LavkooWindow(
              outline: const DoorOutline(),
              child: LavkooPictureOrLetter(
                name: name,
                picture: context
                    .watch<CategoryController?>()
                    ?.pictureOf(_idOf(section)),
              ),
            ),
          ),
          const LightOnTheFloor(),
        ]),
      ),
    );
  }
}

/// What lies inside the department a section shows, each a door on the same floor.
class InnerDoors extends StatelessWidget {
  const InnerDoors({super.key, required this.section});

  final ThemeSectionSchema section;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final inner = settings.flag('sub_categories', true)
        ? settings
            .part('showcase')
            .parts('sub_categories')
            .where((category) => category.string('name') != null)
            .toList(growable: false)
        : const <ThemeSettings>[];
    if (inner.isEmpty) return const SizedBox.shrink();
    final shop = context.watch<CategoryController?>();
    final names = LavkooArch.highestOf(
        context, [for (final category in inner) category.string('name')!],
        style: DepartmentDoor.nameStyle,
        width: DepartmentDoor.narrow,
        maxLines: 2);

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Stack(children: [
        Positioned(
          left: 0,
          right: 0,
          top: DepartmentDoor.low,
          child: ColoredBox(
            color: LavkooLook.of(context).garden.strongLine,
            child: const SizedBox(height: 1),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (index, category) in inner.indexed)
              Padding(
                padding:
                    EdgeInsetsDirectional.only(start: index > 0 ? _gap : 0),
                child: SectionPart(
                  index: index,
                  child: DepartmentDoor(
                    name: category.string('name')!,
                    picture: shop?.pictureOf(category.integer('id', 0)),
                    nameHeight: names,
                    isAjar: true,
                    onTap: () => _actions.go(
                      context,
                      ThemeAction(
                        type: 'category',
                        id: category.integer('id', 0),
                        slug: category.string('slug'),
                        label: category.string('name'),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// The banner of the department a section shows, as the gate it is gone into by: it stands on the floor above the section's own heading,
/// and its light falls before it.
class GateOfDepartment extends StatelessWidget {
  const GateOfDepartment(
      {super.key, required this.section, required this.picture});

  /// The banner of [section], or null where it is about no category, or its category has none.
  static Widget? of(ThemeSectionSchema section) {
    final banner = section.settings.part('showcase').part('banner');
    final picture = banner.string('image_mobile') ?? banner.string('image');

    return section.type != 'category_showcase' ||
            picture == null ||
            !section.settings.flag('banner', true)
        ? null
        : GateOfDepartment(section: section, picture: picture);
  }

  final ThemeSectionSchema section;
  final String picture;

  static const BorderRadius _gate =
      BorderRadius.vertical(top: Radius.circular(44));

  @override
  Widget build(BuildContext context) {
    final edge = SectionEdge.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(edge, 0, edge, 8),
      child: Column(children: [
        _banner(
            context,
            section.settings.part('showcase').part('banner'),
            edge > 0 && LavkooLook.of(context).components.bannerIsSoft
                ? _gate
                : BorderRadius.zero),
        const LightOnTheFloor(height: 26),
      ]),
    );
  }

  /// The banner at the proportions it was drawn in, since it may carry its own words, with what the
  /// merchant wrote beside it on its foot.
  Widget _banner(
      BuildContext context, ThemeSettings banner, BorderRadius corners) {
    final style = ThemeStyle.of(context);
    final link = banner.string('link');
    final action = !banner.action.isNone
        ? banner.action
        : link == null
            ? section.viewAll
            : ThemeAction(type: 'url', url: link);
    final title = banner.string('title');
    final subtitle = banner.string('subtitle');
    final button = banner.string('button_text');
    final hasWords = title != null || subtitle != null || button != null;

    Widget line(String words, double size, FontWeight weight) => Text(words,
        textDirection: directionOf(words),
        textAlign: beginningOf(context),
        style: TextStyle(
            color: Colors.white,
            fontSize: size,
            height: 1.4,
            fontWeight: weight));

    final drawn = ClipRRect(
      borderRadius: corners,
      child: ColoredBox(
        // Where large letters need more room than the picture has.
        color: hasWords ? LavkooEmergingPicture.night : style.surface,
        child: Stack(
          alignment: AlignmentDirectional.bottomStart,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: 72,
                  maxHeight: MediaQuery.sizeOf(context).width * 1.2),
              child: Semantics(
                image: true,
                label: title ?? section.title,
                child: CustomImageWidget(
                    image: picture,
                    fit: BoxFit.fitWidth,
                    width: double.infinity),
              ),
            ),
            if (hasWords)
              ShadeUnderWords(
                reach: .5,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null) line(title, 20, FontWeight.w800),
                      if (subtitle != null) line(subtitle, 14, FontWeight.w400),
                      if (button != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: line(button, 14, FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return !_actions.isNavigable(action)
        ? drawn
        : InkWell(
            borderRadius: corners,
            onTap: () => _actions.go(context, action),
            child: drawn,
          );
  }
}
