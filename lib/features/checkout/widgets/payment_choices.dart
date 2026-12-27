import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

/// The ways an order can be paid, one under the other, with the chosen one marked. What may be offered and what choosing does is the
/// caller's.
class PaymentChoices extends StatelessWidget {
  const PaymentChoices({
    super.key,
    this.onCash,
    this.isCash = false,
    this.cashDetails,
    this.onWallet,
    this.isWallet = false,
    this.balance,
    this.online = const [],
    this.imagePath,
    this.chosenOnline = -1,
    this.onOnline,
    this.offline = const [],
    this.isOffline = false,
    this.onOffline,
    this.chosenOffline = 0,
    this.onOfflineMethod,
  });

  /// Null where the order cannot be paid so.
  final VoidCallback? onCash;
  final bool isCash;

  /// What is asked of a customer who pays on delivery.
  final Widget? cashDetails;

  final VoidCallback? onWallet;
  final bool isWallet;
  final String? balance;

  /// Each gateway with the place it is known by.
  final List<(int, PaymentMethods)> online;
  final String? imagePath;
  final int chosenOnline;
  final void Function(int place, String name)? onOnline;

  final List<OfflineMethods> offline;
  final bool isOffline;
  final VoidCallback? onOffline;
  final int? chosenOffline;
  final ValueChanged<int>? onOfflineMethod;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    String words(String key) => getTranslated(key, context) ?? key;
    Widget sign(IconData icon) => Icon(icon, size: 24, color: palette.primary);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (onCash != null) ...[
        LavkooChoice(
            title: words('cash_on_delivery'),
            isChosen: isCash,
            leading: sign(Icons.payments_outlined),
            onTap: onCash),
        if (isCash && cashDetails != null) cashDetails!,
      ],
      if (onWallet != null)
        LavkooChoice(
            title: words('pay_via_wallet'),
            subtitle: balance,
            isChosen: isWallet,
            leading: sign(Icons.account_balance_wallet_outlined),
            onTap: onWallet),
      if (online.isNotEmpty) ...[
        if (onCash != null || onWallet != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: Text(words('pay_via_online'),
                style:
                    tajawalHeavy.copyWith(fontSize: 15, color: palette.text)),
          ),
        for (final (place, method) in online)
          LavkooChoice(
            title: method.additionalDatas?.gatewayTitle ?? '',
            isChosen: chosenOnline == place,
            // The signs of the gateways are drawn for a white ground.
            leading: Container(
              width: 52,
              height: 34,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: palette.border)),
              child: CustomImageWidget(
                  image:
                      '$imagePath/${method.additionalDatas?.gatewayImage ?? ''}',
                  fit: BoxFit.contain),
            ),
            onTap: () => onOnline?.call(place, method.keyName!),
          ),
      ],
      if (offline.isNotEmpty) ...[
        LavkooChoice(
            title: words('pay_offline'),
            isChosen: isOffline,
            leading: sign(Icons.receipt_long_outlined),
            onTap: onOffline),
        if (isOffline)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (index, method) in offline.indexed)
                LavkooChip(method.methodName ?? '',
                    isOn: chosenOffline == index,
                    onTap: () => onOfflineMethod?.call(index)),
            ]),
          ),
      ],
    ]);
  }
}
