import 'dart:convert';
import 'dart:io';

import 'what_the_app_can_do.dart';

/// Writes what the app of another checkout can do, to hold this one against:
///
///   dart run test/feature_preservation/write_the_baseline.dart <its lib folder> test/feature_preservation/baseline.json
void main(List<String> arguments) {
  final done = WhatTheAppCanDo.of(Directory(arguments[0])).toJson();
  File(arguments[1]).writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert(done)}\n');
}
