import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nothing a closed, unmerged pull request added has left this repository's tree.
///
/// The owner's first standing requirement is that no work is lost. Pull requests of this repository
/// were closed without being merged -- their work carried into a later branch instead -- and the
/// backend's audit of 2026-12-04 measured the added files as present and recorded the FIGURE. It did
/// not record the list, so nobody could repeat the measurement and nothing could notice a recovered
/// file leaving the tree afterwards.
///
/// `test/closed_pull_request_files.json` is that list, collected from GitHub by
/// `docs/gcc/tools/collect_closed_pull_request_files.php` in the backend repository (it needs the
/// `gh` CLI and network, so it runs by hand and never in CI). Only this suite can read this tree, so
/// the guard over it lives here, as the backend's
/// `tests/Unit/Ci/NoWorkOfAClosedPullRequestHasLeftTheTreeTest` does over its own.
///
/// A path deliberately removed since is not a failure to work around: it is moved to `absent` with
/// the reason, where these cases require it to STAY absent, so a file that comes back is noticed too.
///
/// What is NOT claimed: that a file's CONTENT is what the closed pull request wrote. A file can be
/// present and rewritten since, which is ordinary development.
void main() {
  const String record = 'test/closed_pull_request_files.json';

  /// Collected 2026-12-08. Floors, not equalities: the list grows as branches are closed.
  const int pathsCollected = 78;
  const int pullRequestsCollected = 20;

  const String noRecord = 'the list this guard reads is not in the tree';
  const String noFiles = 'the list holds no `files` at all';
  const String workGone =
      'work a closed pull request added is no longer in the tree: restore it, or record it under `absent` with the reason';
  const String workEmptied =
      'files a closed pull request added are in the tree and empty';
  const String fewerPaths =
      'fewer paths are recorded than were collected on 2026-12-08: a shorter list checks less';
  const String fewerPulls =
      'the recorded paths name fewer pull requests than were collected on 2026-12-08';
  const String excusedButHere =
      'a path recorded as deliberately removed is in the tree: move it back to `files`';
  const String excusedWithoutReason =
      'a path is excused as deliberately removed without a reason long enough to be one';

  Map<String, dynamic> read() {
    final File file = File(record);

    expect(file.existsSync(), isTrue, reason: noRecord);

    final Map<String, dynamic> written =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

    expect(written['files'], isA<Map<String, dynamic>>(), reason: noFiles);

    return written;
  }

  test('every file a closed pull request added is in the tree', () {
    final Map<String, dynamic> files = read()['files'] as Map<String, dynamic>;
    final List<String> gone = <String>[];
    final List<String> emptied = <String>[];

    files.forEach((String path, dynamic pulls) {
      final File inTree = File(path);

      if (!inTree.existsSync()) {
        final String by = (pulls as List<dynamic>).join(', ');

        gone.add('$path (added by $by)');

        return;
      }

      if (inTree.lengthSync() == 0) {
        emptied.add(path);
      }
    });

    expect(gone, isEmpty, reason: workGone);
    expect(emptied, isEmpty, reason: workEmptied);
  });

  test('the record still holds what was collected', () {
    final Map<String, dynamic> files = read()['files'] as Map<String, dynamic>;
    final Set<int> pulls = <int>{};

    files.forEach((String path, dynamic numbers) {
      final List<dynamic> added = numbers as List<dynamic>;

      expect(added, isNotEmpty,
          reason: '$path is recorded without the pull request that added it');

      for (final dynamic number in added) {
        final int pull = number as int;

        expect(pull, greaterThan(0),
            reason: '$path names $number as a pull request');
        pulls.add(pull);
      }
    });

    expect(files.length, greaterThanOrEqualTo(pathsCollected),
        reason: fewerPaths);
    expect(pulls.length, greaterThanOrEqualTo(pullRequestsCollected),
        reason: fewerPulls);
  });

  test('an excused path stays removed and says why', () {
    final Map<String, dynamic> absent =
        (read()['absent'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    absent.forEach((String path, dynamic why) {
      expect(File(path).existsSync(), isFalse, reason: excusedButHere);
      expect('$why'.length, greaterThanOrEqualTo(80),
          reason: '$excusedWithoutReason ($path)');
    });
  });
}
