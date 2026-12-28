import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/design_register.dart';

/// No screen is forgotten: every page, sheet and dialog a person can see has its row in docs/design-register, a row that says
/// it was composed anew wears nothing of the old look, and the screens that still wait only become fewer.
void main() {
  /// How many screens still wait. Take it down when some were composed; it never goes up.
  const int waitingAtMost = 178;

  const String how =
      'Run `dart run tool/design_register.dart build` and commit docs/design-register.';

  final register = DesignRegister.of(Directory.current);
  final rows = register.rows();

  test('every screen has a row, and every row a screen', () {
    expect(register.screens.length, greaterThan(150),
        reason: 'the source of the app was not read');
    expect(register.screens.keys.toSet().difference(rows.keys.toSet()), isEmpty,
        reason: 'These screens have no row. $how');
    expect(rows.keys.toSet().difference(register.screens.keys.toSet()), isEmpty,
        reason: 'These rows have no screen any more. $how');
  });

  test('what a row says of its screen is true', () {
    expect({
      for (final MapEntry(:key, value: row) in rows.entries)
        if (register.wrongWith(key, row) case final wrong?) key: wrong,
    }, isEmpty,
        reason:
            'Finish the screen, or say so with `dart run tool/design_register.dart waits "<key>"`.');
  });

  test('the screens that wait only become fewer', () {
    final waiting =
        rows.values.where((row) => row['state'] == DesignRegister.waits).length;

    expect(waiting, lessThanOrEqualTo(waitingAtMost),
        reason:
            'More screens wait to be composed than before. A new screen is composed by docs/design-system.md from the '
            'start and written down with `dart run tool/design_register.dart composed "<key>" "<what>"`.');
  });

  test('a screen that is added is found, whatever way it is opened', () {
    final app = Directory.systemTemp.createTempSync('an_app');
    addTearDown(() => app.deleteSync(recursive: true));
    void file(String path, String source) => File('${app.path}/lib/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(source);

    file('main.dart', 'void main() => runApp(const GiftScreen());');
    file('features/gift/screens/gift_screen.dart', '''
class GiftScreen extends StatelessWidget {
  Widget build(BuildContext context) => Platform.isIOS ? CupertinoButton() : _Wrap(onTap: () => _ask(context), onLongTap: () {
    _open(context, const Ribbon());
    Navigator.push(context, MaterialPageRoute(builder: (_) => Thanks()));
  });
  void _open(BuildContext context, Widget sheet) => showModalBottomSheet(context: context, builder: (_) => sheet);
  void _ask(BuildContext context) => showDialog(context: context, builder: (_) => AlertDialog(content: Text('?')));
}
class ForgottenScreen extends StatelessWidget {}
''');
    file('features/gift/widgets/ribbon.dart',
        'class Ribbon extends StatelessWidget {}');
    file('features/gift/widgets/thanks.dart',
        'class Thanks extends StatelessWidget {}');

    final found = DesignRegister.of(app).screens;
    const page = 'lib/features/gift/screens/gift_screen.dart';

    expect({
      for (final screen in found.values)
        screen.key: '${screen.kind}${screen.isOpened ? '' : ', forgotten'}'
    }, {
      '$page#ForgottenScreen': 'page, forgotten',
      '$page#GiftScreen': 'page',
      '$page#GiftScreen._ask': 'dialog',
      'lib/features/gift/widgets/ribbon.dart#Ribbon': 'sheet',
      'lib/features/gift/widgets/thanks.dart#Thanks': 'page',
    });
    expect(
        found['$page#GiftScreen']!.ios, ['CupertinoButton', 'Platform.isIOS']);
    expect(found['$page#GiftScreen']!.holds['opens'],
        ['GiftScreen._ask', 'Ribbon']);
    expect(found['$page#GiftScreen._ask']!.marks, contains('plain dialogs'));
  });
}
