import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/department_place.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a department is called, under the ones it lies in. Each of those leads to its own page, so that whoever came from a picture or a
/// link can go up. A department without parts has its photograph beside its name, as it has no doors to show it on.
class DepartmentName extends StatelessWidget {
  const DepartmentName(this.name, {super.key, required this.place});

  final String name;
  final DepartmentPlace? place;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final above = place?.above ?? const <Department>[];
    final photo = _photoOf(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 16, 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (above.isNotEmpty)
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                  for (final one in above) ...[
                    _Above(one),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(forwardChevron(context),
                          size: 12, color: look.palette.mutedText),
                    ),
                  ],
                ]),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: directionOf(name),
                textAlign: beginningOf(context),
                style: tajawalBlack.copyWith(
                    fontSize: 34, height: 1.25, color: look.palette.text),
              ),
            ],
          ),
        ),
        if (photo != null) ...[
          const SizedBox(width: 16),
          LavkooNiche(
            width: 108,
            height: 136,
            child: LavkooPictureOrLetter(name: name, picture: photo),
          ),
        ],
      ]),
    );
  }

  String? _photoOf(BuildContext context) {
    final place = this.place;
    if (place == null || place.parts.isNotEmpty) return null;
    final hasBanner =
        context.watch<CategoryController>().getBannerForCategory(place.here.id);

    return hasBanner == null ? place.here.picture : null;
  }
}

class _Above extends StatelessWidget {
  const _Above(this.one);

  final Department one;

  @override
  Widget build(BuildContext context) => LavkooPress(
        outline: RoundOutline.all(12),
        onTap: () => RouterHelper.getBrandCategoryRoute(
            action: RouteAction.push,
            isBrand: false,
            id: one.id,
            name: one.name),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(
            widthFactor: 1,
            child: Text(one.name,
                textDirection: directionOf(one.name),
                style: textBold.copyWith(
                    fontSize: 15,
                    color: LavkooLook.of(context).garden.sandText)),
          ),
        ),
      );
}
