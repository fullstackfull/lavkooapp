import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/copy_of_own_data.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';

/// Asks for a copy of one's own data, says how far it is, and hands it on. It is not there on a shop that writes none.
class OwnDataCopyRow extends StatefulWidget {
  const OwnDataCopyRow({super.key});

  @override
  State<OwnDataCopyRow> createState() => _OwnDataCopyRowState();
}

class _OwnDataCopyRowState extends State<OwnDataCopyRow>
    with WidgetsBindingObserver {
  late final CopyOfOwnData _copy = context.read<ProfileController>().ownData;
  CopyTold? _told;
  bool _isWorking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _look();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Whoever was told to come back in some minutes comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _look();
  }

  Future<void> _look() async {
    try {
      final told = await _copy.state();
      if (mounted) setState(() => _told = told);
    } catch (_) {
      // Not reached: what was told before stands, and a page opened without a connection offers nothing it cannot do.
    }
  }

  Future<void> _ask() async {
    final told = await _copy.ask();
    if (mounted) setState(() => _told = told ?? _told);
  }

  Future<void> _go() => _work(() async {
        switch (_told!.state) {
          case CopyState.none:
            await _ask();
          case CopyState.preparing:
            final told = await _copy.state();
            if (mounted) setState(() => _told = told);
          case CopyState.ready:
            await _handOn();
        }
      });

  Future<void> _work(Future<void> Function() step) async {
    if (_isWorking) return;
    setState(() => _isWorking = true);
    try {
      await step();
    } catch (fault) {
      _say(ApiErrorHandler.getMessage(fault).toString());
    }
    if (mounted) setState(() => _isWorking = false);
  }

  Future<void> _handOn() async {
    final File? file = await _copy.file();
    if (file == null) {
      if (mounted) _say(getTranslated('your_copy_is_gone_ask_again', context)!);
      return _look();
    }
    try {
      if (!mounted) return;
      // An iPad opens the sheet beside the row that was touched.
      final RenderBox row = context.findRenderObject()! as RenderBox;
      await SharePlus.instance.share(ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'application/json')],
          sharePositionOrigin: row.localToGlobal(Offset.zero) & row.size));
    } finally {
      if (file.existsSync()) await file.delete();
    }
  }

  void _say(String words) {
    if (!mounted) return;
    showCustomSnackBarWidget(words, context,
        snackBarType: SnackBarType.warning);
  }

  @override
  Widget build(BuildContext context) {
    final CopyTold? told = _told;
    if (told == null) return const SizedBox.shrink();

    final Widget copy = LavkooRow(
      icon: Icons.folder_shared_outlined,
      title: getTranslated('a_copy_of_your_data', context)!,
      subtitle: switch (told) {
        CopyTold(state: CopyState.none) =>
          getTranslated('ask_for_a_copy_of_your_data', context),
        CopyTold(state: CopyState.preparing) =>
          getTranslated('your_copy_is_being_prepared', context),
        CopyTold(until: final DateTime until) =>
          getTranslated('your_copy_is_ready_until', context)!
              .replaceFirst('{day}', DateConverter.dayAndMonthOf(until)),
        _ => getTranslated('your_copy_is_ready', context),
      },
      trailing: _isWorking ? const LavkooRings(width: 34) : null,
      onTap: _go,
    );
    if (!told.mayBeRenewed) return copy;

    return Column(children: [
      copy,
      LavkooRow(
        icon: Icons.refresh_rounded,
        title: getTranslated('ask_for_a_newer_copy', context)!,
        subtitle: getTranslated('a_newer_copy_takes_its_place', context),
        onTap: () => _work(_ask),
      ),
    ]);
  }
}
