import 'dart:async';

import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// The page of a gateway in the app's web view: it draws nothing, and [goTo] is the customer being sent on to an address.
class GatewayPage extends WebViewPlatform {
  /// The page every web view of the app shows from now on.
  GatewayPage.ofTheApp() {
    WebViewPlatform.instance = this;
  }

  late NavigationRequestCallback _onNavigation;
  late PageEventCallback _onStarted;

  /// The addresses the app itself opened in the web view.
  final List<String> opened = <String>[];

  /// The page now stands on [address].
  void standsOn(String address) => _onStarted(address);

  /// What the app answers: whether the page may go there, or the app takes the customer over.
  FutureOr<NavigationDecision> goTo(String address) =>
      _onNavigation(NavigationRequest(url: address, isMainFrame: true));

  @override
  PlatformWebViewController createPlatformWebViewController(
          PlatformWebViewControllerCreationParams params) =>
      _GatewayController(params, opened);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
          PlatformNavigationDelegateCreationParams params) =>
      _GatewayNavigation(
          params,
          (NavigationRequestCallback asked) => _onNavigation = asked,
          (PageEventCallback started) => _onStarted = started);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
          PlatformWebViewWidgetCreationParams params) =>
      _GatewayWidget(params);
}

class _GatewayController extends PlatformWebViewController {
  _GatewayController(super.params, this._opened) : super.implementation();

  final List<String> _opened;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
      PlatformNavigationDelegate handler) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      _opened.add('${params.uri}');
}

class _GatewayNavigation extends PlatformNavigationDelegate {
  _GatewayNavigation(super.params, this._listen, this._listenToStarts)
      : super.implementation();

  final void Function(PageEventCallback started) _listenToStarts;

  final void Function(NavigationRequestCallback asked) _listen;

  @override
  Future<void> setOnNavigationRequest(
          NavigationRequestCallback onNavigationRequest) async =>
      _listen(onNavigationRequest);

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async =>
      _listenToStarts(onPageStarted);

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async {}

  @override
  Future<void> setOnWebResourceError(
      WebResourceErrorCallback onWebResourceError) async {}
}

class _GatewayWidget extends PlatformWebViewWidget {
  _GatewayWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
