import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';

/// The app told the shop "sy" for a customer who reads Arabic, which is none of the shop's languages: its messages to them had no words.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Arabic and English are named by the codes the shop has', () {
    expect(LocalizationController.shopsCodeOf('ar'), 'sa');
    expect(LocalizationController.shopsCodeOf('en'), 'en');
  });

  test('a moment named in UTC is read by the clock of the reader', () {
    final local = DateTime.utc(2027, 1, 5, 10).toLocal();
    expect(DateConverter.ofUtc('2027-01-05 10:00'),
        '${DateConverter.dayOf(local)} ${DateConverter.timeOf(local)}');
    expect(DateConverter.ofUtc('soon'), 'soon');
  });
}
