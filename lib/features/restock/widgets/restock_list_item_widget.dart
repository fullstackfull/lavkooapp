import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/features/restock/widgets/bells_on_a_stage.dart';
import 'package:syriapharmacy/features/restock/widgets/glass_bell.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One product the customer waits for, on a board of its own: under a glass bell for as long as the shop has none, and in the light, with
/// the way into the basket, once it is there again. What is no longer waited for goes, and the boards below move up.
class RestockListItemWidget extends StatefulWidget {
  const RestockListItemWidget(this.awaited, {super.key});

  final AwaitedProduct awaited;

  @override
  State<RestockListItemWidget> createState() => _RestockListItemWidgetState();
}

class _RestockListItemWidgetState extends State<RestockListItemWidget> {
  final GlobalKey _photo = GlobalKey();
  bool _isAsked = false;
  bool _isWorking = false;
  bool _isLeaving = false;

  static const Size _bell = Size(116, 158);

  Product get _product => widget.awaited.product!;

  /// The board comes up with its question where it stood at the foot of the page, as far as its own room under it reaches.
  void _ask() {
    setState(() => _isAsked = true);
    final time = LavkooMotion.of(context).duration;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(time);
      if (!mounted) return;
      await Scrollable.ensureVisible(context,
          duration: time,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
    });
  }

  Future<void> _stopWaiting() async {
    final restock = context.read<RestockController>();
    final time = LavkooMotion.of(context).time(MotionFeature.wishlist, 1);
    setState(() => _isWorking = true);
    final isForgotten = await restock.forget(widget.awaited);
    if (mounted) {
      setState(() {
        _isWorking = false;
        _isLeaving = isForgotten;
      });
    }
    if (!isForgotten) return;
    await Future<void>.delayed(time);
    restock.takeAway(widget.awaited);
  }

  @override
  Widget build(BuildContext context) => AnimatedAlign(
        duration: LavkooMotion.of(context).time(MotionFeature.wishlist, 1),
        curve: LavkooMotion.of(context).curve,
        alignment: Alignment.topCenter,
        heightFactor: _isLeaving ? 0 : 1,
        child: AnimatedOpacity(
          duration: LavkooMotion.of(context).time(MotionFeature.wishlist, .6),
          opacity: _isLeaving ? 0 : 1,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 30),
            child: Column(children: [
              _standing(context),
              AnimatedSize(
                duration: LavkooMotion.of(context).duration,
                curve: LavkooMotion.of(context).curve,
                alignment: Alignment.topCenter,
                child: _isAsked
                    ? _AskedUnderTheBoard(
                        isWorking: _isWorking,
                        onEnd: _stopWaiting,
                        onKeep: () => setState(() => _isAsked = false))
                    : _under(context),
              ),
            ]),
          ),
        ),
      );

  Widget _standing(BuildContext context) =>
      Stack(alignment: Alignment.bottomCenter, children: [
        const LavkooBoard(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
              LavkooPage.gutter, 0, LavkooPage.gutter, LavkooBoard.top),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const SizedBox(width: 6),
            SizedBox.fromSize(
              size: _bell,
              child: AnimatedOpacity(
                duration: LavkooMotion.of(context).duration,
                opacity: _isAsked ? .45 : 1,
                child: _underGlass(),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: WayToProduct(_product,
                    tag: _tag,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ProductWords(_product,
                              size: 16, maxLines: 3, hasRating: false),
                          const SizedBox(height: 10),
                          _Awaited(widget.awaited),
                        ])),
              ),
            ),
          ]),
        ),
      ]);

  String get _tag => 'awaited-${widget.awaited.id}';

  Widget _underGlass() {
    return LavkooPress(
      onTap: () => WayToProduct.go(_product, tag: _tag),
      outline: const NicheOutline(foot: 4),
      label: _product.name,
      child: GlassBell(
        lifted: widget.awaited.isBack ? 1 : 0,
        photo: SharedPhoto(
          key: _photo,
          tag: _tag,
          child:
              CustomImageWidget(image: _product.thumbnailFullUrl?.path ?? ''),
        ),
      ),
    );
  }

  Widget _under(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(
            start: LavkooPage.gutter + 6, end: LavkooPage.gutter - 6),
        child: Row(children: [
          Expanded(child: ProductPrice(_product, size: 20)),
          const SizedBox(width: 8),
          TextButton(
            onPressed: _ask,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: LavkooLook.of(context).palette.mutedText,
              textStyle: textMedium.copyWith(fontSize: 14),
            ),
            child: Text(getTranslated('stop_waiting', context)!),
          ),
          if (widget.awaited.isBack)
            OrderRoundButton(product: _product, photo: _photo),
        ]),
      );
}

/// Which kind of the product is awaited; or that it is there again.
class _Awaited extends StatelessWidget {
  const _Awaited(this.awaited);

  final AwaitedProduct awaited;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final kind = oneAfterAnother(context, awaited.kind.map(keptApart));
    final words = textMedium.copyWith(
        fontSize: 14, height: 1.45, color: look.palette.mutedText);

    if (awaited.isBack) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (kind.isNotEmpty) ...[
          Text(kind, style: words),
          const SizedBox(height: 6),
        ],
        LavkooStatus(getTranslated('here_again', context)!,
            tone: LavkooTone.good),
      ]);
    }
    return Text(
        kind.isEmpty
            ? getTranslated('is_awaited', context)!
            : getTranslated('is_awaited_kind', context)!
                .replaceFirst('{kind}', kind),
        style: words);
  }
}

/// Asked where the product stands, whose light has gone down meanwhile, with what comes of it and the two answers.
class _AskedUnderTheBoard extends StatelessWidget {
  const _AskedUnderTheBoard({
    required this.isWorking,
    required this.onEnd,
    required this.onKeep,
  });

  final bool isWorking;
  final VoidCallback onEnd;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          LavkooPage.gutter, 14, LavkooPage.gutter, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          liveRegion: true,
          child: Text(getTranslated('stop_waiting_asked', context)!,
              style: textBold.copyWith(fontSize: 16, color: palette.text)),
        ),
        const SizedBox(height: 4),
        Text(getTranslated('stop_waiting_note', context)!,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.45, color: palette.mutedText)),
        const SizedBox(height: 14),
        WaitOrNot(
            end: getTranslated('stop_waiting', context)!,
            isWorking: isWorking,
            onKeep: onKeep,
            onEnd: onEnd),
      ]),
    );
  }
}
