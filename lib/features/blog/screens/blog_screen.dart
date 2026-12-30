import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/blog/widgets/magazine_page.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class BlogScreen extends StatefulWidget {
  final String url;
  const BlogScreen({super.key, required this.url});

  @override
  State<BlogScreen> createState() => _BlogScreenState();
}

class _BlogScreenState extends State<BlogScreen> {
  late final WebViewController _controller;

  /// How much of the page that was asked for last has come.
  double _come = 0;
  bool _isMissing = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (progress) => _showComing(progress / 100),
        onPageStarted: (_) => _showComing(0),
        onPageFinished: _readPage,
        onNavigationRequest: _judge,
        onWebResourceError: (error) {
          if (error.isForMainFrame ?? false) {
            setState(() => _isMissing = true);
          }
        },
      ))
      ..loadRequest(_address);
  }

  /// The magazine in the language and the light the customer reads the shop in.
  Uri get _address {
    final locale = context.read<LocalizationController>().locale.languageCode;
    final theme = context.read<ThemeController>().darkTheme ? 'dark' : 'light';

    return Uri.parse('${widget.url}?theme=$theme&locale=$locale');
  }

  /// The magazine stays in the app; a link in it that leads elsewhere opens where the customer sees whose page it is. A film or a map inside
  /// a page is a frame and stays in its place.
  NavigationDecision _judge(NavigationRequest request) {
    final Uri? asked = Uri.tryParse(request.url);
    if (!request.isMainFrame ||
        asked == null ||
        asked.host.isEmpty && !_opensAnApp(asked) ||
        _isOfTheShop(asked.host)) {
      return NavigationDecision.navigate;
    }
    launchUrl(asked, mode: LaunchMode.externalApplication)
        .catchError((_) => false);

    return NavigationDecision.prevent;
  }

  /// A telephone number, an e-mail address or another app.
  bool _opensAnApp(Uri asked) => !<String>{
        '',
        'http',
        'https',
        'about',
        'data',
        'blob',
        'javascript'
      }.contains(asked.scheme);

  /// The shop with or without its `www.`: the server may answer under either.
  bool _isOfTheShop(String host) {
    String bare(String name) => name.replaceFirst(RegExp(r'^www\.'), '');

    return host.isNotEmpty &&
        <String>{
          bare(Uri.parse(AppConstants.baseUrl).host),
          bare(Uri.parse(widget.url).host)
        }.contains(bare(host));
  }

  void _showComing(double share) {
    if (mounted) setState(() => _come = share);
  }

  void _readPage(String url) {
    _showComing(1);
    if (!_isBlogNotActive(redirectUrl: url) || !mounted) return;

    context.read<SplashController>().initConfig(context, null, null);
    RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
  }

  bool _isBlogNotActive({required String redirectUrl}) =>
      !redirectUrl.contains('app/');

  /// One page of the magazine back, and out of it from the first.
  Future<void> _goBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _askAgain() {
    setState(() {
      _isMissing = false;
      _come = 0;
    });
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    _controller.setBackgroundColor(LavkooLook.of(context).palette.background);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (hasPopped, _) {
        if (!hasPopped) _goBack();
      },
      child: MagazinePage(
        come: _come,
        isMissing: _isMissing,
        onBack: _goBack,
        onClose: () => Navigator.of(context).pop(),
        onAgain: _askAgain,
        child: WebViewWidget(controller: _controller),
      ),
    );
  }
}
