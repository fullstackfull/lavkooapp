import 'package:flutter/widgets.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'a_browser.dart';

/// The app's web view on a computer, which has none: it opens the address, pays on the page it finds and is sent on, as a phone's own does.
class APageThatPays extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(
          PlatformWebViewControllerCreationParams params) =>
      _Controller(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
          PlatformNavigationDelegateCreationParams params) =>
      _Navigation(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
          PlatformWebViewWidgetCreationParams params) =>
      _Page(params);
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();

  _Navigation? _navigation;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
          PlatformNavigationDelegate handler) async =>
      _navigation = handler as _Navigation;

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    final String sentOnTo = await payOn(params.uri);
    await _navigation?.onRequest
        ?.call(NavigationRequest(url: sentOnTo, isMainFrame: true));
  }
}

class _Navigation extends PlatformNavigationDelegate {
  _Navigation(super.params) : super.implementation();

  NavigationRequestCallback? onRequest;

  @override
  Future<void> setOnNavigationRequest(
          NavigationRequestCallback onNavigationRequest) async =>
      onRequest = onNavigationRequest;

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async {}

  @override
  Future<void> setOnWebResourceError(
      WebResourceErrorCallback onWebResourceError) async {}
}

class _Page extends PlatformWebViewWidget {
  _Page(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
