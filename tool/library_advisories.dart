import 'dart:convert';
import 'dart:io';

/// Whether a package the app is built with has a known fault, or was taken back by its publisher.
///
///   flutter pub outdated --json --show-all | dart run tool/library_advisories.dart
///
/// The advisories are the ones pub.dev itself names. It answers 1 when a package has one and is on no exception, 0 when none has, and 2 when the
/// report cannot be read: a check that could not ask is not a check that passed. A package its author gave up is told and stops nothing.
///
/// Exceptions: tool/library_advisories_exceptions.json, a list of {"package": "…", "version": "…", "reason": "…", "until": "YYYY-MM-DD"}. An exception is of
/// one version and ends on its day.
({int code, List<String> lines}) judge(String report, String exceptions,
    {required String today}) {
  final List<Map<String, dynamic>> packages;
  final Set<String> allowed = <String>{};
  try {
    packages = ((jsonDecode(report) as Map<String, dynamic>)['packages']
            as List<dynamic>)
        .cast<Map<String, dynamic>>();
    if (packages.isEmpty ||
        packages.any((Map<String, dynamic> package) =>
            package['isCurrentAffectedByAdvisory'] is! bool)) {
      throw const FormatException('no word of advisories');
    }
    for (final dynamic one in jsonDecode(exceptions) as List<dynamic>) {
      final Map<String, dynamic> exception = one as Map<String, dynamic>;
      if ('${exception['reason'] ?? ''}'.trim().isEmpty ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch('${exception['until']}')) {
        throw const FormatException('an exception needs a reason and a day');
      }
      if ('${exception['until']}'.compareTo(today) >= 0) {
        allowed.add('${exception['package']} ${exception['version']}');
      }
    }
  } on Object catch (error) {
    return (code: 2, lines: <String>['Nothing was checked: $error']);
  }

  final List<String> lines = <String>[];
  int code = 0;
  for (final Map<String, dynamic> package in packages) {
    final String name =
        '${package['package']} ${(package['current'] as Map<String, dynamic>?)?['version']}';
    final bool isAllowed = allowed.contains(name);
    for (final (String key, String said) in <(String, String)>[
      ('isCurrentAffectedByAdvisory', 'has a known fault'),
      ('isCurrentRetracted', 'was taken back by its publisher'),
    ]) {
      if (package[key] != true) continue;
      lines.add(
          '${isAllowed ? 'allowed' : 'STOPS'}  $name $said: https://pub.dev/packages/${package['package']}');
      if (!isAllowed) code = 1;
    }
    if (package['isDiscontinued'] == true) {
      lines.add('told   $name is not looked after any more');
    }
  }

  return (
    code: code,
    lines: lines..add('${packages.length} packages were asked about.')
  );
}

Future<void> main() async {
  final ({int code, List<String> lines}) answer = judge(
      await utf8.decodeStream(stdin),
      File('tool/library_advisories_exceptions.json').readAsStringSync(),
      today: DateTime.now().toUtc().toIso8601String().substring(0, 10));
  answer.lines.forEach(stdout.writeln);
  exitCode = answer.code;
}
