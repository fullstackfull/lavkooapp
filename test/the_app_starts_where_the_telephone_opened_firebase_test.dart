import 'package:firebase_core/firebase_core.dart';
import 'package:syriapharmacy/helper/firebase_start.dart';
import 'package:flutter_test/flutter_test.dart';

/// Android opens Firebase from the app's own settings before the app does, and the second opening was a crash before the first page.
void main() {
  Future<void> opening(String trouble) => startFirebase(
      () async => throw FirebaseException(plugin: 'core', code: trouble));

  test('a Firebase that is open already is no reason to stop', () {
    expect(opening('duplicate-app'), completes);
  });

  test('any other trouble is told', () {
    expect(opening('not-initialized'), throwsA(isA<FirebaseException>()));
  });
}
