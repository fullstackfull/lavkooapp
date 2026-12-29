// The register of everything a person sees in the app as one whole, and how far the new design of each is. The rows lie in
// docs/design-register, one file for each folder of lib/features; docs/design-register/README.md says how to use them.
//
//   dart run tool/design_register.dart build                                     reads the app and writes the rows anew
//   dart run tool/design_register.dart composed "<key>" "<what>" [--keeps="…"]   says that a screen was composed anew
//   dart run tool/design_register.dart apart "<key>" "<why>"                     says that there is nothing to compose
//   dart run tool/design_register.dart waits "<key>"                             takes either back
//   dart run tool/design_register.dart list [family]                             the rows, with the old marks they wear
//   dart run tool/design_register.dart shared                                    the shared parts that wear the old look
//   dart run tool/design_register.dart count                                     the figures
import 'dart:io';

import '../test/support/design_register.dart';
import '../test/support/this_app.dart';

void main(List<String> given) {
  final register = DesignRegister.of(Directory.current);
  final rows = register.rows();
  final said = [
    for (final word in given)
      if (!word.startsWith('--')) word
  ];
  final keeps = given
      .where((word) => word.startsWith('--keeps='))
      .map((word) => word.substring('--keeps='.length))
      .firstOrNull;

  switch (said) {
    case ['build']:
      final now = {
        for (final MapEntry(:key, value: screen) in register.screens.entries)
          key: register.rowOf(screen, rows[key]),
      };
      _write(register, now);
      _tell('New', now.keys.where((key) => !rows.containsKey(key)));
      _tell('Gone', rows.keys.where((key) => !now.containsKey(key)));
      stdout.writeln(_figures(now));
    case ['composed', final key, final what]:
      _say(register, rows, key, {
        'state': DesignRegister.composed,
        DesignRegister.composed: what,
        if (keeps != null) 'keeps': keeps,
      });
    case ['apart', final key, final why]:
      _say(register, rows, key, {'state': DesignRegister.apart, 'why': why});
    case ['waits', final key]:
      _say(register, rows, key, {'state': DesignRegister.waits});
    case ['list'] || ['list', _]:
      for (final MapEntry(:key, value: row) in rows.entries) {
        if (said.length == 2 && row['family'] != said[1]) continue;
        final marks = register.screens[key]?.marks ?? const {};
        stdout.writeln([
          (row['state'] as String).padRight(8),
          (row['kind'] as String).padRight(7),
          key,
          if (row['opened'] == false) '(nothing opens it)',
          if (marks.isNotEmpty) marks,
        ].join(' '));
      }
    case ['shared']:
      for (final MapEntry(:key, value: part) in register.shared.entries) {
        stdout.writeln('$key ${part.marks} on ${part.screens} screens');
      }
    case ['count']:
      stdout.writeln(_figures(rows));
    default:
      stderr.writeln(
          'Say build, composed, apart, waits, list, shared or count. The head of this file shows how.');
      exitCode = 64;
  }
}

void _say(DesignRegister register, Map<String, Map<String, dynamic>> rows,
    String key, Map<String, dynamic> words) {
  final screen = register.screens[key];
  if (screen == null) {
    final near = [
      for (final other in register.screens.keys)
        if (other.endsWith('#${key.split('#').last}')) other
    ];
    stderr.writeln('No screen has the key $key.'
        '${near.isEmpty ? '' : ' Is it one of these?\n${near.join('\n')}'}');
    exitCode = 1;
    return;
  }
  final row = register.rowOf(screen, words);
  if (register.wrongWith(key, row) case final wrong?) {
    stderr.writeln('$key was not written down: $wrong.');
    for (final MapEntry(key: mark, value: places) in screen.places.entries) {
      stderr.writeln('  $mark\n    ${places.join('\n    ')}');
    }
    if (row['state'] == DesignRegister.composed) {
      stderr.writeln(
          'What is right to stay is said with --keeps="…", in a sentence.');
    }
    exitCode = 1;
    return;
  }
  // The other rows are read anew with it: they may show a part that was changed for this one.
  _write(register, {
    for (final MapEntry(key: other, value: words) in rows.entries)
      other: switch (register.screens[other]) {
        final screen? => register.rowOf(screen, words),
        null => words,
      },
    key: row,
  });
  stdout.writeln('$key: ${row['state']}');
}

void _tell(String what, Iterable<String> keys) {
  if (keys.isNotEmpty) stdout.writeln('$what:\n  ${keys.join('\n  ')}');
}

const List<String> _states = [
  DesignRegister.waits,
  DesignRegister.composed,
  DesignRegister.apart,
];

int _count(Iterable<Map<String, dynamic>> rows, String word, Object? value) =>
    rows.where((row) => row[word] == value).length;

String _figures(Map<String, Map<String, dynamic>> rows) => [
      for (final state in _states)
        '${_count(rows.values, 'state', state)} $state',
      '${rows.length} in all',
    ].join(', ');

void _write(DesignRegister register, Map<String, Map<String, dynamic>> rows) {
  register.write(rows);
  File('${register.root.path}/${DesignRegister.folder}/README.md')
      .writeAsStringSync(readmeOf(register, rows));
}

/// The page beside the rows. The test holds it against what the rows say now.
String readmeOf(
    DesignRegister register, Map<String, Map<String, dynamic>> rows) {
  String line(String name, Iterable<Map<String, dynamic>> of) => '| $name | '
      '${_states.map((state) => _count(of, 'state', state)).join(' | ')} | ${of.length} |';
  final families =
      {for (final row in rows.values) row['family'] as String}.toList()..sort();
  final kinds = {for (final row in rows.values) row['kind'] as String}.toList()
    ..sort();

  return '''
# The register of every screen of ${ThisApp.name}

One row for everything a person sees as one whole, and how far its new design is. `tool/design_register.dart` reads the
rows from the source of the app and writes this page and the files beside it. Do not write in them by hand.

* `page`: a class whose name ends in Screen or Page, or that a route or a push opens, wherever it lies, and a page that
  takes the place of the one before it without a route.
* `sheet` and `dialog`: what a call opens over a page. Where the call builds a tree without a class of its own, the row has
  the name of the method around the call.
* `frame`: what stands around or before the pages, such as the opening screen, the bar, the maintenance and the update page.
* `section`: a kind of section a merchant can place on a page of the theme.

The key of a row is the file and the class: `lib/…/file.dart#ClassName`. A row says what the screen holds, which old marks it
wears (`old look`), where its code goes one way on an iPhone and another on Android (`ios`), and `"opened": false` if nothing
in the app opens it. Three states are possible:

* `waits`: it is still composed as it was.
* `composed`: it was composed anew by docs/design-system.md; the row says in a sentence what was done. It wears none of the
  old marks, or says in `keeps` why one of them is right.
* `apart`: there is nothing to compose; the row says why.

## How to use it

```
dart run tool/design_register.dart build
dart run tool/design_register.dart list [family]
dart run tool/design_register.dart composed "<key>" "<what was composed>" [--keeps="<why an old mark is right>"]
dart run tool/design_register.dart apart "<key>" "<why there is nothing to compose>"
dart run tool/design_register.dart waits "<key>"
dart run tool/design_register.dart shared
dart run tool/design_register.dart count
```

`build` keeps what people wrote, but a screen with another name or in another file begins again at `waits`. Run it after a
screen was added, renamed, changed or taken away, and after two branches were brought together.
`test/every_screen_is_in_the_design_register_test.dart` fails when a screen has no row, when a row or this page says what is
no longer so, when something is opened that cannot be named, and when more screens wait than before. Its number
`waitingAtMost` is taken down with every screen that was composed.

## What it does not see

The register reads names in the source. It has no row for what the phone or another company draws: the launch picture of the
system, the questions of the system for a permission, the pages of a bank or of a sign-in service. A menu, a list that folds
out of a field, a tab whose class is not named a page and a short message at the edge of the screen belong to the page they
stand on. What a screen leaves to a controller, such as where a file is stored on an iPhone, is not in its row.

These places open something out of a variable or lay something over the page. `ThisApp.unnamed` says what it is, and the test
asks for a word on every new one:

${ThisApp.unnamed.entries.map((one) => '* `${one.key}`: ${one.value}.').join('\n')}

## The shared parts

A part that many screens share belongs to none of them and has no row. The register finds old marks in these, so a screen
that shows one may look old although its own row is clean. Whether a mark is right there, such as a button that can hold a
picture, has to be looked at. `shared` tells how often each mark stands there and how many screens show the part.

| Part | Old look |
|---|---|
${register.shared.entries.map((one) => '| `${one.key}` | ${one.value.marks.keys.join(', ')} |').join('\n')}

## What nothing shows any more

Neither the app nor a screen of the register uses these widgets. They have no row, for there is nobody who could see them.

${register.leftOver.map((one) => '* `$one`').join('\n')}

## The figures

| Kind | Waits | Composed | Apart | All |
|---|---|---|---|---|
${kinds.map((kind) => line(kind, rows.values.where((row) => row['kind'] == kind))).join('\n')}
${line('**all**', rows.values)}

${_count(rows.values, 'opened', false)} of them are opened by nothing in the app.

| Family | Waits | Composed | Apart | All |
|---|---|---|---|---|
${families.map((family) => line('[$family]($family.json)', rows.values.where((row) => row['family'] == family))).join('\n')}
''';
}
