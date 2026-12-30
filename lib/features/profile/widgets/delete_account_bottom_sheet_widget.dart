import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/more/widgets/logout_confirm_bottom_sheet_widget.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';

class DeleteAccountBottomSheet extends StatefulWidget {
  final String customerId;
  const DeleteAccountBottomSheet({super.key, required this.customerId});

  @override
  State<DeleteAccountBottomSheet> createState() =>
      _DeleteAccountBottomSheetState();
}

class _DeleteAccountBottomSheetState extends State<DeleteAccountBottomSheet> {
  /// How long the words are waited for before the account can be closed without them.
  static const Duration _patience = Duration(seconds: 4);

  /// Whether the shop takes away and keeps what the words say. The one that does writes a copy of one's data too; an older one is not
  /// spoken for. Null while it has not answered.
  bool? _doesWhatIsSaid;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    bool does = false;
    try {
      does = await context
              .read<ProfileController>()
              .ownData
              .state()
              .timeout(_patience) !=
          null;
    } catch (_) {
      // Not reached: nothing is promised.
    }
    if (mounted) setState(() => _doesWhatIsSaid = does);
  }

  /// The account is gone whether or not this sheet is still there to say so, so the rest does not hang on it.
  void _close() => context
          .read<ProfileController>()
          .deleteCustomerAccount(context, int.parse(widget.customerId))
          .then((answer) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          Navigator.pop(context);
        }
        if (answer.response?.statusCode == 200) _leave(Get.context!);
      });

  static void _leave(BuildContext context) {
    forgetTheCustomer(context);
    RouterHelper.getLoginRoute(action: RouteAction.pushNamedAndRemoveUntil);
  }

  @override
  Widget build(BuildContext context) {
    final profileController = context.watch<ProfileController>();

    return LavkooConfirm(
      scene: LavkooScene.ringsApart,
      title: getTranslated('delete_account', context)!,
      note: <String>[
        getTranslated('want_to_delete_account', context)!,
        if (_doesWhatIsSaid ?? false)
          getTranslated(
              'what_goes_and_what_stays_when_an_account_closes', context)!,
      ].join('\n\n'),
      confirm: getTranslated('delete', context)!,
      isDanger: true,
      isWorking: profileController.isDeleting || _doesWhatIsSaid == null,
      onConfirm: _close,
    );
  }
}
