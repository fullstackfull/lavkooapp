import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_fills.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/parcels/parcels_of_an_order.dart';
import 'package:syriapharmacy/features/parcels/parcels_repository.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

/// One order, several parcels: how far each is, what lies in it, and the number its courier knows it by. Nothing where the shop sends the
/// order itself.
class OrderParcels extends StatefulWidget {
  const OrderParcels(this.order, {super.key});

  final Orders order;

  @override
  State<OrderParcels> createState() => _OrderParcelsState();
}

class _OrderParcelsState extends State<OrderParcels> {
  ParcelsOfAnOrder? _told;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  /// The page was read again.
  @override
  void didUpdateWidget(OrderParcels old) {
    super.didUpdateWidget(old);
    if (old.order.id != widget.order.id) _told = null;
    if (!identical(old.order, widget.order)) _ask();
  }

  Future<void> _ask() async {
    final Orders order = widget.order;
    final told = await context.read<ParcelsRepository?>()?.of('${order.id}');
    if (mounted && identical(order, widget.order)) {
      setState(() => _told = told);
    }
  }

  @override
  Widget build(BuildContext context) {
    final told = _told;
    if (told == null) return const SizedBox.shrink();

    final palette = LavkooLook.of(context).palette;
    final notice = told.parcels.length > 1 || told.notice == null
        ? told.notice
        : getTranslated('this_parcel_holds_a_part_of_your_order_only', context);

    return LavkooPanel(
      title: getTranslated('your_shipments', context),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (notice != null)
          Text(notice,
              textAlign: beginningOf(context),
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.6, color: palette.mutedText)),
        for (final (place, parcel) in told.parcels.indexed)
          Padding(
            padding:
                EdgeInsets.only(top: place == 0 && notice == null ? 0 : 18),
            child: _ParcelRow(parcel),
          ),
      ]),
    );
  }
}

class _ParcelRow extends StatelessWidget {
  const _ParcelRow(this.parcel);

  final Parcel parcel;

  static LavkooScene _sceneOf(ParcelState state) => switch (state) {
        ParcelState.delivered => LavkooScene.door,
        ParcelState.onTheWay || ParcelState.delayed => LavkooScene.van,
        ParcelState.preparing => LavkooScene.parcelOpen,
        ParcelState.confirmed => LavkooScene.receipt,
        ParcelState.returned => LavkooScene.parcel,
      };

  static (LavkooTone, LavkooFill?) _drawnAs(ParcelState state) =>
      switch (state) {
        ParcelState.delivered => (LavkooTone.good, null),
        ParcelState.returned => (LavkooTone.bad, null),
        ParcelState.delayed => (LavkooTone.waiting, null),
        ParcelState.onTheWay => (LavkooTone.calm, LavkooFill.solid),
        ParcelState.preparing => (LavkooTone.calm, LavkooFill.gloss),
        ParcelState.confirmed => (LavkooTone.calm, LavkooFill.hatch),
      };

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: palette.mutedText);
    final (tone, fill) = _drawnAs(parcel.state);
    final page = parcel.trackingPage;

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LavkooStill(_sceneOf(parcel.state), size: 66),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${getTranslated('shipment', context)} ${parcel.number}',
              style: tajawalHeavy.copyWith(
                  fontSize: 16, height: 1.4, color: palette.text)),
          const SizedBox(height: 6),
          LavkooStatus(parcel.stateInWords, tone: tone, fill: fill),
          const SizedBox(height: 8),
          for (final item in parcel.holds)
            Text('${keptApart(item.name)} × ${item.quantity}',
                textAlign: beginningOf(context),
                style: quiet.copyWith(color: palette.text)),
          if (parcel.sentBy case final company?) ...[
            const SizedBox(height: 8),
            Text(getTranslated('sent_by', context)!, style: quiet),
            Text(company,
                textAlign: beginningOf(context),
                style: textBold.copyWith(fontSize: 15, color: palette.text)),
          ],
          if (parcel.trackingNumber case final number?) ...[
            const SizedBox(height: 8),
            Text(getTranslated('tracking_id', context)!, style: quiet),
            const SizedBox(height: 4),
            LavkooCode(number, size: 15),
          ],
          if (page != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: TextButton.styleFrom(
                    minimumSize: const Size(0, 48), padding: EdgeInsets.zero),
                onPressed: () =>
                    launchUrl(page, mode: LaunchMode.externalApplication),
                child: Text(getTranslated('follow_the_parcel', context)!,
                    style:
                        textBold.copyWith(fontSize: 14, color: palette.text)),
              ),
            ),
        ]),
      ),
    ]);
  }
}
