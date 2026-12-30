import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the build of the store asks of a phone and lets in. `docs/what-lies-on-the-phone.md` is the written list the store forms are
/// filled in from, and the build equals it.
void main() {
  String read(String path) =>
      File(path).readAsStringSync().replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');

  final String written =
      File('docs/what-lies-on-the-phone.md').readAsStringSync();
  final String manifest = read('android/app/src/main/AndroidManifest.xml');
  final String plist = read('ios/Runner/Info.plist');

  String? attribute(String tag, String name) =>
      RegExp('android:$name="([^"]*)"').firstMatch(tag)?.group(1);

  Iterable<String> tags(String xml, String names) =>
      RegExp('<(?:$names)\\b[^>]*>').allMatches(xml).map((it) => it.group(0)!);

  /// The manifests of the packages the app is built with: what they ask for becomes the app's.
  final Map<String, String> packages = <String, String>{
    for (final dynamic one in (jsonDecode(
            File('.dart_tool/package_config.json').readAsStringSync())
        as Map<String, dynamic>)['packages'] as List<dynamic>)
      if ('${one['rootUri']}'.startsWith('file:'))
        if (File(
                '${Uri.parse('${one['rootUri']}').toFilePath()}/android/src/main/AndroidManifest.xml')
            case final File file when file.existsSync())
          one['name'] as String: read(file.path),
  };

  group('Android', () {
    test('asks for the permissions that are written, and up to where', () {
      final Set<String> asked = <String>{
        for (final String tag in tags(manifest, 'uses-permission'))
          if (!tag.contains('tools:node="remove"'))
            '`${attribute(tag, 'name')!.split('.').last}`'
                '${attribute(tag, 'maxSdkVersion') == null ? '' : ' to ${attribute(tag, 'maxSdkVersion')}'}',
      };
      final Set<String> listed = <String>{
        for (final RegExpMatch row
            in RegExp(r'^\| (`[A-Z_]+`(?: to \d+)?) \|', multiLine: true)
                .allMatches(written))
          row.group(1)!,
      };

      expect(asked, listed);
      expect(asked.join(), isNot(contains('BLUETOOTH')));
      expect(asked.join(), isNot(contains('READ_MEDIA_AUDIO')));
      for (final MapEntry(key: package, value: its) in packages.entries) {
        for (final String tag in tags(its, 'uses-permission')) {
          final String name = attribute(tag, 'name')!.split('.').last;
          expect(listed.any((one) => one.startsWith('`$name`')), isTrue,
              reason: '$package asks for $name, which is not written');
        }
      }
    });

    test('opens no part of itself to other apps without need', () {
      const String parts = 'activity|activity-alias|receiver|service|provider';
      final List<String> open = <String>[
        for (final MapEntry(key: whose, value: xml)
            in <String, String>{'the app': manifest, ...packages}.entries)
          for (final String tag in tags(xml, parts))
            if (attribute(tag, 'exported') == 'true' &&
                attribute(tag, 'permission') == null)
              '$whose ${attribute(tag, 'name')}',
      ];

      expect(
          open,
          unorderedEquals(<String>[
            'the app .MainActivity',
            // The way back from the browser of a Facebook sign-in.
            'the app com.facebook.CustomTabActivity',
          ]));
    });

    test('speaks https only, and a debug build http too', () {
      expect(read('android/app/src/main/res/xml/network_security_config.xml'),
          contains('<base-config cleartextTrafficPermitted="false">'));
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(read('android/app/src/debug/res/xml/network_security_config.xml'),
          contains('<base-config cleartextTrafficPermitted="true">'));
    });
  });

  group('iOS', () {
    test('speaks https only, but for an address in the same room', () {
      expect(plist, isNot(contains('NSAllowsArbitraryLoads')));
      expect(plist, isNot(contains('NSExceptionDomains')));
      expect(
          RegExp(r'<key>NSAllowsLocalNetworking</key>\s*<true/>')
              .hasMatch(plist),
          isTrue);
    });

    test('asks for what is written, and for the place only while it is used',
        () {
      final Set<String> asked = <String>{
        for (final RegExpMatch it
            in RegExp(r'<key>(NS\w+UsageDescription)</key>').allMatches(plist))
          '`${it.group(1)}`',
      };
      expect(asked, <String>{
        for (final RegExpMatch row
            in RegExp(r'^\| (`NS\w+`) \|', multiLine: true).allMatches(written))
          row.group(1)!,
      });
      expect(asked.join(), isNot(contains('LocationAlways')));
    });

    test('carries its own privacy manifest into the app', () {
      final String privacy =
          File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
      expect(privacy, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
      expect(privacy, contains('NSPrivacyCollectedDataTypes'));
      expect(
          File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
          matches(RegExp(
              r'isa = PBXResourcesBuildPhase;[\s\S]*?PrivacyInfo\.xcprivacy in Resources[\s\S]*?End PBXResourcesBuildPhase')));
    });
  });

  test('a web page of the app can be looked into in a debug build only', () {
    for (final FileSystemEntity file
        in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final RegExpMatch it in RegExp(
              r'(?:enableDebugging\(|isInspectable:|setInspectable\()\s*([\w.]+)')
          .allMatches(file.readAsStringSync())) {
        expect(it.group(1), 'kDebugMode', reason: file.path);
      }
    }
  });
}
