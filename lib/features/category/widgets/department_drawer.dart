import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/category/widgets/category_hero_widget.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A drawer in the cabinet of the shop. Its front says what is in it; pulled out it shows the parts of the department, what its merchant
/// has hung over it and the first of its products.
class DepartmentDrawer extends StatelessWidget {
  const DepartmentDrawer({
    super.key,
    required this.department,
    required this.isOpen,
    required this.onPull,
  });

  final CategoryModel department;
  final bool isOpen;
  final VoidCallback onPull;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return LavkooPane(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(
          LavkooPage.gutter, 0, LavkooPage.gutter, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Front(department: department, isOpen: isOpen, onPull: onPull),
        LavkooFollow(
          to: isOpen ? 1 : 0,
          time: motion.distance > 0 ? motion.duration : Duration.zero,
          builder: (context, out, _) => out <= 0 && !isOpen
              ? const SizedBox.shrink()
              : ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: out.clamp(0.0, 1.0).toDouble(),
                    child: _Inside(department),
                  ),
                ),
        ),
      ]),
    );
  }
}

class _Front extends StatelessWidget {
  const _Front(
      {required this.department, required this.isOpen, required this.onPull});

  final CategoryModel department;
  final bool isOpen;
  final VoidCallback onPull;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final name = department.name ?? '';
    final parts = oneAfterAnother(context, [
      for (final part in department.subCategories ?? const <SubCategory>[])
        if (part.name case final words? when words.isNotEmpty) words
    ]);

    return LavkooPress(
      onTap: onPull,
      outline: RoundOutline(look.cardCorners),
      isSelected: isOpen,
      gives: .985,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 10),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: directionOf(name),
                    style: tajawalHeavy.copyWith(
                        fontSize: 21, height: 1.3, color: look.palette.text),
                  ),
                  if (parts.isNotEmpty)
                    Text(
                      parts,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textRegular.copyWith(
                          fontSize: 14,
                          height: 1.5,
                          color: look.palette.mutedText),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            LavkooWindow(
              outline: RoundOutline.all(16),
              child: SizedBox(
                width: 92,
                height: 72,
                child: LavkooPictureOrLetter(
                    name: name, picture: department.displayImageUrl),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          const _Handle(),
        ]),
      ),
    );
  }
}

/// What a drawer is pulled out by.
class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;

    return Container(
      width: 46,
      height: 6,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [garden.sandBright, garden.sand],
        ),
        boxShadow: [
          BoxShadow(
              color: garden.shade, blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
    );
  }
}

/// Asks for its first products when it is pulled out for the first time.
class _Inside extends StatefulWidget {
  const _Inside(this.department);

  final CategoryModel department;

  @override
  State<_Inside> createState() => _InsideState();
}

class _InsideState extends State<_Inside> {
  late final NarrowedProducts _products;

  static const int _atOnce = 8;
  static const double _card = 164;
  static const double _whileTheyCome = 292;

  @override
  void initState() {
    super.initState();
    _products = NarrowedProducts(
      (_, __, offset) => context.read<ProductController>().productsOf(
          isBrand: false, id: widget.department.id!, offset: offset),
      storefrontChangeNotifier: context.read<StorefrontChangeNotifier?>(),
    )..addListener(_redraw);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _products.askFor();
    });
  }

  @override
  void dispose() {
    _products.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  void _open({int? id, String? name}) {
    final department = widget.department;
    RouterHelper.getBrandCategoryRoute(
      action: RouteAction.push,
      isBrand: false,
      id: id ?? department.id,
      name: name ?? department.name,
      bannerImageUrl: context
          .read<CategoryController>()
          .getBannerForCategory(department.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final department = widget.department;
    final parts = department.subCategories ?? const <SubCategory>[];
    final motion = LavkooMotion.of(context);

    return DecoratedBox(
      decoration:
          BoxDecoration(color: LavkooLook.of(context).garden.strongFill),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 18),
        CategoryHeroWidget(
            categoryId: department.id,
            categoryName: department.name,
            initialImage: department.bannerFullUrl?.path),
        if (parts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: LavkooArchRow(
              count: parts.length,
              arch: (index, width) => LavkooArch(
                name: parts[index].name ?? '',
                picture: parts[index].displayImageUrl,
                width: width,
                onTap: () =>
                    _open(id: parts[index].id, name: parts[index].name),
              ),
            ),
          ),
        LavkooGrows(
          duration: motion.distance > 0 ? motion.duration : Duration.zero,
          curve: motion.curve,
          alignment: Alignment.topCenter,
          child: _first(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          child: CustomButton(
              isBorder: true,
              buttonText: getTranslated('VIEW_ALL', context),
              onTap: _open),
        ),
      ]),
    );
  }

  Widget _first(BuildContext context) {
    if (_products.isAsking || !_products.hasCome) {
      return SizedBox(
        width: double.infinity,
        height: _products.isUnanswered ? 0 : _whileTheyCome,
        child: LavkooBones(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, __) => LavkooBone(
                width: _card,
                height: _whileTheyCome,
                outline: RoundOutline(LavkooLook.of(context).cardCorners)),
          ),
        ),
      );
    }
    if (_products.products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Text(getTranslated('no_products_in_this_category', context)!,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
                fontSize: 15,
                height: 1.6,
                color: LavkooLook.of(context).palette.mutedText)),
      );
    }

    return LavkooRail(
        products: _products.products.take(_atOnce).toList(), width: _card);
  }
}
