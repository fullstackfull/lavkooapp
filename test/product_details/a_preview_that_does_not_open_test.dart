import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/enums/preview_type.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_of_a_file.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_of_a_sound.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';

import '../a_shop_of_fakes.dart';
import '../app_screen_harness.dart';
import '../theme_v2/worn.dart';

ProductDetailsController _details() => ProductDetailsController(
    productDetailsServiceInterface: LooseProductDetailsService());

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    void hear(String channel, Object? Function(MethodCall call) answer) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
                MethodChannel(channel), (call) async => answer(call));
    hear('xyz.luan/audioplayers.global', (_) => null);
    hear(
        'xyz.luan/audioplayers',
        (call) => call.method == 'setSourceUrl'
            ? throw PlatformException(code: 'cannot be opened')
            : null);
    hear('vn.hunghd/downloader', (_) => null);
    await FlutterDownloader.initialize();
  });

  Future<void> open(WidgetTester tester, String file,
      {double textScale = 1}) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => _details(),
      child: wearing(
        lookOf(const {}, Brightness.dark),
        Builder(
            builder: (context) => TextButton(
                onPressed: () => PreviewSheet.open(context,
                    url: 'http://127.0.0.1/$file',
                    name: 'A book',
                    file: file,
                    photo: ''),
                child: const Text('open'))),
        language: 'en',
        textScale: textScale,
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a sound the phone does not play is offered to be kept',
      (tester) async {
    await open(tester, 'chapter.mp3');
    expect(find.byType(PreviewOfASound), findsOneWidget);
    expect(find.byType(PreviewOfAFile), findsNothing);

    await tester.tap(find.byType(LavkooRoundGlass));
    await tester.pump();
    expect(find.byType(LavkooRings), findsOneWidget,
        reason: 'it says that it is fetched');
    await tester.pump(AudioPlayer.preparationTimeout);
    await tester.pumpAndSettle();
    expect(find.byType(PreviewOfASound), findsNothing);
    expect(find.text('chapter.mp3'), findsOneWidget);
    expect(find.text(words('en', 'download_now')), findsOneWidget);
  });

  testWidgets('a file is drawn as what it is, with large letters too',
      (tester) async {
    await open(tester, 'chapter.epub', textScale: 1.6);
    expect(find.text('epub'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a picture is a picture in every shape the shop keeps one in', () {
    for (final shape in ['jpg', 'jpeg', 'png', 'webp', 'gif']) {
      expect(
          _details().getFileType('http://x/preview.$shape'), PreviewType.image,
          reason: shape);
    }
  });
}
