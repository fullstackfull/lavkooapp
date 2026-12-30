import 'package:firebase_core/firebase_core.dart';

/// Opens Firebase as the app starts. The telephone may have opened it already from its own settings, which is as good as opening it here;
/// only another trouble stops the app.
Future<void> startFirebase(Future<void> Function() open) async {
  try {
    await open();
  } on FirebaseException catch (trouble) {
    if (trouble.code != 'duplicate-app') rethrow;
  }
}
