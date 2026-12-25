import 'dart:async';

import 'package:flutter/widgets.dart';
// It comes with the player the app names; only a test speaks to it.
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// A phone's film player that plays nothing and writes down what it was told.
class AFilmThatPlays extends VideoPlayerPlatform {
  AFilmThatPlays._();

  static final AFilmThatPlays only = AFilmThatPlays._();
  static void install() => VideoPlayerPlatform.instance = only;

  final List<String> told = [];
  final Map<int, StreamController<VideoEvent>> _events = {};

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(DataSource dataSource) async =>
      _begin('${dataSource.uri}');

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async =>
      _begin('${options.dataSource.uri}');

  int _begin(String address) {
    told.add('open $address');
    final id = _events.length + 1;
    _events[id] = StreamController<VideoEvent>()
      ..add(VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 10),
        size: const Size(160, 90),
      ));
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async => told.add('close');

  @override
  Future<void> setLooping(int playerId, bool looping) async =>
      told.add('again $looping');

  @override
  Future<void> play(int playerId) async => told.add('play');

  @override
  Future<void> pause(int playerId) async => told.add('pause');

  @override
  Future<void> setVolume(int playerId, double volume) async =>
      told.add('loud $volume');

  @override
  Future<void> seekTo(int playerId, Duration position) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Widget buildView(int playerId) => const SizedBox.expand();

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();
}
