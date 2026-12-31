import 'dart:convert';
import 'dart:io';

/// What a phone has to carry and to wait for before the app shows its first page, against what it may be.
///
///   dart run tool/start_weight.dart            prints the figures and answers 1 when one is over its limit
///   dart run tool/start_weight.dart --write    sets the limits anew at what stands now with a little room; the difference is what a reviewer sees
///
/// Read from the files alone, so it costs a build nothing and never swings with the machine. It is no clock: how long a start takes on a weak
/// phone is measured with `flutter run --profile --trace-startup`.
const String limitsFile = 'tool/start_limits.json';

/// How much a figure may grow before somebody has to say yes.
const Map<String, int> room = <String, int>{
  'assets_kb': 512,
  'waits_before_the_first_page': 0,
  'packages': 2,
};

Map<String, int> startWeight({String root = '.'}) {
  final String pubspec = File('$root/pubspec.yaml').readAsStringSync();
  final Set<String> files = <String>{};
  for (final RegExpMatch named
      in RegExp(r'^\s*- (?:asset: )?(assets/[^\s#]+)\s*$', multiLine: true)
          .allMatches(pubspec)) {
    final String path = '$root/${named.group(1)}';
    path.endsWith('/')
        ? files.addAll(
            Directory(path).listSync().whereType<File>().map((f) => f.path))
        : files.add(path);
  }
  final String dependencies =
      RegExp(r'^dependencies:\n((?:[ #].*\n|\n)*)', multiLine: true)
          .firstMatch(pubspec)!
          .group(1)!;

  return <String, int>{
    'assets_kb':
        files.fold<int>(0, (int sum, String f) => sum + File(f).lengthSync()) ~/
            1024,
    'waits_before_the_first_page': _waits(
            _bodyOf('$root/lib/main.dart', from: ' main()', to: 'runApp(')) +
        _waits(
            _bodyOf('$root/lib/di_container.dart', from: ' init()', to: '\n}')),
    'packages': RegExp(r'^  [a-z]\w*:', multiLine: true)
        .allMatches(dependencies)
        .length,
  };
}

/// Every figure over its limit, in words. A figure without a limit is one too.
List<String> overTheLimit(Map<String, int> figures, Map<String, int> limits) =>
    <String>[
      for (final MapEntry<String, int> figure in figures.entries)
        if (figure.value > (limits[figure.key] ?? -1))
          '${figure.key} is ${figure.value} and may be ${limits[figure.key]}',
    ];

Map<String, int> readLimits({String root = '.'}) =>
    (jsonDecode(File('$root/$limitsFile').readAsStringSync())
            as Map<String, dynamic>)
        .cast<String, int>();

String _bodyOf(String file, {required String from, required String to}) {
  final String source = File(file)
      .readAsStringSync()
      .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');
  final int start = source.indexOf(from);
  final int end = source.indexOf(to, start < 0 ? 0 : start);
  if (start < 0 || end < 0) {
    throw FormatException('$file does not say where the start begins and ends');
  }

  return source.substring(start, end);
}

int _waits(String source) => RegExp(r'\bawait\b').allMatches(source).length;

void main(List<String> arguments) {
  final Map<String, int> figures = startWeight();
  if (arguments.contains('--write')) {
    File(limitsFile).writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(figures.map((String name, int now) => MapEntry<String, int>(name, now + room[name]!)))}\n');
  }
  final Map<String, int> limits = readLimits();
  figures.forEach((String name, int now) =>
      stdout.writeln('${name.padRight(30)} $now of ${limits[name]}'));
  final List<String> over = overTheLimit(figures, limits);
  if (over.isNotEmpty) {
    stdout.writeln(
        '\nMake the start lighter, or, where the weight is worth it, say why and set the limits anew: dart run tool/start_weight.dart --write');
    exitCode = 1;
  }
}
