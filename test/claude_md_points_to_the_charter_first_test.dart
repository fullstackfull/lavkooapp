import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `m:1383`: this repository's `CLAUDE.md` points to the charter FIRST.
///
/// The criterion is that all three LAVKOO repositories' `CLAUDE.md` name the autonomous-development
/// charter before anything else, and it was checked by nothing in any of the three. The ORDER is the
/// whole of it: the same file still carries the superseded "GCC phase is DISCOVERY / static audit
/// only" paragraph further down, as preserved history, and a session that read that paragraph first
/// would make no change at all. That is the failure these cases guard, not a missing link.
///
/// Read off the file, because that is where a session reads it. Neither suite can read the other
/// repositories, so each of the three holds its own case: the backend's is
/// `tests/Unit/Ci/TheCharterStillSaysWhatItGrantsAndWhatItKeepsTest`.
void main() {
  const String charter = 'docs/gcc/AUTONOMOUS_DEVELOPMENT_CHARTER.md';

  /// The superseded INSTRUCTION, not the phrase: the delegation's own pointer says "before the older
  /// DISCOVERY ONLY text below", so the first "DISCOVERY ONLY" in the file belongs to the sentence
  /// that supersedes it and sits ahead of the link.
  const String superseded = 'GCC phase is **DISCOVERY / static audit only**';

  String rules() => File('CLAUDE.md').readAsStringSync();

  test('the standing delegation and the charter open CLAUDE.md', () {
    final String opening = rules().split('\n').take(5).join('\n');

    expect(opening, contains('STANDING DEVELOPMENT DELEGATION'),
        reason:
            'the standing delegation is no longer the first thing CLAUDE.md says, so a session reads an older instruction first');
    expect(opening, contains(charter),
        reason:
            'the opening of CLAUDE.md no longer names the charter the delegation rests on');
  });

  test('the charter comes before the instruction it supersedes', () {
    final String text = rules();
    final int charterAt = text.indexOf(charter);
    final int supersededAt = text.indexOf(superseded);

    expect(charterAt, isNot(-1),
        reason: 'CLAUDE.md names the charter nowhere at all');

    if (supersededAt == -1) {
      return;
    }

    expect(charterAt, lessThan(supersededAt),
        reason:
            'CLAUDE.md puts the superseded discovery-only instruction before the charter that supersedes it, and a session reads in order');
  });
}
