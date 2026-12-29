import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/product_details/widgets/played_way.dart';
import 'package:syriapharmacy/features/product_details/widgets/preview_of_a_video.dart';
import 'package:video_player/video_player.dart';
// It comes with the player the app names, and only a test speaks to it.
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../theme_v2/worn.dart';

/// A phone's player with one film of [size] in it.
class _Film extends VideoPlayerPlatform {
  _Film(this.size);

  final Size size;
  final _events = StreamController<VideoEvent>.broadcast();

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async => 1;

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) async* {
    yield VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 10),
        size: size);
    yield* _events.stream;
  }

  void _plays(bool isPlaying) => _events.add(VideoEvent(
      eventType: VideoEventType.isPlayingStateUpdate, isPlaying: isPlaying));

  @override
  Future<void> play(int playerId) async => _plays(true);

  @override
  Future<void> pause(int playerId) async => _plays(false);

  @override
  Future<void> dispose(int playerId) async {}

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();
}

void main() {
  const upright = Size(390, 844);
  final List<List<Object?>> turned = [];

  setUp(() {
    turned.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        turned.add(call.arguments as List<Object?>);
      }
      return null;
    });
  });

  void hold(WidgetTester tester, Size size) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
  }

  Future<void> open(WidgetTester tester, Size film) async {
    VideoPlayerPlatform.instance = _Film(film);
    hold(tester, upright);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wearing(
        lookOf(const {}, Brightness.light),
        Scaffold(
            body: PreviewOfAVideo(
                url: 'http://127.0.0.1/look.mp4',
                name: 'A lipstick',
                onFailure: () {})),
        language: 'en'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.fullscreen_rounded));
    await tester.pumpAndSettle();
  }

  double seen(WidgetTester tester) => tester
      .widgetList<AnimatedOpacity>(find.ancestor(
          of: find.text('A lipstick'), matching: find.byType(AnimatedOpacity)))
      .fold(1, (all, one) => all * one.opacity);

  testWidgets('one wider than high turns the phone, fills it and stands it up',
      (tester) async {
    await open(tester, const Size(1600, 900));
    expect(turned, [
      ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight']
    ]);

    hold(tester, upright.flipped);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(VideoPlayer)).height, upright.width);
    expect(seen(tester), 1);

    await tester.tapAt(tester.getCenter(find.byType(VideoPlayer)));
    await tester.pumpAndSettle();
    expect(seen(tester), 0, reason: 'nothing lies over a film that plays');

    await tester.tapAt(tester.getCenter(find.byType(VideoPlayer)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.fullscreen_exit_rounded));
    hold(tester, upright);
    await tester.pumpAndSettle();
    expect(turned.last, ['DeviceOrientation.portraitUp']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one higher than wide leaves the phone as it is held',
      (tester) async {
    await open(tester, const Size(900, 1600));
    expect(find.text('A lipstick'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.fullscreen_exit_rounded));
    await tester.pumpAndSettle();
    expect(turned, isEmpty);
    expect(tester.getRect(find.byType(PlayedWay)).bottom, lessThan(844),
        reason: 'its time stays in sight under it');
  });
}
