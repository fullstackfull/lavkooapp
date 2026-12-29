import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How the customer paid an order outside the app, as they wrote it down then.
class OfflinePaymentSection extends StatelessWidget {
  final OrderDetailsController orderProvider;
  const OfflinePaymentSection({super.key, required this.orderProvider});

  @override
  Widget build(BuildContext context) {
    final info = orderProvider.orderDetails?[0].order?.offlinePayments;

    return _Written(
        title: 'offline_payment_info',
        names: info?.infoKey ?? const [],
        values: info?.infoValue ?? const []);
  }
}

/// How the customer paid what was still due after their order was changed.
class CustomerPaymentSection extends StatelessWidget {
  final OrderDetailsController orderProvider;
  const CustomerPaymentSection({super.key, required this.orderProvider});

  @override
  Widget build(BuildContext context) {
    final info =
        orderProvider.orderDetails?[0].latestEditHistory?.orderDuePaymentInfo;

    return _Written(
        title: 'customer_payment_info',
        names: info?.infoKey ?? const [],
        values: info?.infoValue ?? const []);
  }
}

class _Written extends StatefulWidget {
  const _Written(
      {required this.title, required this.names, required this.values});

  final String title;
  final List<dynamic> names;
  final List<dynamic> values;

  @override
  State<_Written> createState() => _WrittenState();
}

class _WrittenState extends State<_Written> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final motion = LavkooMotion.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton.icon(
          onPressed: () => setState(() => _isExpanded = !_isExpanded),
          iconAlignment: IconAlignment.end,
          icon: AnimatedRotation(
              turns: _isExpanded ? .5 : 0,
              duration: motion.duration,
              child: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 22, color: palette.text)),
          label: Text(getTranslated('see_payment_details', context) ?? '',
              style: textBold.copyWith(fontSize: 14, color: palette.text)),
        ),
      ),
      LavkooGrows(
        duration: motion.duration,
        curve: motion.curve,
        alignment: Alignment.topCenter,
        child: !_isExpanded
            ? const SizedBox(width: double.infinity)
            : DecoratedBox(
                decoration: BoxDecoration(
                    color: palette.surfaceAlt, borderRadius: look.innerCorners),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(getTranslated(widget.title, context) ?? '',
                            style: textBold.copyWith(
                                fontSize: 15, color: palette.text)),
                        const SizedBox(height: 8),
                        for (final (index, name) in widget.names.indexed)
                          if (_said(name) case final said
                              when said.toLowerCase() != 'method id')
                            PaymentItemCard(
                                leftValue: said,
                                rightValue:
                                    '${widget.values.elementAtOrNull(index) ?? ''}'),
                      ]),
                ),
              ),
      ),
    ]);
  }

  static String _said(dynamic name) =>
      '${name ?? ''}'.replaceAll('_', ' ').capitalize();
}

class PaymentItemCard extends StatelessWidget {
  final String leftValue;
  final String rightValue;
  const PaymentItemCard(
      {super.key, required this.leftValue, required this.rightValue});

  @override
  Widget build(BuildContext context) => LavkooFact(leftValue, rightValue);
}
