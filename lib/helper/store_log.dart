import 'package:flutter/foundation.dart';

/// The log of a phone can be read over a cable and goes out with a bug report, and `debugPrint` writes into it in every build. From this
/// call on it writes nothing in the build of the store. `print` cannot be silenced here: it stands behind `kDebugMode`
/// (`test/a_store_build_writes_nothing_about_a_person_test.dart`).
void writeNothingInAStoreBuild({bool isStore = kReleaseMode}) {
  if (isStore) debugPrint = (String? message, {int? wrapWidth}) {};
}
