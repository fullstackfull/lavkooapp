import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final bool isBackButtonExist;
  final bool showActionButton;
  final Function()? onBackPressed;
  final bool centerTitle;
  final double? fontSize;
  final bool showResetIcon;
  final Widget? reset;
  final bool showLogo;
  final Color? backgroundColor;
  final Color? textColor;

  const CustomAppBar({
    super.key,
    required this.title,
    this.isBackButtonExist = true,
    this.onBackPressed,
    this.centerTitle = true,
    this.showActionButton = true,
    this.fontSize,
    this.showResetIcon = false,
    this.reset,
    this.showLogo = false,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final ink = textColor ?? look.palette.text;
    final isCentred = look.components.header == LookHeader.centered;

    return AppBar(
      actions: [
        if (showResetIcon && reset != null) reset!,
        const SizedBox(width: 8),
      ],
      backgroundColor: backgroundColor ?? look.palette.background,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: _height,
      automaticallyImplyLeading: false,
      iconTheme: IconThemeData(color: ink),
      title: Text(
        title ?? '',
        style: tajawalBlack.copyWith(
            fontSize: fontSize ?? 20, height: 1.3, color: ink),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      centerTitle: isCentred && centerTitle,
      titleSpacing: isBackButtonExist ? 4 : 20,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(
          bottom: BorderSide(
              color: look.palette.border.withValues(alpha: .5), width: .8)),
      leadingWidth: isBackButtonExist
          ? 60
          : showLogo
              ? 120
              : ZoomDrawer.of(context) == null
                  ? 0
                  : 56,
      leading: isBackButtonExist
          ? Center(
              child: LavkooRoundButton(
                icon: Icons.arrow_back_ios_new_rounded,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => onBackPressed != null
                    ? onBackPressed!()
                    : Navigator.pop(context),
              ),
            )
          : showLogo
              ? const Padding(
                  padding: EdgeInsetsDirectional.only(start: 16),
                  child: LavkooPageLogo(height: 22),
                )
              : Builder(builder: (context) {
                  final drawer = ZoomDrawer.of(context);
                  if (drawer == null) return const SizedBox.shrink();
                  return IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).openAppDrawerTooltip,
                    icon: Icon(Icons.menu_rounded, color: ink),
                    onPressed: () => drawer.toggle(),
                  );
                }),
    );
  }

  static const double _height = 60;

  @override
  Size get preferredSize => const Size.fromHeight(_height);
}
