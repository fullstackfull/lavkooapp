import 'package:syriapharmacy/features/refund/domain/models/return_form.dart';
import 'package:syriapharmacy/features/refund/domain/models/return_told.dart';

/// What a guest may do with their order after the code that went to its telephone and e-mail.
class GuestOrder {
  const GuestOrder({this.mayBeCalledOff = false, this.lines = const {}});

  final bool mayBeCalledOff;
  final Map<int, GuestLine> lines;

  factory GuestOrder.fromJson(Map<String, dynamic> json) => GuestOrder(
        mayBeCalledOff: json['may_be_called_off'] == true,
        lines: {
          for (final line in json['lines'] as List<dynamic>? ?? const [])
            line['id'] as int: GuestLine(
              mayGoBack: line['may_go_back'] == true,
              form: ReturnForm.fromJson(line),
              requests: [
                for (final request
                    in line['requests'] as List<dynamic>? ?? const [])
                  (
                    status: '${request['status']}',
                    told: ReturnTold.fromJson(request)
                  )
              ],
            )
        },
      );
}

class GuestLine {
  const GuestLine(
      {required this.mayGoBack, required this.form, required this.requests});

  final bool mayGoBack;
  final ReturnForm form;
  final List<({String status, ReturnTold told})> requests;
}
