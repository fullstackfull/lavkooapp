import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nothing a branch still ahead of `main` added has left this repository's tree.
///
/// The closed pull requests were never the whole population. Most branches of this
/// programme never had a pull request at all: a lane fed a round's integration
/// branch, and the integration branch is what was merged. So the record beside
/// this one, over closed pull requests, answers part of the owner's first standing
/// requirement -- that no work is lost -- and this one answers the rest.
///
/// Commit identity cannot answer it. A squash merge gives a lane's work a new
/// commit id, so a branch whose every change landed still reads as ahead of
/// `main`. File presence is what tells that apart from work thrown away.
///
/// `test/unmerged_branch_files.json` is collected by
/// `docs/gcc/tools/collect_unmerged_branch_files.php` in the backend repository,
/// run with `--tree` against this one. It needs every remote ref, which a CI
/// checkout does not have, so the measurement is recorded there and read here.
///
/// What is NOT claimed: that a file's CONTENT is what the branch wrote. A file can
/// be present and rewritten since, which is ordinary development.
void main() {
  const String record = 'test/unmerged_branch_files.json';

  /// Collected 2026-12-09. Floors, not equalities: branches come and go.
  const int pathsCollected = 6;
  const int branchesCollected = 7;

  const String noRecord = 'the record this guard reads is not in the tree';
  const String noFiles = 'the record holds no `files` at all';
  const String noBranches = 'the record holds no `branches` at all';
  const String workGone =
      'work a branch ahead of main added is no longer in the tree: restore it, '
      'or re-collect the record so the removal is accounted for';
  const String workEmptied =
      'files a branch ahead of main added are in the tree and empty';
  const String collectorFoundGaps =
      'the collector itself found added files missing from the tree';
  const String fewerPaths =
      'fewer paths are recorded than were collected on 2026-12-09';
  const String fewerBranches =
      'fewer branches are recorded than were collected on 2026-12-09';
  const String removedButHere =
      'a path recorded as deliberately removed is back in the tree';
  const String removedWithoutACommit =
      'a path is absent and the record names no commit that removed it';
  const String removalsAreMalformed =
      'the recorded removals are neither a set of them nor an empty one, so '
      'this guard cannot read them: re-collect the record';

  Map<String, dynamic> read() {
    final File file = File(record);

    expect(file.existsSync(), isTrue, reason: noRecord);

    final Map<String, dynamic> written =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

    expect(written['files'], isA<Map<String, dynamic>>(), reason: noFiles);
    expect(written['branches'], isA<List<dynamic>>(), reason: noBranches);

    return written;
  }

  test('every file an unmerged branch added is in the tree', () {
    final Map<String, dynamic> written = read();
    final Map<String, dynamic> files = written['files'] as Map<String, dynamic>;
    final List<String> gone = <String>[];
    final List<String> emptied = <String>[];

    files.forEach((String path, dynamic branches) {
      final File inTree = File(path);

      if (!inTree.existsSync()) {
        gone.add('$path (added on branch index $branches)');

        return;
      }

      if (inTree.lengthSync() == 0) {
        emptied.add(path);
      }
    });

    expect(gone, isEmpty, reason: workGone);
    expect(emptied, isEmpty, reason: workEmptied);
    expect(written['paths_added_and_absent_from_the_tree'], isEmpty,
        reason: collectorFoundGaps);
  });

  test('the record still holds what was collected', () {
    final Map<String, dynamic> written = read();
    final Map<String, dynamic> files = written['files'] as Map<String, dynamic>;
    final List<dynamic> branches = written['branches'] as List<dynamic>;

    files.forEach((String path, dynamic indices) {
      for (final String index in '$indices'.split(',')) {
        final int at = int.parse(index);

        expect(at, lessThan(branches.length),
            reason: '$path names branch index $index, which is not recorded');
      }
    });

    expect(files.length, greaterThanOrEqualTo(pathsCollected),
        reason: fewerPaths);
    expect(branches.length, greaterThanOrEqualTo(branchesCollected),
        reason: fewerBranches);
  });

  test('a path removed deliberately stays removed and says by what', () {
    final dynamic section = read()['removed_deliberately'];
    final bool noneWereRemoved = section is List<dynamic> && section.isEmpty;

    expect(noneWereRemoved || section is Map<String, dynamic>, isTrue,
        reason: removalsAreMalformed);

    final Map<String, dynamic> removed =
        section is Map<String, dynamic> ? section : <String, dynamic>{};

    removed.forEach((String path, dynamic removal) {
      final Map<String, dynamic> by = removal as Map<String, dynamic>;

      expect(File(path).existsSync(), isFalse,
          reason: '$removedButHere ($path)');
      expect('${by['commit']}'.length, greaterThanOrEqualTo(7),
          reason: '$removedWithoutACommit ($path)');
      expect('${by['said']}'.length, greaterThanOrEqualTo(20),
          reason: '$path names a commit whose own words are not recorded');
    });
  });
}
