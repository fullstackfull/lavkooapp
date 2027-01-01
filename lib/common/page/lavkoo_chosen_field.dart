import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_plate.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/helper/filed_name.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A part of a form that is chosen and not written. It lies among the written ones like one of them, and a touch shows on a sheet what
/// there is to choose from.
class LavkooChosenField<T extends Object> extends StatelessWidget {
  const LavkooChosenField({
    super.key,
    required this.label,
    this.choices = const [],
    required this.nameOf,
    required this.onChoose,
    this.askWith,
    this.chosen,
    this.whenMissing,
    this.icon,
    this.isRequired = false,
  });

  final String label;
  final List<T> choices;

  /// A sheet of the page's own in place of the one of [choices], where there are too many of them to be held here.
  final Future<T?> Function(BuildContext context)? askWith;
  final String Function(T choice) nameOf;
  final T? chosen;

  /// Nothing while something else has to be chosen first.
  final ValueChanged<T>? onChoose;

  /// What the form says under it while nothing is chosen; nothing where that is allowed.
  final String? whenMissing;
  final IconData? icon;
  final bool isRequired;

  Future<void> _ask(BuildContext context, FormFieldState<T> field) async {
    final taken = askWith != null
        ? await askWith!(context)
        : await showModalBottomSheet<T>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => _Choices(
                title: label, choices: choices, nameOf: nameOf, chosen: chosen),
          );
    if (taken == null) return;
    onChoose!(taken);
    if (context.mounted) field.didChange(taken);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return FormField<T>(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) => chosen == null ? whenMissing : null,
      builder: (field) => Semantics(
        button: true,
        child: InkWell(
          onTap: onChoose == null ? null : () => _ask(context, field),
          borderRadius: look.inputCorners,
          child: InputDecorator(
            isEmpty: chosen == null,
            decoration: fieldPlate(look,
                    label: label,
                    isRequired: isRequired,
                    before: icon == null
                        ? null
                        : Padding(
                            padding: const EdgeInsetsDirectional.only(
                                start: 16, end: 10),
                            child: Icon(icon,
                                size: 21, color: look.garden.sandText)),
                    after: Icon(Icons.keyboard_arrow_down_rounded,
                        size: 22, color: palette.mutedText))
                .copyWith(
                    enabled: onChoose != null, errorText: field.errorText),
            child: Text(chosen == null ? '' : nameOf(chosen!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textMedium.copyWith(
                    fontSize: 16, height: 1.4, color: palette.text)),
          ),
        ),
      ),
    );
  }
}

/// What there is to choose from, as the leaves of a register: the letter large in the margin, the names that begin with it beside it, and at
/// the edge all the letters to run a thumb along. Where it is more than a few, over it is written what is looked for.
class _Choices<T extends Object> extends StatefulWidget {
  const _Choices(
      {required this.title,
      required this.choices,
      required this.nameOf,
      required this.chosen});

  final String title;
  final List<T> choices;
  final String Function(T choice) nameOf;
  final T? chosen;

  static const int _few = 10;

  @override
  State<_Choices<T>> createState() => _ChoicesState<T>();
}

class _ChoicesState<T extends Object> extends State<_Choices<T>> {
  static const double _margin = 58;
  static const double _besideTheLetters = 44;
  static const double _nameSize = 16;

  String _sought = '';
  late final List<String> _names = [
    for (final choice in widget.choices) widget.nameOf(choice)
  ];
  late final Map<String, int> _letters = _lettersOf(_names);
  ScrollController? _list;

  /// Where each letter begins. A list the shop put in another order than that of its names has none.
  static Map<String, int> _lettersOf(List<String> names) {
    final letters = <String, int>{};
    var last = '';
    for (final (at, name) in names.indexed) {
      final letter = letterOf(name);
      if (letter == last) continue;
      if (letters.containsKey(letter)) return const {};
      letters[last = letter] = at;
    }

    return letters;
  }

  double _heightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(_nameSize) * 1.4 + 30;

  /// Opens at what is chosen, with what stands before it in sight.
  ScrollController _open(double height) {
    final chosen = widget.chosen;
    final at = chosen == null ? 0 : widget.choices.indexOf(chosen);

    return _list ??=
        ScrollController(initialScrollOffset: at > 3 ? (at - 2) * height : 0);
  }

  void _hop(String letter, double height) {
    LavkooTouch.selection();
    final list = _list!;
    list.jumpTo(
        (_letters[letter]! * height).clamp(0, list.position.maxScrollExtent));
  }

  @override
  void dispose() {
    _list?.dispose();
    super.dispose();
  }

  Widget _row(int at, {required bool hasLetter, required bool isLined}) =>
      _Name(
        _names[at],
        letter: hasLetter ? letterOf(_names[at]) : null,
        margin: _letters.isEmpty ? 20 : _margin,
        size: _nameSize,
        isLined: isLined,
        isChosen: widget.choices[at] == widget.chosen,
        onTap: () => Navigator.of(context).pop(widget.choices[at]),
      );

  @override
  Widget build(BuildContext context) {
    final height = _heightOf(context);
    if (widget.choices.length <= _Choices._few) {
      return LavkooSheet(title: widget.title, rows: [
        for (var at = 0; at < _names.length; at++)
          SizedBox(
            height: height,
            child: _row(at,
                hasLetter: _letters.containsValue(at), isLined: at > 0),
          ),
      ]);
    }
    final sought = filedName(_sought);
    final found = [
      for (final (at, name) in _names.indexed)
        if (filedName(name).contains(sought)) at
    ];
    final hasRail = _sought.isEmpty && _letters.length > 4;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: LavkooSheet(
        title: widget.title,
        isScrolled: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (written) => setState(() => _sought = written.trim()),
              decoration: fieldPlate(LavkooLook.of(context),
                  hint: getTranslated('search', context),
                  before: const Padding(
                      padding: EdgeInsetsDirectional.only(start: 14, end: 8),
                      child: Icon(Icons.search_rounded, size: 22))),
            ),
          ),
          Expanded(
            child: found.isEmpty
                ? SingleChildScrollView(
                    child: LavkooEmpty(
                        scene: LavkooScene.searchNone,
                        title: getTranslated('nothing_called', context)!
                            .replaceAll('{words}', _sought)),
                  )
                : Row(children: [
                    Expanded(
                      child: ListView.builder(
                        controller: _open(height),
                        padding: EdgeInsets.zero,
                        itemExtent: height,
                        itemCount: found.length,
                        itemBuilder: (_, index) => _row(found[index],
                            hasLetter: _letters.isNotEmpty &&
                                (index == 0 ||
                                    letterOf(_names[found[index]]) !=
                                        letterOf(_names[found[index - 1]])),
                            isLined: index > 0),
                      ),
                    ),
                    if (hasRail)
                      _Letters(_letters.keys.toList(),
                          width: _besideTheLetters,
                          onLetter: (letter) => _hop(letter, height)),
                  ]),
          ),
        ]),
      ),
    );
  }
}

/// One name on its line, and in the margin the letter it is the first of.
class _Name extends StatelessWidget {
  const _Name(
    this.name, {
    required this.letter,
    required this.margin,
    required this.size,
    required this.isLined,
    required this.isChosen,
    required this.onTap,
  });

  final String name;
  final String? letter;
  final double margin;
  final double size;

  /// Whether a line parts it from the name before it.
  final bool isLined;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Semantics(
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        onTap: () {
          if (!isChosen) LavkooTouch.selection();
          onTap();
        },
        child: Row(children: [
          SizedBox(
            width: margin,
            child: letter == null
                ? null
                : ExcludeSemantics(
                    child: Text(letter!,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: tajawalBlack.copyWith(
                            fontSize: 27,
                            height: 1.2,
                            color: look.garden.sandText)),
                  ),
          ),
          Expanded(
            child: Container(
              height: double.infinity,
              padding: const EdgeInsetsDirectional.only(end: 20),
              decoration: isLined
                  ? BoxDecoration(
                      border: Border(top: BorderSide(color: look.garden.line)))
                  : null,
              child: Row(children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(name,
                        maxLines: 1,
                        textDirection: directionOf(name),
                        style: (isChosen ? textBold : textMedium).copyWith(
                            fontSize: size, height: 1.4, color: palette.text)),
                  ),
                ),
                if (isChosen)
                  Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsetsDirectional.only(start: 12),
                    decoration: BoxDecoration(
                        gradient: look.garden.lamp, shape: BoxShape.circle),
                    child: Icon(Icons.check_rounded,
                        size: 18, color: look.garden.lampInk),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// All the letters at the edge of the register, for a thumb to run along. Whoever has the screen read out has the search for that.
class _Letters extends StatefulWidget {
  const _Letters(this.letters, {required this.width, required this.onLetter});

  final List<String> letters;
  final double width;
  final ValueChanged<String> onLetter;

  @override
  State<_Letters> createState() => _LettersState();
}

class _LettersState extends State<_Letters> {
  static const double _line = 21;

  int? _under;

  void _touch(Offset at, double height) {
    final under = (at.dy / height * widget.letters.length)
        .floor()
        .clamp(0, widget.letters.length - 1);
    if (under == _under) return;
    setState(() => _under = under);
    widget.onLetter(widget.letters[under]);
  }

  void _let() => setState(() => _under = null);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return ExcludeSemantics(
      child: LayoutBuilder(builder: (context, box) {
        final height = math.min(box.maxHeight, _line * widget.letters.length);

        return Center(
          widthFactor: 1,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragDown: (hand) => _touch(hand.localPosition, height),
            onVerticalDragUpdate: (hand) => _touch(hand.localPosition, height),
            onVerticalDragEnd: (_) => _let(),
            onVerticalDragCancel: _let,
            child: SizedBox(
              width: widget.width,
              height: height,
              child: Column(children: [
                for (final (at, letter) in widget.letters.indexed)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(letter,
                          textScaler: TextScaler.noScaling,
                          style: textBold.copyWith(
                              fontSize: at == _under ? 20 : 13,
                              height: 1.3,
                              color: at == _under
                                  ? look.palette.text
                                  : look.garden.sandText)),
                    ),
                  ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}
