import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/more/widgets/html_policy_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A long text on one paper: what comes before its first heading is read at once, and the numbered headings under it are its contents,
/// each of which opens where it stands.
class PolicyPaper extends StatefulWidget {
  const PolicyPaper({super.key, required this.intro, required this.chapters});

  final List<Widget> intro;
  final List<PolicySection> chapters;

  @override
  State<PolicyPaper> createState() => _PolicyPaperState();
}

class _PolicyPaperState extends State<PolicyPaper> {
  late final Set<int> _open = {if (widget.intro.isEmpty) 0};

  void _turn(int chapter) =>
      setState(() => _open.remove(chapter) || _open.add(chapter));

  @override
  Widget build(BuildContext context) {
    final line = LavkooLook.of(context).garden.line;

    return LavkooPane(
      kind: PaneKind.solid,
      outline: const ReceiptOutline(),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 34),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ...widget.intro,
        for (final (index, chapter) in widget.chapters.indexed) ...[
          if (index > 0 || widget.intro.isNotEmpty)
            Divider(height: 1, color: line),
          _Chapter(
              number: index + 1,
              section: chapter,
              isOpen: _open.contains(index),
              onTap: () => _turn(index)),
        ],
      ]),
    );
  }
}

class _Chapter extends StatelessWidget {
  const _Chapter(
      {required this.number,
      required this.section,
      required this.isOpen,
      required this.onTap});

  final int number;
  final PolicySection section;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        button: true,
        expanded: isOpen,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(children: [
              SizedBox(
                width: 40,
                child: Text('$number',
                    textScaler: TextScaler.noScaling,
                    style: look.figure(30,
                        color: isOpen
                            ? look.garden.sandText
                            : look.palette.mutedText)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(section.title,
                    textDirection: directionOf(section.title),
                    textAlign: beginningOf(context),
                    style: tajawalHeavy.copyWith(
                        fontSize: 17, height: 1.45, color: look.palette.text)),
              ),
              const SizedBox(width: 10),
              AnimatedRotation(
                turns: isOpen ? .5 : 0,
                duration: motion.duration,
                curve: motion.curve,
                child: Icon(Icons.expand_more_rounded,
                    size: 24, color: look.palette.mutedText),
              ),
            ]),
          ),
        ),
      ),
      LavkooGrows(
        duration: motion.duration,
        curve: motion.curve,
        alignment: Alignment.topCenter,
        child: isOpen
            ? Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: section.contentWidgets),
              )
            : const SizedBox(width: double.infinity),
      ),
    ]);
  }
}
