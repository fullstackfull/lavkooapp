import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/product_details/widgets/shade_pan.dart';
import 'package:syriapharmacy/features/product_details/widgets/shade_stroke.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Every shade of a product in its well of one palette, and the one that is looked at laid on above them. It answers the place of the
/// one that is chosen, and nothing when it is closed.
class EveryShadeSheet extends StatefulWidget {
  const EveryShadeSheet({super.key, required this.choice});

  /// What is chosen now: the shades are priced in the same options.
  final ProductChoice choice;

  static Future<int?> open(BuildContext context,
          {required ProductChoice choice}) =>
      showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => EveryShadeSheet(choice: choice),
      );

  @override
  State<EveryShadeSheet> createState() => _EveryShadeSheetState();
}

class _EveryShadeSheetState extends State<EveryShadeSheet> {
  late int _chosen = widget.choice.shade;
  final GlobalKey _chosenWell = GlobalKey();

  List<ColorModel> get _shades => widget.choice.product.colors!;

  late final bool _costDifferently = {
        for (var shade = 0; shade < _shades.length; shade++) _of(shade).price
      }.length >
      1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chosenWell.currentContext case final well?) {
        Scrollable.ensureVisible(well, alignment: .5);
      }
    });
  }

  ProductChoice _of(int shade) => widget.choice.copyWith(shade: shade);

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('choose_your_shade', context),
        isScrolled: false,
        action: CustomButton(
            buttonText: getTranslated('choose_this_shade', context),
            onTap: () => Navigator.of(context).pop(_chosen)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: _LaidOn(choice: _of(_chosen), number: _chosen + 1),
          ),
          Flexible(child: _palette(context)),
        ]),
      );

  Widget _palette(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: LavkooPane(
          kind: PaneKind.inset,
          outline: RoundOutline(LavkooLook.of(context).cardCorners),
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 6),
            child: LayoutBuilder(builder: (context, room) {
              final width = _Well.widthIn(context, room.maxWidth);
              return Wrap(children: [
                for (var shade = 0; shade < _shades.length; shade++)
                  SizedBox(
                    key: shade == widget.choice.shade ? _chosenWell : null,
                    width: width,
                    child: _well(shade),
                  ),
              ]);
            }),
          ),
        ),
      );

  Widget _well(int shade) => _Well(
        choice: _of(shade),
        number: shade + 1,
        isChosen: shade == _chosen,
        hasPrice: _costDifferently,
        onTap: () {
          LavkooTouch.selection();
          setState(() => _chosen = shade);
        },
      );
}

String _nameOf(ColorModel shade) => shade.name ?? shade.code ?? '';

/// The shade that is looked at: a stroke of it, on its picture where the shop has one, with its number, its name and what it costs.
class _LaidOn extends StatelessWidget {
  const _LaidOn({required this.choice, required this.number});

  final ProductChoice choice;
  final int number;

  @override
  Widget build(BuildContext context) {
    final shade = choice.product.colors![choice.shade];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: ShadeStroke(ShadePan.colourOf(shade.code))),
        if (choice.picture case final picture?) ...[
          const SizedBox(width: 14),
          SizedBox(
            width: 68,
            height: 84,
            child: LavkooWindow(
              outline: const NicheOutline(foot: 12),
              child: CustomImageWidget(image: picture),
            ),
          ),
        ],
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _name(context, shade)),
        if (choice.isOffered) ...[
          const SizedBox(width: 12),
          Expanded(child: _price(context)),
        ],
      ]),
    ]);
  }

  Widget _name(BuildContext context, ColorModel shade) {
    final look = LavkooLook.of(context);
    final isThere = choice.isOffered && !choice.isGone;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(
        TextSpan(children: [
          TextSpan(
              text: '$number  ',
              style: look.figure(20, color: look.palette.mutedText)),
          TextSpan(
              text: _nameOf(shade),
              style: tajawalBlack.copyWith(
                  fontSize: 20, color: look.palette.text)),
        ]),
        maxLines: 2,
      ),
      Text(getTranslated(isThere ? 'in_stock' : 'out_of_stock', context) ?? '',
          style:
              textMedium.copyWith(fontSize: 14, color: look.palette.mutedText)),
    ]);
  }

  Widget _price(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        LavkooMoney(writtenPriceOf(context, choice), size: 26),
        if (choice.discount > 0)
          LavkooFormerPrice(PriceConverter.convertPrice(context, choice.price)),
      ]);
}

/// One shade in its well: its number at the rim, its name under it. What it costs stands there only where the shades cost differently.
class _Well extends StatelessWidget {
  const _Well({
    required this.choice,
    required this.number,
    required this.isChosen,
    required this.hasPrice,
    required this.onTap,
  });

  final ProductChoice choice;
  final int number;
  final bool isChosen;
  final bool hasPrice;
  final VoidCallback onTap;

  static const double _pan = 58;
  static const double _least = 82;

  /// As many beside each other as names of the reader's size have room for, and never fewer than two.
  static double widthIn(BuildContext context, double room) {
    final least = MediaQuery.textScalerOf(context).scale(_least);
    return room / math.max(2, room ~/ least);
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final shade = choice.product.colors![choice.shade];
    final isThere = choice.isOffered && !choice.isGone;

    return LavkooPress(
      onTap: onTap,
      outline: RoundOutline.all(16),
      label: isThere
          ? _nameOf(shade)
          : '${_nameOf(shade)}, ${getTranslated('out_of_stock', context)}',
      isSelected: isChosen,
      gives: .94,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
        child: Column(children: [
          _inItsWell(context, shade, isThere: isThere),
          const SizedBox(height: 4),
          LavkooWholeWords(Text(_nameOf(shade),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: (isChosen ? textBold : textMedium).copyWith(
                  fontSize: 14,
                  color: isThere ? palette.text : palette.mutedText))),
          if (!isThere)
            LavkooWholeWords(Text(getTranslated('out_of_stock', context) ?? '',
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 13, color: palette.mutedText)))
          else if (hasPrice)
            LavkooMoney(writtenPriceOf(context, choice), size: 14),
        ]),
      ),
    );
  }

  Widget _inItsWell(BuildContext context, ColorModel shade,
      {required bool isThere}) {
    final look = LavkooLook.of(context);

    return SizedBox(
      width: _pan + 24,
      height: _pan,
      child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            SizedBox.square(
              dimension: _pan,
              child: PanInItsWell(
                  colour: ShadePan.colourOf(shade.code),
                  isChosen: isChosen,
                  isGone: !isThere),
            ),
            PositionedDirectional(
              start: 0,
              top: -5,
              child: Text('$number',
                  style: look.figure(13, color: look.palette.mutedText)),
            ),
          ]),
    );
  }
}
