import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart' as app;

/// Somebody holding the app: they read what it says, in its own language, and touch it. Time is real, so everything is waited for.
class ACustomer {
  ACustomer(this.tester);

  final WidgetTester tester;

  /// The app's own words for [key], in the language it is in.
  String words(String key) =>
      getTranslated(key, app.navigatorKey.currentContext!)!;

  Future<void> wait([int milliseconds = 300]) async {
    for (int past = 0; past < milliseconds; past += 100) {
      await tester.pump(const Duration(milliseconds: 100));
      _letAMessageOverAnOpeningPagePass();
    }
  }

  /// The app says that a sign-in succeeded and opens the home page in the same moment. Two nested pages then carry one message for an instant,
  /// which a debug build reports and a released one does not look at. Everything else that is thrown fails the walk.
  void _letAMessageOverAnOpeningPagePass() {
    final Object? thrown = tester.takeException();
    if (thrown != null && !'$thrown'.contains('<SnackBar Hero tag')) {
      throw thrown;
    }
  }

  /// Waits until [wanted] is on screen, and [atLeast] so many of it. Says what was there instead when it never comes.
  Future<Finder> see(Finder wanted, {int atLeast = 1, int seconds = 40}) async {
    final Stopwatch watch = Stopwatch()..start();
    while (wanted.evaluate().length < atLeast) {
      if (watch.elapsed.inSeconds >= seconds) {
        fail(
            'Not on screen after $seconds seconds, $atLeast wanted: $wanted\nWhat is: ${whatIsWritten.join(' | ')}');
      }
      await wait(100);
    }
    return wanted;
  }

  /// Waits until [unwanted] is gone from the screen.
  Future<void> seeTheEndOf(Finder unwanted, {int seconds = 40}) async {
    final Stopwatch watch = Stopwatch()..start();
    while (unwanted.evaluate().isNotEmpty) {
      if (watch.elapsed.inSeconds >= seconds) {
        fail(
            'Still on screen after $seconds seconds: $unwanted\nWhat is: ${whatIsWritten.join(' | ')}');
      }
      await wait(100);
    }
  }

  /// Waits until the app has nothing more to say at the foot of the screen. A page opened over such a message is refused by a debug build.
  Future<void> hearItOut() => seeTheEndOf(find.byType(SnackBar));

  /// Touches the one that stands [at] this place among [wanted], or the last of them, which lies on top.
  Future<void> tap(Finder wanted, {int? at}) async {
    final int atLeast = (at ?? 0) + 1;
    await see(wanted, atLeast: atLeast);
    await hearItOut();
    await wait();
    await see(wanted, atLeast: atLeast);
    final Finder one = at == null ? wanted.last : wanted.at(at);
    await tester.ensureVisible(one);
    await wait();
    await _seeItInReach(one);
    await tester.tap(one, warnIfMissed: false);
    await wait();
  }

  /// The keyboard of a slow phone moves the page for longer than a fixed wait, and a finger then lands where the button stood before. One that
  /// comes late leaves the button under itself: the page is moved once more, the way somebody holding the phone does it.
  Future<void> _seeItInReach(Finder wanted) async {
    Offset before = tester.getCenter(wanted);
    int still = 0;
    for (int looks = 0; looks < 100; looks++) {
      await wait(100);
      final Offset now = tester.getCenter(wanted);
      still = now == before ? still + 1 : 0;
      before = now;
      if (still < 5) continue;
      if (wanted.hitTestable().evaluate().isNotEmpty) return;
      await tester.ensureVisible(wanted);
      still = 0;
    }
    fail(
        'On screen and out of reach of a finger: $wanted\nWhat is: ${whatIsWritten.join(' | ')}');
  }

  /// The phone's own way back.
  Future<void> goBack() async {
    await hearItOut();
    await tester.binding.handlePopRoute();
    await wait(1000);
  }

  /// Writes [text] into the field that stands [at] this place among [fields]. A page that is drawn anew has no field for a moment, so the
  /// place itself is waited for.
  Future<void> write(Finder fields, String text,
      {int at = 0, int seconds = 40}) async {
    await see(fields, atLeast: at + 1, seconds: seconds);
    final Finder field = fields.at(at);
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await wait();
  }

  int _asked = 0;

  /// Counts what the app asks its server, from the moment it was opened. To be called right after `main()`: each opening builds its own client.
  /// It stands before the app's own: a question turned away at the door is asked again there, and nobody after hears how the first one ended.
  void listenToTheApp() {
    _asked = 0;
    void answered() => _asked--;
    di.sl<Dio>().interceptors.insert(
        0,
        InterceptorsWrapper(
          onRequest: (request, handler) {
            _asked++;
            handler.next(request);
          },
          onResponse: (response, handler) {
            answered();
            handler.next(response);
          },
          onError: (error, handler) {
            answered();
            handler.next(error);
          },
        ));
  }

  /// Waits until every question of the app has its answer and no answer has led to another question for a while. An app that is taken down
  /// before that tells its answers to what is no longer there, on a slow phone more than on a quick computer.
  Future<void> hearTheServerOut({int seconds = 90}) async {
    final Stopwatch watch = Stopwatch()..start();
    int quiet = 0;
    while (quiet < 3000) {
      if (watch.elapsed.inSeconds >= seconds) {
        fail('$_asked questions had no answer after $seconds seconds');
      }
      await wait(100);
      quiet = _asked == 0 ? quiet + 100 : 0;
    }
  }

  Iterable<String> get whatIsWritten => find
      .byType(Text)
      .evaluate()
      .map((Element text) => (text.widget as Text).data)
      .whereType<String>();
}
