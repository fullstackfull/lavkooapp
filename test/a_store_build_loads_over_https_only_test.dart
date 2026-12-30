import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/helper/only_https.dart';

void main() {
  test('a build of the store asks for a picture over https', () {
    expect(onlyHttps('http://shop.example/a.jpg?x=http://b', isStore: true),
        'https://shop.example/a.jpg?x=http://b');
    expect(onlyHttps('HTTP://shop.example/a.jpg', isStore: true),
        'https://shop.example/a.jpg');
    expect(onlyHttps('https://shop.example/a.jpg', isStore: true),
        'https://shop.example/a.jpg');
    expect(onlyHttps('', isStore: true), '');
  });

  test('an address of the developer stays as it is', () {
    for (final String address in <String>[
      'http://127.0.0.1:8000/a.jpg',
      'http://10.0.2.2/a.jpg',
      'http://192.168.1.4:8000/a.jpg',
      'http://172.20.0.2/a.jpg',
      'http://localhost/a.jpg',
    ]) {
      expect(onlyHttps(address, isStore: true), address);
    }
    expect(onlyHttps('http://shop.example/a.jpg', isStore: false),
        'http://shop.example/a.jpg');
    expect(onlyHttps('http://10.example.com/a.jpg', isStore: true),
        'https://10.example.com/a.jpg');
  });

  test('every place that loads a picture, a film or a file goes through it',
      () {
    final RegExp loads = RegExp(
        r'Image\.network\(|CachedNetworkImage\(|CachedNetworkImageProvider\(|networkUrl\(|\.getUrl\(|http\.get\(|FlutterDownloader\.enqueue\(');
    for (final FileSystemEntity file
        in Directory('lib').listSync(recursive: true)) {
      if (file is! File ||
          !file.path.endsWith('.dart') ||
          file.path.contains('features/health/')) {
        continue;
      }
      final String code = file
          .readAsStringSync()
          .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');
      for (final RegExpMatch it in loads.allMatches(code)) {
        final String told =
            code.substring(it.start, (it.end + 420).clamp(0, code.length));
        // The download of an order asks one function of its file for the address.
        final String asked = told.contains('url: _addressOfADownload(url)')
            ? code.substring(code.indexOf('String _addressOfADownload('))
            : told;
        expect(asked.substring(0, asked.length.clamp(0, 420)),
            contains('onlyHttps('),
            reason: '${file.path}: ${it.group(0)}');
      }
    }
  });
}
