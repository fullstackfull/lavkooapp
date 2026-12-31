import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_fills.dart';
import 'package:syriapharmacy/features/parcels/parcels_repository.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Told before an order is placed: it is one order and will come in more than one parcel. Nothing over every other basket.
class NoticeOfParcels extends StatefulWidget {
  const NoticeOfParcels({super.key});

  @override
  State<NoticeOfParcels> createState() => _NoticeOfParcelsState();
}

class _NoticeOfParcelsState extends State<NoticeOfParcels> {
  String? _words;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    final words = await context.read<ParcelsRepository?>()?.noticeOfTheBasket();
    if (mounted && words != null) setState(() => _words = words);
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 10, 24, 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: LavkooFilled(LavkooFill.gloss, size: Size.square(18)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(words,
              textAlign: beginningOf(context),
              style: textRegular.copyWith(
                  fontSize: 14,
                  height: 1.6,
                  color: LavkooLook.of(context).palette.text)),
        ),
      ]),
    );
  }
}
