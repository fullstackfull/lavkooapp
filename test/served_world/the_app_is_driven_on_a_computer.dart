import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart' as app;
import 'package:syriapharmacy/utill/app_constants.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../the_apps_letters.dart';
import 'a_page_that_pays.dart';
import 'a_phone_of_the_tests.dart';
import 'served_world.dart';

/// The whole app held open on this computer, and driven over HTTP: every order below is `POST http://127.0.0.1:$DRIVER_PORT/<order>` with a JSON body,
/// and answers what the order led to: the page, what is written on it, what it asked the server and what of the answers can be read, what it asked the
/// phone, what was thrown, and how many movements are still under way. `drive/` holds the walks that give the orders and keep the results. No run of the
/// whole folder starts it:
///
/// `SERVED_WORLD_ADDRESS=http://127.0.0.1:8500 DRIVER_PORT=8509 flutter test --dart-define=SHOP_ADDRESS=http://127.0.0.1:8500
/// --dart-define=GCC_STOREFRONTS_ENABLED=true test/served_world/the_app_is_driven_on_a_computer.dart`
void main() {
  final LiveTestWidgetsFlutterBinding binding = LiveTestWidgetsFlutterBinding()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('the app is driven', (WidgetTester tester) async {
    expect(AppConstants.baseUrl, ServedWorld.address);
    await _Driver(tester, binding).run();
  }, timeout: const Timeout(Duration(hours: 6)));
}

class _APhoneWithoutANetworkNowAndThen extends OnlyThisMachine {
  static bool isOffline = false;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (Uri address, String? _, int? __) {
          if (isOffline || !ServedWorld.isOfThisMachine(address)) {
            throw SocketException('No way to ${address.host}');
          }
          return Socket.startConnect(address.host, address.port);
        };
}

/// The files of the phone: the one picture that was put on it.
class _TheFilesOfThePhone extends FilePicker {
  _TheFilesOfThePhone(this.picture);

  final String Function() picture;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    final path = picture();
    if (path.isEmpty) return null;
    final written = await File(path).readAsBytes();
    return FilePickerResult([
      PlatformFile(
          path: path,
          name: path.split('/').last,
          size: written.length,
          bytes: withData ? written : null,
          readStream: withReadStream ? Stream.value(written) : null)
    ]);
  }
}

class _Driver {
  _Driver(this.tester, this.binding);

  final WidgetTester tester;
  final TestWidgetsFlutterBinding binding;

  final List<Map<String, Object?>> _asked = [];
  final List<String> _thrown = [];
  final List<String> _askedOfThePhone = [];
  final List<Object?> _answers = [];
  final Map<String, int> _broken = {};
  int _underWay = 0;
  String _picture = '';

  Future<void> run() async {
    FilePicker.platform = _TheFilesOfThePhone(() => _picture);
    await _beAsLargeAs(const Size(392, 850), 2.75);
    HttpOverrides.global = _APhoneWithoutANetworkNowAndThen();
    await beAPhone(binding);
    _answerAsAPhone();
    await readTheAppsLetters();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    WebViewPlatform.instance = APageThatPays();
    await Firebase.initializeApp();

    final FlutterExceptionHandler? before = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      // The answer tells it shortly, the log of the program whole.
      if (_thrown.isEmpty) debugPrint('$details');
      _thrown.add(
          '${details.exceptionAsString().split('\n').take(3).join(' ')} @ ${_placeOf(details)}');
    };

    final HttpServer server = await HttpServer.bind(
        '127.0.0.1', int.parse(Platform.environment['DRIVER_PORT'] ?? '8509'));
    final List<HttpRequest> orders = [];
    final StreamSubscription<HttpRequest> heard = server.listen(orders.add);
    debugPrint('driven at ${server.port}');
    bool isOver = false;
    while (!isOver) {
      if (orders.isEmpty) {
        await _pump(50);
        continue;
      }
      final HttpRequest order = orders.removeAt(0);
      final String name = order.uri.path.substring(1);
      Object? answer;
      try {
        final String body = await utf8.decodeStream(order);
        answer = await _obey(name,
            body.isEmpty ? {} : json.decode(body) as Map<String, dynamic>);
      } catch (error, trace) {
        answer = {
          'failed': '$error',
          'trace': '$trace'.split('\n').take(6).join('\n')
        };
      }
      order.response.headers.contentType = ContentType.json;
      order.response.write(json.encode(answer));
      await order.response.close();
      isOver = name == 'end';
    }
    await heard.cancel();
    await server.close();
    await tester.pumpWidget(const SizedBox.shrink());
    FlutterError.onError = before;
    await binding.setSurfaceSize(null);
    tester.view.reset();
    await _pump(3000);
  }

  /// A test on a computer draws on a sheet of its own size inside the phone's, and both have to be told.
  Future<void> _beAsLargeAs(Size size, double ratio) async {
    tester.view.devicePixelRatio = ratio;
    tester.view.physicalSize = size * ratio;
    await binding.setSurfaceSize(size);
  }

  /// What the clock, the line at the foot and the keyboard of a phone take of its screen.
  void _keepClear(Map<String, dynamic> order) {
    final double ratio = tester.view.devicePixelRatio;
    double? asked(String edge) =>
        order[edge] is num ? (order[edge] as num) * ratio : null;
    final ui.ViewPadding edges = tester.view.viewPadding;
    final double top = asked('top') ?? edges.top;
    final double bottom = asked('bottom') ?? edges.bottom;
    final double keyboard = asked('keyboard') ?? tester.view.viewInsets.bottom;

    tester.view.viewPadding = FakeViewPadding(top: top, bottom: bottom);
    tester.view.padding =
        FakeViewPadding(top: top, bottom: keyboard > 0 ? 0 : bottom);
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  }

  String _placeOf(FlutterErrorDetails details) =>
      '${details.stack ?? ''}'
          .split('\n')
          .where((line) => line.contains('package:syriapharmacy'))
          .take(2)
          .join(' < ') +
      (details.informationCollector
              ?.call()
              .map((node) => node.toString())
              .where((line) => line.contains('.dart:'))
              .take(1)
              .join() ??
          '');

  /// The parts of a phone the app asks: a picture from its gallery, a file, a way out to another app. What was asked is kept.
  void _answerAsAPhone() {
    final TestDefaultBinaryMessenger phone = binding.defaultBinaryMessenger;
    void hear(String channel, Object? Function(MethodCall call) answer) {
      phone.setMockMethodCallHandler(MethodChannel(channel),
          (MethodCall call) async {
        _askedOfThePhone.add('$channel ${call.method} ${call.arguments}'
            .replaceAll(RegExp(r'\s+'), ' ')
            .characters
            .take(300)
            .toString());
        return answer(call);
      });
    }

    hear(
        'plugins.flutter.io/image_picker',
        (call) => call.method == 'pickMultiImage' ||
                call.method == 'pickMultipleMedia' ||
                call.method == 'pickMedia'
            ? <String>[_picture]
            : call.method == 'retrieve'
                ? null
                : _picture);
    hear('plugins.flutter.io/url_launcher', (_) => true);
    hear('dev.fluttercommunity.plus/share', (_) => 'shared');
    hear(
        'dev.fluttercommunity.plus/connectivity',
        (_) => <String>[
              _APhoneWithoutANetworkNowAndThen.isOffline ? 'none' : 'wifi'
            ]);
    hear(
        'miguelruivo.flutter.plugins.filepicker',
        (_) => [
              {
                'name': _picture.split('/').last,
                'path': _picture,
                'size': _picture.isEmpty ? 0 : File(_picture).lengthSync()
              }
            ]);
    hear('flutter.baseflow.com/permissions/methods', (call) {
      final Object? asked = call.arguments;
      return call.method == 'requestPermissions' && asked is List
          ? {for (final Object? one in asked) one: 1}
          : 1;
    });
    hear(
        'flutter.baseflow.com/geolocator',
        (call) => switch (call.method) {
              'checkPermission' || 'requestPermission' => 3,
              'isLocationServiceEnabled' => true,
              'getCurrentPosition' || 'getLastKnownPosition' => {
                  'latitude': 24.7136,
                  'longitude': 46.6753,
                  'timestamp': DateTime.now().millisecondsSinceEpoch,
                  'accuracy': 5.0,
                  'altitude': 0.0,
                  'heading': 0.0,
                  'speed': 0.0,
                  'speed_accuracy': 0.0,
                  'altitude_accuracy': 0.0,
                  'heading_accuracy': 0.0,
                  'is_mocked': false
                },
              _ => null,
            });
    hear('open_file', (_) => '{"type":0,"message":"done"}');
    hear('vn.hunghd/downloader',
        (call) => call.method == 'enqueue' ? 'a-task' : null);
  }

  Future<void> _pump([int milliseconds = 300]) async {
    for (int past = 0; past < milliseconds; past += 50) {
      await tester.pump(const Duration(milliseconds: 50));
      final Object? thrown = tester.takeException();
      if (thrown != null) _thrown.add('$thrown'.split('\n').take(3).join(' '));
    }
  }

  Future<void> _settle([int most = 40000]) async {
    final Stopwatch watch = Stopwatch()..start();
    int quiet = 0;
    while (quiet < 400 && watch.elapsedMilliseconds < most) {
      await _pump(100);
      quiet = _underWay == 0 ? quiet + 100 : 0;
    }
  }

  void _listen() {
    _underWay = 0;
    final Expando<Map<String, Object?>> kept = Expando();
    Map<String, Object?> of(RequestOptions request) =>
        kept[request] ?? <String, Object?>{};
    di.sl<Dio>().interceptors.add(InterceptorsWrapper(
          onRequest: (request, handler) {
            _underWay++;
            // The app asks the machine itself how wide it is, and a computer of tests answers for its own window.
            if (tester.view.physicalSize.shortestSide /
                    tester.view.devicePixelRatio <
                600) {
              request.path =
                  request.path.replaceFirst('device=tablet', 'device=mobile');
              if (request.queryParameters['device'] == 'tablet') {
                request.queryParameters['device'] = 'mobile';
              }
            }
            final Object? data = request.data;
            _asked.add(kept[request] = {
              'method': request.method,
              'path': request.path.replaceFirst(AppConstants.baseUrl, ''),
              if (request.queryParameters.isNotEmpty)
                'query': '${request.queryParameters}',
              if (data != null)
                'sent': data is FormData
                    ? '${Map.fromEntries(data.fields)} files: ${data.files.map((file) => file.key).toList()}'
                    : '$data',
              'market': request.headers.entries
                  .where((header) =>
                      header.key.toLowerCase().contains('storefront') ||
                      header.key.toLowerCase().contains('country'))
                  .map((header) => '${header.value}')
                  .join(),
            });
            final MapEntry<String, int>? broken = _broken.entries
                .where((one) => request.path.contains(one.key))
                .firstOrNull;
            if (broken != null) {
              return handler.reject(
                  DioException.badResponse(
                      statusCode: broken.value,
                      requestOptions: request,
                      response: Response(
                          requestOptions: request,
                          statusCode: broken.value,
                          data: {'message': 'Server Error'})),
                  true);
            }
            handler.next(request);
          },
          onResponse: (response, handler) {
            _underWay--;
            of(response.requestOptions)['status'] = response.statusCode;
            _answers.add([of(response.requestOptions), response.data]);
            handler.next(response);
          },
          onError: (error, handler) {
            _underWay--;
            of(error.requestOptions)['status'] =
                error.response?.statusCode ?? 'none';
            of(error.requestOptions)['said'] =
                '${error.response?.data ?? error.message}'
                    .characters
                    .take(300)
                    .toString();
            handler.next(error);
          },
        ));
  }

  Future<Object?> _obey(String name, Map<String, dynamic> order) async {
    switch (name) {
      case 'start': // {"kept": {…}}: a phone the app was never on, holding only what is given
        SharedPreferences.setMockInitialValues(
            (order['kept'] as Map<String, dynamic>? ?? {})
                .cast<String, Object>());
        if (di.sl.isRegistered<SharedPreferences>()) await _close();
        await _open();
      case 'restart': // the app closed and opened again on the same phone
        await _close();
        await _open();
      case 'phone': // {"width", "height", "ratio", "top", "bottom", "keyboard", "letters", "still", "offline", "broken": {"/api/…": 500}, "picture"}
        if (order.containsKey('width')) {
          await _beAsLargeAs(
              Size((order['width'] as num).toDouble(),
                  (order['height'] as num).toDouble()),
              (order['ratio'] as num? ?? 2.75).toDouble());
        }
        _keepClear(order);
        if (order.containsKey('letters')) {
          tester.platformDispatcher.textScaleFactorTestValue =
              (order['letters'] as num).toDouble();
        }
        if (order.containsKey('still')) {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              FakeAccessibilityFeatures(
                  disableAnimations: order['still'] as bool);
        }
        _APhoneWithoutANetworkNowAndThen.isOffline =
            order['offline'] as bool? ??
                _APhoneWithoutANetworkNowAndThen.isOffline;
        if (order.containsKey('broken')) {
          _broken
            ..clear()
            ..addAll((order['broken'] as Map<String, dynamic>).cast());
        }
        _picture = order['picture'] as String? ?? _picture;
        await _pump(500);
      case 'go': // {"to": "/…", "how": "push|go"}
        _forget();
        if (order['how'] == 'go') {
          RouterHelper.goRoutes.go(order['to'] as String);
        } else {
          unawaited(RouterHelper.goRoutes.push(order['to'] as String));
        }
        await _settle(order['most'] as int? ?? 40000);
      case 'back':
        _forget();
        await binding.handlePopRoute();
        await _settle();
      case 'tap': // {"at": n} of the last list, or {"text"|"icon"|"type": …, "nth"}
        final Finder wanted = _wanted(order);
        final Rect place = tester.getRect(wanted);
        _forget();
        if (order['long'] == true) {
          await tester.longPress(wanted, warnIfMissed: false);
        } else {
          await tester.tapAt(place.center);
        }
        await _settle(order['most'] as int? ?? 40000);
      case 'write': // {"nth": 0, "text": "…"}
        final Finder field = _nthField(order['nth'] as int? ?? 0);
        await tester.ensureVisible(field);
        await _pump(200);
        _forget();
        await tester.enterText(field, order['text'] as String);
        if (order['send'] == true) {
          await tester.testTextInput.receiveAction(
              TextInputAction.values.byName('${order['with'] ?? 'done'}'));
        }
        await _settle();
      case 'scroll': // {"by": pixels, "nth": which list, "sideways": bool}
        _forget();
        final Iterable<ScrollPosition> lists = find
            .byType(Scrollable)
            .hitTestable()
            .evaluate()
            .map((one) =>
                ((one as StatefulElement).state as ScrollableState).position)
            .where((position) =>
                position.hasContentDimensions &&
                position.maxScrollExtent > 0 &&
                (position.axis == Axis.horizontal) ==
                    (order['sideways'] == true));
        if (lists.isNotEmpty) {
          final ScrollPosition list = order['nth'] == null
              ? lists.reduce((one, other) =>
                  other.viewportDimension > one.viewportDimension ? other : one)
              : lists.elementAt(order['nth'] as int);
          final double to = (list.pixels + (order['by'] as num))
              .clamp(list.minScrollExtent, list.maxScrollExtent)
              .toDouble();
          final bool isMoved = to != list.pixels;
          unawaited(list.animateTo(to,
              duration: const Duration(milliseconds: 250),
              curve: Curves.linear));
          await _settle();
          return {
            ..._seen(order),
            'moved': isMoved,
            'end': list.pixels >= list.maxScrollExtent - 1
          };
        }
        return {..._seen(order), 'moved': false, 'end': true};
      case 'pull': // refreshes by pulling the page down
        _forget();
        await tester.fling(find.byType(Scrollable).hitTestable().first,
            const Offset(0, 500), 1200);
        await _settle();
      case 'wait':
        await _pump(order['for'] as int? ?? 1000);
      case 'see':
        break;
      case 'picture':
        await _photograph(
            order['to'] as String, (order['ratio'] as num? ?? 1).toDouble());
        return {'kept': order['to']};
      case 'film': // {"to": folder, "tap": {…} or "go": "/…" or "back": true, "frames", "every": ms of the app, "slow": how many times slower}
        _forget();
        await _film(order);
        return {'kept': order['to']};
      case 'forget':
        _forget();
      case 'end':
        return {'over': true};
      default:
        throw ArgumentError('No such order: $name');
    }
    return _seen(order);
  }

  Future<void> _close() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(1500);
    await di.sl.reset();
    StorefrontScope.publish(null);
    RouterHelper.goRoutes.go(RouterHelper.splashScreen);
  }

  Future<void> _open() async {
    _forget();
    await app.main();
    // The app takes the errors for its health report, and hands them on.
    _listen();
    await _settle(60000);
  }

  void _forget() {
    _asked.clear();
    _answers.clear();
    _thrown.clear();
    _askedOfThePhone.clear();
  }

  Finder _wanted(Map<String, dynamic> order) {
    if (order.containsKey('at')) {
      return find.byElementPredicate(
          (Element element) => element == _controls[order['at'] as int].$1);
    }
    final Finder all = (order.containsKey('text')
            ? find.text(order['text'] as String)
            : order.containsKey('has')
                ? find.textContaining(order['has'] as String)
                : order.containsKey('icon')
                    ? find.byWidgetPredicate((widget) =>
                        widget is Icon &&
                        widget.icon?.codePoint == order['icon'])
                    : find.byWidgetPredicate(
                        (widget) => _nameOf(widget) == order['type']))
        .hitTestable();
    final int count = all.evaluate().length;
    if (count == 0) {
      throw StateError('Not on the screen: $order. What is: ${_written()}');
    }
    final int nth = order['nth'] as int? ?? 0;
    return all.at(nth < 0 ? count + nth : nth);
  }

  String _nameOf(Widget widget) => '${widget.runtimeType}'.split('<').first;

  List<(Element, Map<String, Object?>)> _controls = [];

  /// Everything a finger can do something to where it is now drawn, once each: the outermost of what lies in one place.
  /// The nth field of what is on the screen, counted from the end when it is under nought: a sheet's own fields come after the page's.
  Finder _nthField(int nth) {
    final Finder fields = find.byType(EditableText);
    return fields.at(nth < 0 ? fields.evaluate().length + nth : nth);
  }

  void _findTheControls() {
    final List<(Element, Map<String, Object?>)> found = [];
    final Size screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    bool isAControl(Widget widget) => switch (widget) {
          InkResponse() => widget.onTap != null,
          GestureDetector() => widget.onTap != null || widget.onTapDown != null,
          ButtonStyleButton() => widget.onPressed != null,
          IconButton() => widget.onPressed != null,
          Switch() => widget.onChanged != null,
          CupertinoSwitch() => widget.onChanged != null,
          Checkbox() => widget.onChanged != null,
          Radio() => true,
          EditableText() => true,
          PopupMenuButton() => widget.enabled,
          _ => false,
        };
    for (final Element element
        in find.byWidgetPredicate(isAControl).hitTestable().evaluate()) {
      final Rect place =
          tester.getRect(find.byElementPredicate((one) => one == element));
      if (!(Offset.zero & screen).overlaps(place)) continue;
      if (found.any((one) => one.$2['place'] == '$place')) continue;
      final List<String> says = [];
      void read(Element part) {
        final Widget widget = part.widget;
        if (widget is Text) {
          final String text =
              widget.data ?? widget.textSpan?.toPlainText() ?? '';
          if (text.isNotEmpty) says.add(text);
        } else if (widget is Icon && widget.icon != null) {
          says.add('icon:${widget.icon!.codePoint}');
        } else if (widget is Image) {
          final String image = '${widget.image}';
          final RegExpMatch? file =
              RegExp(r'[\w.-]+\.(png|jpg|jpeg|webp|svg|gif)').firstMatch(image);
          says.add('image:${file?[0] ?? ''}');
        } else if (widget is Tooltip) {
          says.add('tip:${widget.message}');
        } else if (widget is Semantics && widget.properties.label != null) {
          says.add('label:${widget.properties.label}');
        }
        part.visitChildren(read);
      }

      final Widget widget = element.widget;
      if (widget is! EditableText) read(element);
      final Object? within = found
          .where((one) => one.$2['says'] == says.take(6).join(' | '))
          .where((one) =>
              (place.center -
                      tester.getCenter(
                          find.byElementPredicate((it) => it == one.$1)))
                  .distance <
              4)
          .firstOrNull;
      if (within != null) continue;
      if (widget is EditableText) {
        says.add('field:${widget.controller.text}');
      }
      String owner = '';
      element.visitAncestorElements((above) {
        final String name = _nameOf(above.widget);
        if (_ofTheApp.hasMatch(name) && !_ofFlutter.contains(name)) {
          owner = name;
          return false;
        }
        return true;
      });
      found.add((
        element,
        {
          'kind': _nameOf(widget),
          'says': says.take(6).join(' | '),
          'in': owner,
          'place': '$place',
          if (widget is Switch) 'on': widget.value,
          if (widget is Checkbox) 'on': widget.value,
        }
      ));
    }
    _controls = found;
  }

  static final RegExp _ofTheApp = RegExp(
      r'(Screen|Widget|Card|Sheet|Page|View|Tile|Bar|Button|Dialog|Row|Section|Item|Field|List|Carousel|Rail)\d?$');
  static const Set<String> _ofFlutter = {
    'ListView',
    'GridView',
    'CustomScrollView',
    'SingleChildScrollView',
    'PageView',
    'ListTile',
    'AppBar',
    'Row',
    'Card',
    'Dialog',
    'InkWell',
    'IconButton',
    'TextButton',
    'ElevatedButton',
    'OutlinedButton',
    'TextField',
    'TextFormField',
    'NestedScrollView',
    'NavigationToolbar',
    'SliverAppBar',
    'TabBar',
    'TabBarView',
    'KeepAlive',
    'RawView',
    'View',
    'SliverList',
    'SliverGrid',
    'BottomSheet',
    'DropdownButton',
    'PopupMenuButton',
    'SnackBar',
    'DropdownButtonFormField',
    'SafeArea',
    'CupertinoButton',
    'Scrollbar',
    'RawScrollbar',
    'ScrollView',
  };

  List<String> _written() => find
      .byType(RichText)
      .evaluate()
      .map((Element text) => (text.widget as RichText).text.toPlainText())
      .map((text) => text.replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((text) =>
          text.isNotEmpty &&
          text.codeUnits.any((unit) => unit < 0xE000 || unit > 0xF8FF))
      .toList();

  /// What of an answer can be read on the page: its words as they are, its numbers as they are or as an amount.
  List<Map<String, Object?>> _readOfTheAnswers(List<String> written) {
    final String page = written.join('\n').replaceAll(',', '');
    final List<Map<String, Object?>> all = [];
    for (final Object? one in _answers) {
      final Map<String, Object?> asked =
          (one as List)[0] as Map<String, Object?>;
      final Set<String> shown = {};
      int values = 0;
      void walk(Object? value, String key) {
        if (value is Map) {
          value.forEach((name, inner) => walk(inner, '$name'));
        } else if (value is List) {
          for (final Object? inner in value) {
            walk(inner, key);
          }
        } else if (value is String && value.trim().length > 2) {
          values++;
          if (page.contains(
              value.replaceAll(RegExp(r'\s+'), ' ').replaceAll(',', '').trim()))
            shown.add('$key: $value');
        } else if (value is num && value.abs() > 9) {
          values++;
          if (RegExp('(?<![\\d.])${value.toStringAsFixed(2)}(?!\\d)')
                  .hasMatch(page) ||
              (value is int &&
                  RegExp('(?<![\\d.])$value(?!\\d)').hasMatch(page))) {
            shown.add('$key: $value');
          }
        }
      }

      walk(one[1], '');
      all.add({
        'asked': '${asked['method']} ${asked['path']}',
        'values': values,
        'read': shown.length,
        'such as': shown
            .take(4)
            .map((text) => text.characters.take(80).toString())
            .toList()
      });
    }
    return all;
  }

  Map<String, Object?> _seen(Map<String, dynamic> order) {
    final List<String> written = _written();
    final Set<String> parts = {
      for (final Element one in find
          .byWidgetPredicate((widget) => RegExp(
                  r'(Screen\d?|Page|View|List|Tile|Sections|Card|Boundary|Diagnostics|Bar|Button|Details|TheScreen|Widget)$')
              .hasMatch(_nameOf(widget)))
          .evaluate())
        _nameOf(one.widget)
    };
    if (order['controls'] == true) _findTheControls();
    return {
      'at': _place(),
      'written': written.length > 160 ? written.sublist(0, 160) : written,
      'asked': List.of(_asked),
      'read': _readOfTheAnswers(written),
      'thrown': _thrown.toSet().toList(),
      'phone': List.of(_askedOfThePhone),
      'parts': parts.toList(),
      'sheets': find.byType(ModalBarrier).evaluate().length,
      'moving': binding.transientCallbackCount,
      'market': StorefrontScope.current,
      'direction': _direction(),
      if (order['controls'] == true)
        'controls': [for (final one in _controls) one.$2],
    };
  }

  String _direction() {
    final Iterable<Element> pages = find.byType(Scaffold).evaluate();
    return pages.isEmpty ? '' : Directionality.of(pages.last).name;
  }

  String _place() {
    try {
      final configuration =
          RouterHelper.goRoutes.routerDelegate.currentConfiguration;
      return configuration.matches
          .map((match) => match.matchedLocation)
          .join(' > ');
    } catch (_) {
      return '';
    }
  }

  /// One picture after the other of what an act sets in motion. The app's own clock goes slower meanwhile, as a picture takes longer
  /// than a frame.
  Future<void> _film(Map<String, dynamic> order) async {
    final int every = order['every'] as int? ?? 40;
    final int slow = order['slow'] as int? ?? 10;
    final int frames = order['frames'] as int? ?? 30;
    final Finder? pressed = order['tap'] == null
        ? null
        : _wanted(order['tap'] as Map<String, dynamic>);

    timeDilation = slow.toDouble();
    final Stopwatch watch = Stopwatch()..start();
    if (pressed != null) await tester.tapAt(tester.getCenter(pressed));
    if (order['go'] case final String place) {
      unawaited(RouterHelper.goRoutes.push(place));
    }
    if (order['back'] == true) await binding.handlePopRoute();

    for (int frame = 0; frame < frames; frame++) {
      final int early = frame * every * slow - watch.elapsedMilliseconds;
      await _pump(early > 0 ? early : 1);
      await _photograph('${order['to']}/${'$frame'.padLeft(3, '0')}.png',
          (order['ratio'] as num? ?? 1).toDouble());
    }
    timeDilation = 1;
    await _settle();
  }

  Future<void> _photograph(String file, double ratio) async {
    final RenderView view = binding.renderViews.first;
    // ignore: invalid_use_of_protected_member
    final OffsetLayer layer = view.layer! as OffsetLayer;
    final ui.Image image = await layer.toImage(
        Offset.zero & tester.view.physicalSize,
        pixelRatio: ratio / tester.view.devicePixelRatio);
    final ByteData? bytes =
        await image.toByteData(format: ui.ImageByteFormat.png);
    await File(file).create(recursive: true);
    await File(file).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  }
}
