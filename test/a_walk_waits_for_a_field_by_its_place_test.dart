import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';
import 'package:provider/provider.dart';

import 'a_shop_of_fakes.dart';
import 'served_world/a_customer.dart';
import 'served_world/the_customers_walk.dart';
import 'theme_v2/worn.dart';

/// A market whose home page is one empty section, 42 high: the Emirates' in the world the walk goes through.
class _TheEmirates extends FakeThemeService {
  @override
  Future<ThemeRevision> getRevision() async => const ThemeRevision(
      revision: 7, checksum: 'c', schemaVersion: 1, engineVersion: 1);

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload(
          {String page = 'home', String? knownChecksum}) async =>
      ApiResponseModel.withSuccess(ThemePayload.fromJson({
        'page': page,
        'revision': 7,
        'checksum': page,
        'schema_version': 1,
        'engine_version': 1,
        'sections': [
          if (page == 'home')
            {
              'id': 1,
              'uuid': '1',
              'type': 'spacer',
              'settings': {'height': 42},
            },
        ],
      }));
}

/// A page whose two fields are away until [after] has gone by.
class _ASignIn extends StatelessWidget {
  const _ASignIn({required this.after});

  final Duration after;

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: Future<void>.delayed(after),
        builder: (context, waited) => Column(children: [
          const Text('the sign-in'),
          if (waited.connectionState == ConnectionState.done) ...const [
            TextField(),
            TextField(),
          ],
        ]),
      );
}

/// The walk of `served_world` runs on slow machines, where a page comes late and an old one is still there.
void main() {
  testWidgets('a field that is away for a moment is waited for',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: _ASignIn(after: Duration(seconds: 2)))));
    final fields = find.byType(TextField);
    expect(fields, findsNothing);

    await ACustomer(tester).write(fields, 'the password', at: 1);

    expect(
        tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((field) => field.controller.text),
        ['', 'the password']);
  });

  testWidgets('a field that never comes fails the walk and says what was there',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Column(children: [
      Text('the sign-in'),
      TextField(),
    ]))));

    String? said;
    try {
      await ACustomer(tester)
          .write(find.byType(TextField), 'x', at: 1, seconds: 1);
    } on TestFailure catch (failure) {
      said = failure.message;
    }

    expect(said, allOf(contains('2 wanted'), contains('the sign-in')));
  });

  testWidgets('a place to touch that is away for a moment is waited for',
      (tester) async {
    var touched = 0;
    final soon = Future<void>.delayed(const Duration(seconds: 2));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FutureBuilder<void>(
      future: soon,
      builder: (context, waited) => Column(children: [
        if (waited.connectionState == ConnectionState.done)
          for (final place in const [1, 2])
            InkWell(
                onTap: () => touched = place,
                child: const SizedBox(height: 48, width: 200)),
      ]),
    ))));

    await ACustomer(tester).tap(find.byType(InkWell), at: 0);

    expect(touched, 1);
  });

  testWidgets('a round button as high as a home page is not taken for it',
      (tester) async {
    await tester.pumpWidget(wearing(lookOf(),
        const LavkooRoundPlate(size: 42, child: Icon(Icons.arrow_back)),
        language: 'ar'));
    expect(tester.getSize(find.byType(LavkooRoundPlate)).height, 42);
    expect(homePageOf('AE'), findsNothing);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(MultiProvider(
      key: UniqueKey(),
      providers: aShopOfFakes(
          DynamicThemeController(dynamicThemeServiceInterface: _TheEmirates()),
          ThemeEngine.buildRegistry(),
          await SharedPreferences.getInstance()),
      child: wearing(
          lookOf(), const SingleChildScrollView(child: DynamicHomeSections()),
          language: 'ar'),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(homePageOf('AE'), findsOneWidget);
    expect(homePageOf('SA'), findsNothing);
  });
}
