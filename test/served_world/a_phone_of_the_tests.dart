import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the whole app asks of a phone before it can start, answered on a computer: a folder of its own for its files, which goes with the test,
/// and nothing for the rest. A device answers these itself, so `integration_test` never comes here.
Future<Directory> beAPhone(TestWidgetsFlutterBinding binding) async {
  final Directory files = await Directory.systemTemp.createTemp('a-phone-');
  addTearDown(() => files.delete(recursive: true));
  final TestDefaultBinaryMessenger phone = binding.defaultBinaryMessenger;

  setupFirebaseCoreMocks();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  phone.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall _) async => files.path);
  phone.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (MethodCall _) async => true);
  phone.allMessagesHandler =
      (String channel, MessageHandler? handler, ByteData? message) async {
    if (handler != null) {
      return handler(message);
    }
    if (channel == 'flutter/assets') {
      return phone.delegate.send(channel, message);
    }
    final MethodCodec codec = channel.startsWith('flutter/')
        ? const JSONMethodCodec()
        : const StandardMethodCodec();

    return codec.encodeSuccessEnvelope(null);
  };

  return files;
}
