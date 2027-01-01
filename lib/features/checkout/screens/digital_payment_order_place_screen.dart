import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/myfatoorah_payment_status.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_return.dart';
import 'package:syriapharmacy/features/checkout/domain/models/placed_order.dart';
import 'package:syriapharmacy/features/checkout/domain/services/myfatoorah_payment_service.dart';
import 'package:syriapharmacy/features/checkout/domain/services/whether_it_is_paid.dart';
import 'package:syriapharmacy/features/checkout/widgets/provider_window.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/common/basewidget/animated_custom_dialog_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/order_place_dialog_widget.dart';
import 'package:provider/provider.dart';

class DigitalPaymentScreen extends StatefulWidget {
  final String url;
  final bool fromWallet;
  final String orderId;
  const DigitalPaymentScreen(
      {super.key,
        required this.url,
        this.fromWallet = false,
        this.orderId = ''});

  @override
  DigitalPaymentScreenState createState() => DigitalPaymentScreenState();
}

class DigitalPaymentScreenState extends State<DigitalPaymentScreen>
    with WidgetsBindingObserver {
  late final WebViewController controller;
  bool _isLoading = true;
  bool _canRedirect = true;
  bool _isInitialized = false;

  /// No address says how a payment ended: it says that the customer is back, and the result is read from our own server. The pages of a
  /// bank on the way (3-D Secure) are let through as they are. MyFatoorah has a status of its own to ask for, and comes back sooner than
  /// the others: 3-D Secure and the STC Pay / Apple Pay hand-offs mean the customer frequently arrives before the bank has told anyone the
  /// outcome. Every other gateway comes back through [PaymentReturn], and `WhetherItIsPaid` asks for the order or the top-up itself.
  ///
  /// Detected from the URL the screen was opened with, which is the one the backend generated, so this
  /// works from checkout, from a wallet top-up and from paying an order's remaining balance without
  /// any of those paths having to know about it.
  bool get _isMyFatoorah =>
      widget.url.contains('/payment/myfatoorah/') || widget.url.contains('/payment/fatoorah/');

  late final MyFatoorahPaymentService _myFatoorahService =
      MyFatoorahPaymentService();
  late final WhetherItIsPaid _server = WhetherItIsPaid();

  /// The last top-up of the wallet before this one.
  Future<int?>? _topUpBefore;

  /// The last order of a customer who is signed in, before this payment makes one.
  Future<int?>? _orderBefore;

  /// Set once the customer is back and we are asking the server what happened.
  bool _confirmingPayment = false;
  String? _confirmingMessageKey;

  /// The customer closed the page before any gateway sent them back.
  bool _isClosedByHand = false;

  /// The address the page stands on.
  String _standsOn = '';

  /// The customer went on in the app of a wallet or a bank.
  bool _isInAnotherApp = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    controller = WebViewController();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the app of the bank. It may have sent the customer's browser home and not this page, so the shop is asked whether the money is
  /// there. Where it is not, nothing is said and the page stays as it was: it is still being paid on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_isInAnotherApp) return;
    _isInAnotherApp = false;
    if (!_isMyFatoorah) unawaited(_goOnIfItIsPaid());
  }

  Future<void> _goOnIfItIsPaid() async {
    final List<int>? paid = await _whatIsPaid();
    if (paid == null || !mounted || !_canRedirect) return;
    _canRedirect = false;
    _onPaid(paid);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      if (widget.fromWallet) _topUpBefore = _server.lastTopUp();
      if (_isOfTheCheckout &&
          Provider.of<AuthController>(context, listen: false)
              .getUserToken()
              .isNotEmpty) {
        _orderBefore = _server.lastOrder();
      }
      _initWebViewController();
      _isInitialized = true;
    }
  }

  void _initWebViewController() {
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(LavkooLook.of(context).palette.surface)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (progress == 100) {
              setState(() => _isLoading = false);
            }
          },
          onPageStarted: (String url) => _onUrl(url),
          onPageFinished: (String url) => _onUrl(url),
          onWebResourceError: (WebResourceError error) {
            debugPrint("WebView Error: ${error.description}");
          },
          onNavigationRequest: (NavigationRequest request) {
            // A wallet or a bank app. Anything that is not http(s) is not something a WebView can show:
            // mada and STC Pay 3-D Secure steps, and Apple Pay, hand off to an installed app with their
            // own scheme, and letting the WebView try to load it shows the customer an error page in
            // the middle of paying. Hand it to the OS instead and leave the WebView where it is, so the
            // customer comes back to a live payment session.
            if (!request.url.startsWith('http://') && !request.url.startsWith('https://')) {
              _launchExternally(request.url);
              return NavigationDecision.prevent;
            }

            // The customer is back from MyFatoorah. Stop here and ask our server; do not let the
            // address decide the outcome.
            if (_isMyFatoorah && MyFatoorahPaymentService.isReturnUrl(request.url)) {
              _handleMyFatoorahReturn(request.url);
              return NavigationDecision.prevent;
            }

            if (_returnIn(request.url) case final PaymentReturn back?) {
              _onReturn(back);
              return NavigationDecision.prevent;
            }
            if (request.isMainFrame && PaymentReturn.leadsToAnApp(request.url, from: _standsOn, startedAt: widget.url)) {
              unawaited(_openInItsApp(request.url));
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  /// MyFatoorah's own return is handled by [_handleMyFatoorahReturn]: its last page forwards to one of those the other gateways end on.
  PaymentReturn? _returnIn(String url) =>
      _isMyFatoorah ? null : PaymentReturn.of(url, startedAt: widget.url);

  /// Every URL the WebView visits, from either lifecycle callback.
  void _onUrl(String url) {
    _standsOn = url;
    if (_isMyFatoorah && MyFatoorahPaymentService.isReturnUrl(url)) {
      _handleMyFatoorahReturn(url);
      return;
    }

    if (_returnIn(url) case final PaymentReturn back?) _onReturn(back);
  }

  /// Open a wallet or banking app the payment page asked for.
  ///
  /// Launched without asking `canLaunchUrl` first, which is the point. On iOS that call is
  /// `canOpenURL:`, which answers NO for any scheme not listed in `LSApplicationQueriesSchemes`, and
  /// Info.plist lists five Facebook schemes and nothing for payments; on Android 11 and above the
  /// `<queries>` block has the same effect. So the gate refused every scheme MyFatoorah actually
  /// uses: the WebView was told not to load `stcpay://`, the launch was then skipped, and the
  /// customer got a dead tap in the middle of paying — no app, no error, no message.
  ///
  /// The schemes a gateway may hand us cannot be enumerated ahead of time, so they are not declared;
  /// the launch is simply attempted, and a PlatformException is the only honest signal that nothing
  /// on the device can open it. Then the customer is told to pick another method, and the WebView is
  /// left on a live session — never a payment failure, because nothing has been paid at this point.
  Future<void> _launchExternally(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      _isInAnotherApp = true;
    } catch (_) {
      // The exception is not logged: a wallet hand-off URL can carry a payment token, and the
      // message embeds the URL.
      if (!mounted) return;

      showCustomSnackBarWidget(
        getTranslated('could_not_open_payment_app', context),
        context,
        snackBarType: SnackBarType.warning,
      );
    }
  }

  /// The shop's own page of a payment leads on to the app of a bank by an address of the web. The app is opened where it is on this phone;
  /// where it is not, the same address is read here.
  Future<void> _openInItsApp(String url) async {
    final Uri address = Uri.parse(url);
    try {
      _isInAnotherApp = await launchUrl(address,
          mode: LaunchMode.externalNonBrowserApplication);
    } catch (_) {
      _isInAnotherApp = false;
    }
    if (!_isInAnotherApp && mounted) {
      _standsOn = url;
      await controller.loadRequest(address);
    }
  }

  /// The customer is back from MyFatoorah. Ask the server what actually happened.
  ///
  /// This is the whole point of the MyFatoorah path: the outcome comes from a server that has checked
  /// with MyFatoorah, not from the address bar. While the answer is unknown the customer is told it is
  /// being confirmed — never that it failed, because their money may already have moved.
  Future<void> _handleMyFatoorahReturn(String url) async {
    if (!_canRedirect) return;
    _canRedirect = false;

    final String? reference = MyFatoorahPaymentService.referenceFromUrl(url);

    if (reference == null) {
      // Back, but with no reference to ask about. Shown as unresolved rather than failed.
      _showUnresolved();
      return;
    }

    _cover();

    final MyFatoorahPaymentStatus status = await _myFatoorahService.pollUntilResolved(
      reference,
      onUpdate: (MyFatoorahPaymentStatus update) {
        if (mounted) {
          setState(() => _confirmingMessageKey = update.messageKey);
        }
      },
    );

    if (!mounted) return;

    if (status.paid) {
      _onMyFatoorahPaid(status);
      return;
    }

    if (status.isDefiniteFailure) {
      // The server says, on MyFatoorah's authority, that no money moved. Safe to say so.
      RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement, page: 'home');

      _showResult(
        titleKey: status.status == 'cancelled' ? 'payment_cancelled' : 'payment_failed',
        descKey: status.status == 'cancelled' ? 'your_payment_cancelled' : 'your_payment_failed',
        isFailed: true,
      );
      return;
    }

    // Still unknown. The server finishes the job from MyFatoorah's webhook or its reconciliation
    // sweep, so the customer's order is not waiting on this screen.
    _showUnresolved();
  }

  void _onMyFatoorahPaid(MyFatoorahPaymentStatus status) {
    if (_isOfTheCheckout) _keepTheAnswerOfTheNewAccount();
    _onPaid(status.orderIds);
  }

  /// The money has arrived. What was paid for says where the customer goes on: the wallet, the order that was still to be paid, or the
  /// thanks for the one this checkout has just made.
  void _onPaid(List<int> orders, {bool isNewUser = false}) {
    if (widget.fromWallet) {
      _onWalletFunded();
      return;
    }

    if (_orderStillToBePaid case final int order?) {
      RouterHelper.getOrderDetailsScreenRoute(
          orderId: order,
          action: RouteAction.pushReplacement,
          isNotification: true);
      return;
    }

    Provider.of<CouponController>(context, listen: false)
        .removePrevCouponData();
    Provider.of<CheckoutController>(context, listen: false).orderIsTaken(
        orders,
        hasOpenedAccount: isNewUser);
    RouterHelper.getOrderPlacedRoute();
  }

  /// The payment opened the account the checkout asked for, and this device keeps the marketing answer given beside it. A checkout that
  /// asked for no account left no answer, so this keeps nothing for it.
  void _keepTheAnswerOfTheNewAccount() =>
      unawaited(Provider.of<CheckoutController>(context, listen: false)
          .recordTheAnswerOfTheAccountThePaymentOpened());

  /// A wallet top-up that the server has confirmed.
  ///
  /// The balance is re-read rather than adjusted locally: the credited amount is the server's to
  /// state, bonuses included, and this screen has no business computing it.
  void _onWalletFunded() {
    Provider.of<WalletController>(context, listen: false).getTransactionList(1, isUpdate: false);

    RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement, page: 'home');

    _showResult(
      scene: LavkooScene.bottleFull,
      titleKey: 'fund_added_into_wallet',
      descKey: 'your_fund_successfully_added_to_your_wallet',
    );
  }

  /// "We are confirming your payment." Deliberately not an error, and deliberately tells the customer
  /// not to pay again — paying twice is the mistake an ambiguous screen provokes.
  void _showUnresolved() {
    RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement, page: 'home');

    _showResult(
      scene: LavkooScene.hourglass,
      titleKey: 'confirming_your_payment',
      descKey: 'we_are_confirming_your_payment_do_not_pay_again',
    );
  }

  /// The order that was placed before and is only paid here.
  int? get _orderStillToBePaid => int.tryParse(widget.orderId.trim());

  /// Whether an order is made with this payment.
  bool get _isOfTheCheckout => !widget.fromWallet && _orderStillToBePaid == null;

  /// What this payment comes to, where the checkout has said it.
  double? get _amount => _isOfTheCheckout
      ? Provider.of<CheckoutController>(context, listen: false)
          .placedOrder
          .amount
      : null;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (val, _) {
          if (_canRedirect) _exitApp(context);
        },
        child: ProviderWindow(
          amount: _amount,
          isLoading: _isLoading,
          // Covers the WebView while the server is being asked what happened. Opaque on
          // purpose: behind it is MyFatoorah's own "thank you" page, and letting the customer
          // read that while we do not yet know the outcome is how they end up believing an
          // unconfirmed payment succeeded.
          confirming: _confirmingPayment
              ? _confirmingMessageKey ?? 'confirming_your_payment'
              : null,
          onClose: () => _exitApp(context),
          child: WebViewWidget(controller: controller),
        ),
      );

  /// The customer is back from any other gateway.
  Future<void> _onReturn(PaymentReturn back) async {
    if (!_canRedirect) return;
    _canRedirect = false;

    if (back.isUnpaid) {
      // The page is the server's own. What it can be asked for all the same is asked: the money may have come in after the page was written.
      if (await _hasPaidAfterAll()) return;
      if (!mounted) return;
      _showNotConfirmed(isEndedByTheShop: true);
      return;
    }

    if (back.isNewUser && _isOfTheCheckout) _keepTheAnswerOfTheNewAccount();
    _cover();

    final CheckoutController checkout =
        Provider.of<CheckoutController>(context, listen: false);
    final List<int> orders =
        PlacedOrder.numbersIn(checkout.extractId(back.orders));
    final bool isPaid = await _isPaid(orders,
        isOfAnAccount: back.isNewUser || checkout.hasAskedForAnAccount);
    if (!mounted) return;

    if (isPaid) {
      _onPaid(orders, isNewUser: back.isNewUser);
    } else {
      _showUnresolved();
    }
  }

  /// Asks the server about a payment that did not come back as paid, and goes on as with any other where it is. Without the number of an
  /// order, a new one of this customer is looked for; a guest has no list to look in.
  Future<bool> _hasPaidAfterAll() async {
    _cover();
    final List<int>? paid = await _whatIsPaid();
    if (paid != null && mounted) _onPaid(paid);

    return paid != null;
  }

  /// The orders this payment has paid by now, none of them for the wallet; null where the server knows of no money.
  Future<List<int>?> _whatIsPaid() async {
    const List<Duration> waits = WhetherItIsPaid.onceMore;
    if (widget.fromWallet) {
      return await _server.isTheTopUp(before: await _topUpBefore, waits: waits)
          ? const <int>[]
          : null;
    }
    if (_orderStillToBePaid case final int order?) {
      return await _server.areTheOrders(<int>[order], waits: waits)
          ? <int>[order]
          : null;
    }
    final List<int> orders =
        await _server.newOrders(before: await _orderBefore, waits: waits);

    return orders.isEmpty ? null : orders;
  }

  void _cover() {
    if (!mounted) return;
    setState(() {
      _confirmingPayment = true;
      _isLoading = false;
      _confirmingMessageKey = 'confirming_your_payment';
    });
  }

  /// Nobody knows whether money has gone: neither "paid" nor "failed", and what to look at before paying again. The page the server ends a
  /// payment on without money decides nothing either, for a gateway may tell it later. A guest has no list of orders: they find theirs by the
  /// number the shop writes them.
  void _showNotConfirmed({bool isEndedByTheShop = false}) {
    final bool isAGuest = Provider.of<AuthController>(context, listen: false)
        .getUserToken()
        .isEmpty;
    final int? order = _orderStillToBePaid;
    RouterHelper.getDashboardRoute(
        action: RouteAction.pushReplacement, page: 'home');
    _showResult(
        scene: LavkooScene.hourglass,
        titleKey: 'the_payment_is_not_confirmed',
        firstKey: isEndedByTheShop
            ? 'as_far_as_we_know_the_payment_did_not_go_through'
            : null,
        descKey: widget.fromWallet
            ? 'look_at_your_wallet_before_you_pay_again'
            : isAGuest
                ? 'look_for_the_message_about_your_order_before_you_pay_again'
                : 'look_at_your_orders_before_you_pay_again',
        wayKey: isAGuest && !widget.fromWallet ? 'track_order' : null,
        onWay: () => RouterHelper.getGuestTrackOrderRoute(
            action: RouteAction.push, orderId: order?.toString()));
  }

  /// What the server answers about what was paid for.
  Future<bool> _isPaid(List<int> orders,
      {required bool isOfAnAccount}) async {
    if (widget.fromWallet) {
      return _server.isTheTopUp(before: await _topUpBefore);
    }
    if (_orderStillToBePaid case final int order?) {
      return _server.areTheOrders(<int>[order]);
    }

    // The order of an account the checkout asked for belongs to that account, and this phone is not signed in to it: the server shows it to
    // nobody here. That it names the orders on its own page is all it says.
    return isOfAnAccount ? orders.isNotEmpty : _server.areTheOrders(orders);
  }

  void _showResult(
      {LavkooScene? scene,
        required String titleKey,
        required String descKey,
        String? firstKey,
        String? wayKey,
        VoidCallback? onWay,
        bool isFailed = false}) {
    Future.delayed(const Duration(milliseconds: 500), () {
      showAnimatedDialog(
          Get.context!,
          OrderPlaceDialogWidget(
              scene: scene,
              title: getTranslated(titleKey, Get.context!),
              description: <String>[
                if (firstKey != null) getTranslated(firstKey, Get.context!)!,
                getTranslated(descKey, Get.context!)!,
              ].join(' '),
              way: wayKey == null ? null : getTranslated(wayKey, Get.context!),
              onWay: onWay,
              isFailed: isFailed),
          dismissible: false,
          willFlip: true);
    });
  }

  Future<void> _exitApp(BuildContext context) async {
    // While the server is being asked, backing out must not claim the payment was cancelled: the money
    // may already have moved. The confirmation keeps running and the server settles it regardless.
    if (_confirmingPayment) {
      _isClosedByHand ? _showNotConfirmed() : _showUnresolved();
      return;
    }

    if (!_canRedirect) return;
    _canRedirect = false;

    _isClosedByHand = true;
    if (await _hasPaidAfterAll()) return;
    if (mounted) _showNotConfirmed();
  }
}