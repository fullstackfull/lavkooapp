import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/auth/widgets/code_niches.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/refund/controllers/refund_controller.dart';
import 'package:syriapharmacy/features/refund/domain/models/guest_order.dart';
import 'package:syriapharmacy/features/refund/widgets/refund_request_widget.dart';
import 'package:syriapharmacy/features/refund/widgets/refunded_thing.dart';
import 'package:syriapharmacy/features/refund/widgets/return_told_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// An order placed without an account: opened with a code that went to its telephone and e-mail, and then called off or sent back from here.
class GuestOrderScreen extends StatefulWidget {
  const GuestOrderScreen(
      {super.key,
      required this.orderId,
      required this.phone,
      required this.lines});

  final String orderId;
  final String phone;
  final List<OrderDetailsModel> lines;

  @override
  State<GuestOrderScreen> createState() => _GuestOrderScreenState();
}

class _GuestOrderScreenState extends State<GuestOrderScreen> {
  static const int _figures = 6;

  List<String>? _sentTo;
  String _code = '';

  RefundController get _refunds => context.read<RefundController>();

  Future<void> _sendCode() async {
    final sentTo = await _refunds.sendGuestCode(widget.orderId, widget.phone);
    if (mounted && sentTo != null) setState(() => _sentTo = sentTo);
  }

  void _write(String code) {
    _code = code;
    if (code.length == _figures) _open();
  }

  Future<void> _open() async {
    if (_code.length != _figures || _refunds.isLoading) return;
    await _refunds.openGuestOrder(widget.orderId, _code);
  }

  Future<void> _callOff() async {
    final isSure = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) => LavkooConfirm(
        scene: LavkooScene.ringsApart,
        title: getTranslated(
            'are_you_sure_you_want_to_cancel_your_order', context)!,
        cancel: getTranslated('keep_the_order', context),
        confirm: getTranslated('cancel_order', context)!,
        isDanger: true,
        onConfirm: () => Navigator.pop(sheet, true),
      ),
    );
    if (!(isSure ?? false) || !mounted) return;
    final isDone = await _refunds.callOffGuestOrder(widget.orderId);
    if (!isDone || !mounted) return;
    final tracking = context.read<OrderDetailsController>();
    await tracking.trackOrder(
        orderId: widget.orderId, phoneNumber: widget.phone);
    await tracking.getTrackOrderDetailsId(orderId: widget.orderId);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _giveBack(OrderDetailsModel line) async {
    _refunds
      ..removeRefundDetails()
      ..takeFormOf(line.id!);
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => RefundRequestWidget(line: line)));
  }

  @override
  Widget build(BuildContext context) {
    final refunds = context.watch<RefundController>();
    final order =
        refunds.isOpenForAGuest(widget.orderId) ? refunds.guestOrder : null;

    return LavkooPage(
      title: getTranslated('cancel_or_give_something_back', context)!,
      subtitle:
          '${getTranslated('your_order', context)} ${numbered(context, widget.orderId)}',
      keepsKeyboardOver: true,
      bottom: order == null ? _codeBar(refunds) : _callOffBar(refunds, order),
      slivers: [
        SliverList.list(children: [
          if (order == null)
            ..._askForTheCode()
          else
            for (final line in widget.lines)
              if (order.lines[line.id] case final told?) _line(line, told),
        ]),
      ],
    );
  }

  Widget _codeBar(RefundController refunds) => LavkooActionBar(
        child: CustomButton(
            isLoading: refunds.isLoading,
            buttonText: getTranslated(
                _sentTo == null ? 'send_me_the_code' : 'open_the_order',
                context),
            onTap: _sentTo == null ? _sendCode : _open),
      );

  Widget? _callOffBar(RefundController refunds, GuestOrder order) =>
      order.mayBeCalledOff
          ? LavkooActionBar(
              child: CustomButton(
                  isLoading: refunds.isLoading,
                  buttonText: getTranslated('cancel_order', context),
                  onTap: _callOff),
            )
          : null;

  List<Widget> _askForTheCode() {
    final sentTo = _sentTo;

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
        child: Text(
            sentTo == null
                ? getTranslated('we_send_a_code_first', context)!
                : '${getTranslated('it_went_to', context)} \u2068${sentTo.join(' · ')}\u2069',
            style: textRegular.copyWith(
                fontSize: 16,
                height: 1.65,
                color: LavkooLook.of(context).palette.text)),
      ),
      if (sentTo != null) ...[
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CodeNiches(digits: _figures, onChanged: _write)),
        Center(
          child: TextButton(
              onPressed: _sendCode,
              child: Text(getTranslated('resend', context)!)),
        ),
      ],
    ];
  }

  Widget _line(OrderDetailsModel line, GuestLine told) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: RefundedThing(
            line,
            below: told.mayGoBack && told.form.piecesLeft != 0
                ? CustomButton(
                    buttonText: getTranslated('req_refund', context),
                    onTap: () => _giveBack(line))
                : null,
          ),
        ),
        for (final request in told.requests) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: LavkooStatus(
                  getTranslated(request.status, context) ?? request.status),
            ),
          ),
          ReturnToldWidget(request.told,
              lineQuantity: line.qty, isApproved: request.status == 'approved'),
        ],
      ]);
}
