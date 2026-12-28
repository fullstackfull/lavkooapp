import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The brands as a register: a letter, large in the margin, and beside it every name that begins with it. They come in the order of their
/// names.
class BrandRegister extends StatelessWidget {
  const BrandRegister({super.key, required this.brands, required this.onOpen});

  final List<BrandModel> brands;
  final ValueChanged<BrandModel> onOpen;

  static const double _margin = 64;

  /// All forms of alef are filed under one letter. Bare, that would look like a stroke in the margin.
  static const _bareAlef = 'ا';
  static const _alef = 'أ';

  static String _letterOf(BrandModel brand) {
    final filed = brand.filedUnder;
    final letter = filed.isEmpty ? '' : filed.characters.first.toUpperCase();

    return letter == _bareAlef ? _alef : letter;
  }

  @override
  Widget build(BuildContext context) {
    final letters = <(String, List<BrandModel>)>[];
    for (final brand in brands) {
      final letter = _letterOf(brand);
      if (letters.isEmpty || letters.last.$1 != letter) {
        letters.add((letter, []));
      }
      letters.last.$2.add(brand);
    }
    final look = LavkooLook.of(context);

    return SliverList.separated(
      itemCount: letters.length,
      separatorBuilder: (_, __) => Padding(
        padding: const EdgeInsetsDirectional.only(start: _margin, end: 16),
        child: Divider(height: 25, thickness: 1, color: look.garden.line),
      ),
      itemBuilder: (context, index) {
        final (letter, names) = letters[index];

        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: _margin,
            child: ExcludeSemantics(
              child: Text(letter,
                  textAlign: TextAlign.center,
                  style: tajawalBlack.copyWith(
                      fontSize: 40, height: 1.3, color: look.garden.sandText)),
            ),
          ),
          Expanded(
            child: Column(children: [
              for (final brand in names)
                _Entry(brand: brand, onTap: () => onOpen(brand)),
            ]),
          ),
        ]);
      },
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.brand, required this.onTap});

  final BrandModel brand;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final name = brand.name ?? '';
    final count = brand.brandProductsCount ?? 0;

    return LavkooPress(
      onTap: onTap,
      outline: RoundOutline.all(16),
      label: name,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 16, 6),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  textDirection: directionOf(name),
                  style: textBold.copyWith(
                      fontSize: 17, height: 1.35, color: palette.text)),
              if (count > 0)
                Text(countedWords(context, count, 'items'),
                    style: textRegular.copyWith(
                        fontSize: 13, height: 1.5, color: palette.mutedText)),
            ]),
          ),
          const SizedBox(width: 12),
          SizedBox.square(
            dimension: 58,
            child: LavkooWindow(
              outline: RoundOutline.all(14),
              child: LavkooMarkPlate(
                  name: name, mark: brand.displayImageUrl, air: 3),
            ),
          ),
          const SizedBox(width: 10),
          Icon(forwardChevron(context), size: 20, color: palette.mutedText),
        ]),
      ),
    );
  }
}
