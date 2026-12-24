import 'dart:convert';
import 'dart:io';

/// Pays as the browser inside the app does: it follows the platform to the provider, and the provider's form back. Answers where it landed.
Future<String> payOn(Uri page) async {
  final HttpClient browser = HttpClient();
  try {
    final String provider =
        await _bodyOf(await (await browser.getUrl(page)).close());
    final Uri back = Uri.parse(_attribute(provider, 'action'));
    final HttpClientRequest form = await browser.postUrl(back)
      ..followRedirects = false
      ..headers.contentType =
          ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8')
      ..write(Uri(queryParameters: <String, String>{
        for (final RegExpMatch field
            in RegExp('name="([^"]+)" value="([^"]*)"').allMatches(provider))
          field[1]!: _plain(field[2]!)
      }).query);
    final HttpClientResponse answer = await form.close();
    await answer.drain<void>();

    return answer.headers.value(HttpHeaders.locationHeader) ?? '';
  } finally {
    browser.close();
  }
}

Future<String> _bodyOf(HttpClientResponse answer) =>
    answer.transform(utf8.decoder).join();

String _attribute(String page, String name) =>
    _plain(RegExp('$name="([^"]+)"').firstMatch(page)![1]!);

String _plain(String written) =>
    written.replaceAll('&amp;', '&').replaceAll('&quot;', '"');
