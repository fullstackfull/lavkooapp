import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/services/section_forms.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/images.dart';

/// The shop's newsletter and the field to ask for it with.
class NewsletterSectionRenderer extends SectionRenderer {
  const NewsletterSectionRenderer();

  @override
  List<String> get types => const ['newsletter'];

  @override
  bool canRender(ThemeSectionSchema section) => section.source.isForm;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      _Newsletter(key: ValueKey(section.uuid), section: section);
}

class _Newsletter extends StatefulWidget {
  const _Newsletter({super.key, required this.section});

  final ThemeSectionSchema section;

  @override
  State<_Newsletter> createState() => _NewsletterState();
}

class _NewsletterState extends State<_Newsletter> {
  final TextEditingController _address = TextEditingController();
  ButtonStage _stage = ButtonStage.ready;
  String? _said;

  /// Enough to catch a slip of the finger; whether an address is one is the shop's to say.
  static final RegExp _looksRight = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  bool get _isTaken => _stage == ButtonStage.done;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final address = _address.text.trim();
    if (!_looksRight.hasMatch(address)) {
      setState(() {
        _stage = ButtonStage.ready;
        _said = getTranslated(
            address.isEmpty ? 'email_is_required' : 'enter_valid_email_address',
            context);
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _stage = ButtonStage.working;
      _said = null;
    });
    final answer = await GetIt.instance<SectionForms>()
        .send(widget.section.source, {'email': address});
    if (!mounted) return;
    setState(() {
      _stage = answer.isTaken ? ButtonStage.done : ButtonStage.ready;
      _said = answer.message ??
          (answer.isTaken
              ? null
              : getTranslated('the_address_was_not_sent', context));
    });
  }

  /// The button is there again once another address is written.
  void _writeOn() {
    if (_said == null && _stage == ButtonStage.ready) return;
    setState(() {
      _stage = ButtonStage.ready;
      _said = null;
    });
  }

  @override
  Widget build(BuildContext context) => ThemeSectionShell(
        section: widget.section,
        hasHeading: false,
        child: Builder(builder: _drawn),
      );

  Widget _drawn(BuildContext context) {
    final style = ThemeStyle.of(context);
    final look = style.look;
    final edge = SectionEdge.of(context, 12);
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    final isInline = widget.section.variant == 'inline';
    final isSplit = widget.section.variant == 'split' && isWide;
    final words = _words(context,
        isCentred: !isSplit && !(isInline && isWide),
        size: isInline ? 17 : 24,
        hasSubtitle: !isInline);
    final form = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: _form(context));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        padding: isInline
            ? const EdgeInsets.symmetric(horizontal: 18, vertical: 16)
            : const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        decoration: BoxDecoration(
          borderRadius:
              BorderRadius.circular(edge == 0 ? 0 : look.glass.radius * 1.15),
          image: DecorationImage(
            image:
                AssetImage(look.isDark ? Images.sceneDark : Images.sceneLight),
            fit: BoxFit.cover,
          ),
        ),
        child: isWide && (isInline || isSplit)
            ? Row(children: [
                Expanded(child: words),
                const SizedBox(width: 24),
                Expanded(
                    child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: form)),
              ])
            : Column(children: [
                words,
                SizedBox(height: isInline ? 10 : 20),
                form,
              ]),
      ),
    );
  }

  /// The letters of the picture behind them, which the look's own may not be read on.
  Color _ink(ThemeStyle style) =>
      style.look.isDark ? const Color(0xFFF7F4EA) : const Color(0xFF0B2E22);

  Widget _words(BuildContext context,
      {required bool isCentred,
      required double size,
      required bool hasSubtitle}) {
    final style = ThemeStyle.of(context);
    final type = style.look.typography;
    final ink = _ink(style);

    Widget line(String text, double size, FontWeight weight, double height) =>
        Text(text,
            textAlign: isCentred ? TextAlign.center : TextAlign.start,
            textDirection: directionOf(text),
            style: TextStyle(
                color: ink,
                fontSize: size,
                height: height,
                fontWeight: weight));

    return Column(
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (widget.section.title case final title?)
          Semantics(
              header: true, child: line(title, size, type.headingWeight, 1.35)),
        if (widget.section.subtitle case final subtitle? when hasSubtitle)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: line(subtitle, 15.5, FontWeight.w400, type.lineHeight),
          ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final style = ThemeStyle.of(context);
    final palette = style.look.palette;
    final corners = BorderRadius.circular(style.look.shape.radiusButton);
    // Side by side as long as the address still has room to be read.
    final isStacked = MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    OutlineInputBorder line(Color color, [double width = 1]) =>
        OutlineInputBorder(
            borderRadius: corners,
            borderSide: BorderSide(color: color, width: width));

    final field = Semantics(
      label: getTranslated('email', context),
      child: TextField(
        controller: _address,
        onChanged: (_) => _writeOn(),
        onSubmitted: (_) => _send(),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        readOnly: _stage == ButtonStage.working,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        textInputAction: TextInputAction.send,
        autocorrect: false,
        style: TextStyle(color: palette.text, fontSize: 15),
        decoration: InputDecoration(
          hintText: getTranslated('enter_your_email', context),
          hintStyle: TextStyle(color: palette.mutedText, fontSize: 15),
          filled: true,
          fillColor: palette.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          enabledBorder: line(palette.border),
          focusedBorder: line(palette.primary, 2),
        ),
      ),
    );
    final button = LavkooButton(
      look: style.look,
      label: getTranslated('subscribe', context) ?? '',
      stage: _stage,
      height: 50,
      onTap: _send,
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (isStacked) ...[
        field,
        const SizedBox(height: 10),
        button,
      ] else
        Row(children: [
          Expanded(child: field),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 104, maxWidth: 150),
            child: IntrinsicWidth(child: button),
          ),
        ]),
      if (_said case final said?)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            liveRegion: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                    _isTaken
                        ? Icons.check_circle_outline_rounded
                        : Icons.error_outline_rounded,
                    size: 19,
                    color: _ink(style)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(said,
                      textDirection: directionOf(said),
                      style: TextStyle(
                          color: _ink(style),
                          fontSize: 14.5,
                          height: 1.4,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
    ]);
  }
}
