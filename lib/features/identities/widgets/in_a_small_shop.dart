import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/domain/small_shops.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/signature_theme.dart';

/// Stands around the products of a small shop: the page of one that is opened from here leads back to it.
class InASmallShop extends InheritedWidget {
  const InASmallShop({super.key, required this.slug, required super.child});

  final String slug;

  static String? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<InASmallShop>()?.slug;

  @override
  bool updateShouldNotify(InASmallShop old) => old.slug != slug;
}

/// Everything inside wears the look of a small shop, by day and by night. Where [slug] names none that is open, all stays as it is.
class WearsASmallShop extends StatefulWidget {
  const WearsASmallShop({super.key, required this.slug, required this.child});

  final String? slug;
  final Widget child;

  @override
  State<WearsASmallShop> createState() => _WearsASmallShopState();
}

class _WearsASmallShopState extends State<WearsASmallShop> {
  ThemeData? _theme;
  (LavkooLook, SmallShop, String)? _madeOf;

  ThemeData _themeOf(BuildContext context, SmallShop shop) {
    final own = LavkooLook.of(context);
    final language = Localizations.localeOf(context).languageCode;
    if (_madeOf case (final look, final before, final words)
        when look == own && identical(before, shop) && words == language) {
      return _theme!;
    }
    _madeOf = (own, shop, language);
    final Experience worn = own.experience.wearing(shop.look);
    return _theme = signatureTheme(LavkooLook(worn, own.brightness),
        languageCode: language);
  }

  @override
  Widget build(BuildContext context) => widget.slug == null
      ? widget.child
      : ValueListenableBuilder(
          valueListenable: SmallShops.changes,
          builder: (context, _, child) {
            final shop = SmallShops.of(widget.slug);
            final theme = shop == null || shop.look.isEmpty
                ? Theme.of(context)
                : _themeOf(context, shop);

            return Theme(
              data: theme,
              child: Builder(
                builder: (context) {
                  final look = LavkooLook.of(context);
                  return LavkooToTheEdge(
                    color: look.garden.ground.last,
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: look.palette.text),
                      child: child!,
                    ),
                  );
                },
              ),
            );
          },
          child: widget.child,
        );
}
