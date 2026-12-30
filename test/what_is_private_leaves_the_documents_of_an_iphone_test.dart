import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:syriapharmacy/features/health/calculators/bmi_calculator_screen.dart';
import 'package:syriapharmacy/helper/private_files.dart';

import 'app_screen_harness.dart';

/// The documents of an iPhone are open in Files. An earlier version kept the readings there beside the invoices.
void main() {
  late Directory phone;
  late Directory documents;
  late Directory support;

  setUp(() {
    phone = Directory.systemTemp.createTempSync('phone');
    documents = Directory('${phone.path}/Documents')..createSync();
    support = Directory('${phone.path}/Support')..createSync();
    PrivateFiles.forget();
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (MethodCall asked) async =>
                asked.method == 'getApplicationSupportDirectory'
                    ? support.path
                    : documents.path);
  });

  tearDown(() async {
    await Hive.close();
    PrivateFiles.forget();
    phone.deleteSync(recursive: true);
  });

  void write(String name, [String text = 'text']) =>
      File('${documents.path}/$name').writeAsStringSync(text);

  Set<String> names(Directory of) => <String>{
        for (final FileSystemEntity one in of.listSync())
          one.uri.pathSegments.lastWhere((String part) => part.isNotEmpty)
      };

  Future<Directory> start() =>
      PrivateFiles.moved(from: documents, into: support);

  testWidgets('a reading of before is on its page, and no longer in Files',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.runAsync(() async {
        Hive.init(documents.path);
        final Box<dynamic> before = await Hive.openBox('bmi');
        await before.put('height', 183.0);
        await Hive.close();
        write('invoice-7.pdf');
        Hive.init((await PrivateFiles.directory()).path);
        await Hive.openBox<dynamic>('bmi');
      });
      await ScreenHarness.open(tester,
          screen: const BMICalculatorScreen(),
          screenSize: const Size(560, 1800),
          providers: const []);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(seconds: 2));

      expect(find.textContaining('183'), findsWidgets);
      expect(names(documents), <String>{'invoice-7.pdf'});
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('an iPhone that names no private folder still opens the readings',
      (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (MethodCall asked) async =>
                asked.method == 'getApplicationSupportDirectory'
                    ? throw PlatformException(code: 'no folder')
                    : documents.path);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.runAsync(() async {
        Hive.init(documents.path);
        await (await Hive.openBox<dynamic>('bmi')).put('height', 183.0);
        await Hive.close();
        Hive.init((await PrivateFiles.directory()).path);
        await Hive.openBox<dynamic>('bmi');
      });
      await ScreenHarness.open(tester,
          screen: const BMICalculatorScreen(),
          screenSize: const Size(560, 1800),
          providers: const []);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining('183'), findsWidgets);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('what people look for in Files stays there, and all else goes',
      () async {
    const Set<String> theirs = <String>{
      'invoice-7.pdf',
      'order.pdf',
      'a book.zip',
      'health.pdf'
    };
    const Set<String> ours = <String>{
      'health_readings.hive',
      'period_tracker.hive',
      'period_tracker.lock',
      'health.db',
      'health.db-wal',
      'cache_response_new_db.sqlite',
      'cache_response_new_db.sqlite-shm',
      'largeIcon',
      'bigPicture',
    };
    <String>{...theirs, ...ours}.forEach(write);

    final Directory own = await start();
    expect(names(documents), theirs);
    expect(names(own), ours);
    expect(names(support), hasLength(1), reason: 'nothing is left half done');
  });

  test('a later start leaves the newer readings alone', () async {
    write('water.hive', 'old');
    final Directory own = await start();
    File('${own.path}/water.hive').writeAsStringSync('newer');
    // The phone was switched off before the old one was gone.
    write('water.hive', 'old');

    expect((await start()).path, own.path);
    expect(File('${own.path}/water.hive').readAsStringSync(), 'newer');
    expect(names(documents), isEmpty);
  });

  test('a start that was broken off begins again', () async {
    write('water.hive', 'whole');
    Directory('${support.path}/private.begun').createSync();
    File('${support.path}/private.begun/water.hive').writeAsStringSync('who');

    final Directory own = await start();
    expect(File('${own.path}/water.hive').readAsStringSync(), 'whole');
  });

  test('a phone that cannot write there goes on with what it has', () async {
    write('water.hive', 'whole');
    support.deleteSync();
    File(support.path).writeAsStringSync('in the way');

    expect((await start()).path, documents.path);
    expect(File('${documents.path}/water.hive').readAsStringSync(), 'whole');
  });

  test('on every other phone all stays where it is', () async {
    write('water.hive');
    expect((await PrivateFiles.directory()).path, documents.path);
    expect(names(documents), <String>{'water.hive'});
  });
}
