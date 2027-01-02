import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// Where the app keeps what is nobody's business but the customer's: the answers it keeps of the shop, the pictures of its notices, and the
/// readings an earlier version wrote, which no page opens any more.
///
/// The documents of an iPhone are open in its Files, where people look for their invoices and for what they bought, so nothing else lies
/// there. What an earlier version left there is moved once. On every other phone no one but the app sees either folder, and all stays where
/// it is.
abstract final class PrivateFiles {
  static const String _name = 'private';

  static Future<Directory>? _found;

  static Future<Directory> directory() => _found ??= _find();

  static Future<Directory> _find() async {
    final Directory documents = await getApplicationDocumentsDirectory();
    if (defaultTargetPlatform != TargetPlatform.iOS) return documents;

    final Directory own;
    try {
      own = await getApplicationSupportDirectory();
    } on Exception catch (fault) {
      debugPrint('[files] there is no private folder on this start: $fault');
      return documents;
    }

    return moved(from: documents, into: own);
  }

  /// Asks for the folder again, as the next start of the app does.
  @visibleForTesting
  static void forget() => _found = null;

  static final RegExp _isPrivate = RegExp(
      r'^(.+\.(hive|hivec|lock)|(health\.db|cache_response_new_db\.sqlite)(-wal|-shm|-journal)?|largeIcon|bigPicture)$');

  /// The private folder below [into], with everything private that lay in [from]. The copies are read back, and become the folder all at
  /// once; only then the old files go. A phone that is full, or that is switched off half way, has lost nothing: [from] is used on this
  /// start, and the next one tries again.
  @visibleForTesting
  static Future<Directory> moved(
      {required Directory from, required Directory into}) async {
    final Directory own = Directory(path.join(into.path, _name));
    try {
      final List<File> old = from.existsSync()
          ? <File>[
              for (final FileSystemEntity one in from.listSync())
                if (one is File && _isPrivate.hasMatch(path.basename(one.path)))
                  one,
            ]
          : const <File>[];
      if (!own.existsSync()) {
        final Directory begun = Directory('${own.path}.begun');
        if (begun.existsSync()) await begun.delete(recursive: true);
        await begun.create(recursive: true);
        for (final File one in old) {
          await _copy(one, into: begun);
        }
        await begun.rename(own.path);
      }
      for (final File one in old) {
        await _letGoOf(one, keptIn: own);
      }

      return own;
    } on IOException catch (fault) {
      debugPrint('[files] what is private stays where it was: $fault');

      return own.existsSync() ? own : from;
    }
  }

  static Future<void> _copy(File one, {required Directory into}) async {
    final File copy =
        await one.copy(path.join(into.path, path.basename(one.path)));
    if (!listEquals(await copy.readAsBytes(), await one.readAsBytes())) {
      throw FileSystemException('A copy is not what was copied', copy.path);
    }
  }

  /// An old file that cannot be deleted is deleted by a later start; the app reads the new one already.
  static Future<void> _letGoOf(File one, {required Directory keptIn}) async {
    try {
      if (!File(path.join(keptIn.path, path.basename(one.path))).existsSync()) {
        await _copy(one, into: keptIn);
      }
      await one.delete();
    } on IOException catch (fault) {
      debugPrint('[files] an old file stays for now: $fault');
    }
  }
}
