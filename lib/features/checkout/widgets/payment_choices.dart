import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_stage.dart';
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
    this.underTheChosen,
    this.offline = const [],
    this.isOffline = false,
    this.onOffline,
    this.chosenOffline = 0,
    this.onOfflineMethod,
    this.amount,
    this.amountLabel,
    this.what,
    this.inOrder,
  });

  /// Every way by its key as the shop puts them, where it has said so; else the order this page has always had.
  final List<String>? inOrder;

  /// What is to be paid, as it is written; null where the page says it itself.
  final String? amount;

  /// See [PaymentStage.label] and [PaymentStage.what].
  final String? amountLabel;
  final Widget? what;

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

  /// What the chosen gateway still asks, right under its plate.
  final Widget? underTheChosen;

  final List<OfflineMethods> offline;
  final bool isOffline;
  final VoidCallback? onOffline;
  final int? chosenOffline;
  final ValueChanged<int>? onOfflineMethod;

  PaymentWay? get _way => isCash
      ? PaymentWay.atTheDoor
      : isWallet
          ? PaymentWay.wallet
          : isOffline
              ? PaymentWay.transfer
              : chosenOnline != -1
                  ? PaymentWay.online
                  : null;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    String words(String key) => getTranslated(key, context) ?? key;
    Widget sign(IconData icon) => Icon(icon, size: 24, color: palette.primary);

    final cash = <Widget>[
      if (onCash != null) ...[
        LavkooChoice(
            title: words('cash_on_delivery'),
            isChosen: isCash,
            leading: sign(Icons.payments_outlined),
            onTap: onCash),
        if (isCash && cashDetails != null) cashDetails!,
      ],
    ];
    final wallet = <Widget>[
      if (onWallet != null)
        LavkooChoice(
            title: words('pay_via_wallet'),
            subtitle: balance,
            isChosen: isWallet,
            leading: sign(Icons.account_balance_wallet_outlined),
            onTap: onWallet),
    ];
    final transfer = <Widget>[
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
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (amount case final amount?)
        PaymentStage(amount: amount, way: _way, label: amountLabel, what: what),
      if (inOrder case final inOrder?)
        for (final way in inOrder) ...?_named(way, cash, wallet, transfer)
      else ...[
        ...cash,
        ...wallet,
        if (online.isNotEmpty) ...[
          if (onCash != null || onWallet != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Text(words('pay_via_online'),
                  style:
                      tajawalHeavy.copyWith(fontSize: 15, color: palette.text)),
            ),
          for (final (place, method) in online)
            ...?_gatewayOrItsGroup(place, method),
        ],
        ...transfer,
      ],
    ]);
  }

  List<(int, PaymentMethods)> get _wallets => <(int, PaymentMethods)>[
        for (final way in online)
          if (way.$2.isAWallet) way,
      ];

  /// Wallets stand together under one name from the second on, where the first of them stands.
  List<Widget>? _gatewayOrItsGroup(int place, PaymentMethods method) {
    final wallets = _wallets;
    if (!method.isAWallet || wallets.length < 2) {
      return [_gateway(place, method)];
    }
    if (_firstOf(wallets) != place) return null;

    return [
      _Wallets(
        isOneChosen: wallets.any((way) => way.$1 == chosenOnline),
        signs: [
          for (final (_, method) in wallets)
            GatewaySign(method, imagePath: imagePath),
        ],
        children: [
          for (final (place, method) in wallets) _gateway(place, method),
        ],
      ),
    ];
  }

  int _firstOf(List<(int, PaymentMethods)> wallets) {
    for (final String key in inOrder ?? const <String>[]) {
      for (final (place, method) in wallets) {
        if (method.keyName == key) return place;
      }
    }
    return wallets.first.$1;
  }

  Widget _gateway(int place, PaymentMethods method) {
    final Widget plate = LavkooChoice(
      title: method.additionalDatas?.gatewayTitle ?? '',
      subtitle: method.text,
      isChosen: chosenOnline == place,
      leading: GatewaySign(method, imagePath: imagePath),
      onTap: () => onOnline?.call(place, method.keyName!),
    );

    return underTheChosen == null || chosenOnline != place
        ? plate
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [plate, underTheChosen!]);
  }

  /// What is drawn for one key of [inOrder]; nothing for a way this page was not given.
  List<Widget>? _named(String way, List<Widget> cash, List<Widget> wallet,
          List<Widget> transfer) =>
      switch (way) {
        PaymentOptions.cash => cash,
        PaymentOptions.wallet => wallet,
        PaymentOptions.transfer => transfer,
        _ => [
            for (final (place, method) in online)
              if (method.keyName == way) ...?_gatewayOrItsGroup(place, method),
          ],
      };
}

/// The wallets of the customer under one name, with the marks of all of them. Opening it chooses nothing.
class _Wallets extends StatefulWidget {
  const _Wallets(
      {required this.isOneChosen, required this.signs, required this.children});

  final bool isOneChosen;
  final List<Widget> signs;
  final List<Widget> children;

  @override
  State<_Wallets> createState() => _WalletsState();
}

class _WalletsState extends State<_Wallets> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final bool isOpen = _isOpen || widget.isOneChosen;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: BoxDecoration(
          color: look.garden.fill,
          borderRadius: look.innerCorners,
          border: Border.all(color: look.garden.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          button: true,
          expanded: isOpen,
          child: InkWell(
            borderRadius: look.innerCorners,
            onTap: widget.isOneChosen
                ? null
                : () => setState(() => _isOpen = !_isOpen),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(getTranslated('all_wallets', context)!,
                            style: textBold.copyWith(
                                fontSize: 15,
                                height: 1.4,
                                color: look.palette.text)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 6, runSpacing: 6, children: widget.signs),
                      ]),
                ),
                const SizedBox(width: 10),
                Icon(
                    isOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: look.palette.primary),
              ]),
            ),
          ),
        ),
        if (isOpen) ...widget.children,
      ]),
    );
  }
}

/// The mark of a way to pay online, on a small card of its own.
class GatewaySign extends StatelessWidget {
  const GatewaySign(this.method, {super.key, required this.imagePath});

  final PaymentMethods method;
  final String? imagePath;

  /// Null where the shop has no mark to show: the name stands beside it all the same.
  String? get _image {
    final String own = method.additionalDatas?.gatewayImage ?? '';
    final String ofTheProvider = method.logoUrl ?? '';
    if (own.isNotEmpty) return '$imagePath/$own';
    return ofTheProvider.isEmpty ? null : ofTheProvider;
  }

  @override
  Widget build(BuildContext context) => Container(
        width: 52,
        height: 36,
        padding: const EdgeInsets.all(5),
        // The marks are drawn for a white ground.
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: LavkooLook.of(context).garden.line)),
        child: switch (_image) {
          final String image => CustomImageWidget(
              image: image, drawnWidth: 52, fit: BoxFit.contain),
          null => const Icon(Icons.credit_card_rounded,
              size: 24, color: Color(0xFF10261D)),
        },
      );
}
