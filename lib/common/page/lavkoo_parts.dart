import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A part of a page that is read as one thing, with its name over it when it needs one.
class LavkooPanel extends StatelessWidget {
  const LavkooPanel({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 14),
    this.color,
    this.onTap,
  });

  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final title = this.title;

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: look.card.copyWith(color: color),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: look.cardCorners,
          clipBehavior: Clip.antiAlias,
          child: _touched(
            Padding(
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Padding(
                      // Rows that reach the edges leave the title its own room.
                      padding: padding == EdgeInsets.zero
                          ? const EdgeInsets.fromLTRB(16, 14, 16, 0)
                          : EdgeInsets.zero,
                      child: Row(children: [
                        if (icon != null) ...[
                          Icon(icon, size: 20, color: palette.accent),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(title,
                                style: tajawalHeavy.copyWith(
                                    fontSize: 16, color: palette.text)),
                          ),
                        ),
                        if (trailing case final trailing?)
                          ConstrainedBox(
                            // The title keeps more than half of the row.
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * .4),
                            child: trailing,
                          ),
                      ]),
                    ),
                    SizedBox(height: padding == EdgeInsets.zero ? 6 : 14),
                  ],
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _touched(Widget child) =>
      onTap == null ? child : InkWell(onTap: onTap, child: child);
}

/// The name of what follows on the page itself, outside any panel.
class LavkooHeading extends StatelessWidget {
  const LavkooHeading(this.title,
      {super.key,
      this.trailing,
      this.padding = const EdgeInsets.fromLTRB(20, 10, 20, 12)});

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title,
                  style: tajawalBlack.copyWith(
                      fontSize: 19,
                      height: 1.3,
                      color: LavkooLook.of(context).palette.text)),
            ),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Rows that belong together, in one panel, told apart by a hairline that starts where their words do.
class LavkooRows extends StatelessWidget {
  const LavkooRows(
      {super.key, required this.children, this.title, this.margin});

  final String? title;
  final List<Widget> children;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    if (children.isEmpty) return const SizedBox.shrink();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (title case final title?)
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 20, 10),
          child: Semantics(
            header: true,
            child: Text(title,
                style: textBold.copyWith(
                    fontSize: 13, color: look.palette.mutedText)),
          ),
        ),
      LavkooPanel(
        padding: EdgeInsets.zero,
        margin: margin ?? const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: Column(children: [
          for (final (index, row) in children.indexed) ...[
            if (index > 0)
              Divider(
                  height: 1,
                  thickness: .8,
                  indent: 64,
                  endIndent: 16,
                  color: look.palette.border.withValues(alpha: .7)),
            row,
          ],
        ]),
      ),
    ]);
  }
}

/// One row: what it is, what it says now, and where it leads.
class LavkooRow extends StatelessWidget {
  const LavkooRow({
    super.key,
    required this.title,
    this.icon,
    this.picture,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.isDanger = false,
  });

  final String title;
  final IconData? icon;

  /// A drawing of the shop's own in place of [icon].
  final Widget? picture;
  final String? subtitle;

  /// What is chosen now, before the arrow.
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final ink = isDanger ? palette.error : palette.text;

    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 14, 10),
            child: Row(children: [
              if (icon != null || picture != null) ...[
                LavkooMark(icon: icon, picture: picture, isDanger: isDanger),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: textBold.copyWith(
                            fontSize: 15, height: 1.4, color: ink)),
                    if (subtitle case final subtitle? when subtitle.isNotEmpty)
                      Text(subtitle,
                          style: textRegular.copyWith(
                              fontSize: 12.5,
                              height: 1.5,
                              color: palette.mutedText)),
                  ],
                ),
              ),
              if (value case final value?) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: Text(value,
                      textAlign: TextAlign.end,
                      style: textMedium.copyWith(
                          fontSize: 13, color: palette.mutedText)),
                ),
              ],
              if (trailing != null) ...[const SizedBox(width: 10), trailing!],
              if (trailing == null && onTap != null) ...[
                const SizedBox(width: 6),
                Icon(forwardChevron(context),
                    size: 20, color: palette.mutedText),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// The small plate a drawing stands on.
class LavkooMark extends StatelessWidget {
  const LavkooMark(
      {super.key,
      this.icon,
      this.picture,
      this.size = 40,
      this.isDanger = false});

  final IconData? icon;
  final Widget? picture;
  final double size;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color:
            isDanger ? palette.error.withValues(alpha: .1) : palette.surfaceAlt,
        borderRadius: BorderRadius.circular(
            (look.shape.radiusCard * .5).clamp(0, size / 2)),
      ),
      child: picture == null
          ? Icon(icon,
              size: size * .5,
              color: isDanger ? palette.error : palette.primary)
          : SizedBox.square(dimension: size * .5, child: picture),
    );
  }
}

/// What the state of a thing means for the one who reads it.
enum LavkooTone { calm, good, waiting, bad }

/// The state of a thing in a word, told apart by its dot and its word, not by its colour alone.
class LavkooStatus extends StatelessWidget {
  const LavkooStatus(this.label, {super.key, this.tone = LavkooTone.calm});

  final String label;
  final LavkooTone tone;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final color = switch (tone) {
      LavkooTone.calm => palette.mutedText,
      LavkooTone.good => palette.success,
      LavkooTone.waiting => palette.warning,
      LavkooTone.bad => palette.error,
    };

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: .1), palette.surface),
        borderRadius: BorderRadius.circular(
            look.components.badge == LookBadge.pill ? 99 : 6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(label,
              style:
                  textBold.copyWith(fontSize: 12, height: 1.3, color: color)),
        ),
      ]),
    );
  }
}

/// A choice between a few parts of a page. The plate under the chosen one slides to it.
class LavkooSegments extends StatelessWidget {
  const LavkooSegments({
    super.key,
    required this.labels,
    required this.index,
    required this.onSelect,
    this.margin = const EdgeInsets.fromLTRB(16, 4, 16, 14),
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final corners = BorderRadius.circular(look.shape.radiusButton.clamp(0, 24));
    final time = LavkooMotion.of(context).duration * .7;

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration:
            BoxDecoration(color: palette.surfaceAlt, borderRadius: corners),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: IntrinsicHeight(
            child: Stack(children: [
              Positioned.fill(
                child: AnimatedAlign(
                  duration: time,
                  curve: Curves.easeOutCubic,
                  alignment: AlignmentDirectional(
                      labels.length < 2
                          ? 0
                          : -1 + 2 * index / (labels.length - 1),
                      0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / labels.length,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: palette.primary, borderRadius: corners),
                    ),
                  ),
                ),
              ),
              Row(children: [
                for (final (at, label) in labels.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: at == index,
                      inMutuallyExclusiveGroup: true,
                      child: InkWell(
                        borderRadius: corners,
                        onTap: () => onSelect(at),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 6),
                          child: AnimatedDefaultTextStyle(
                            duration: time,
                            style: textBold.copyWith(
                                fontSize: 13,
                                height: 1.25,
                                color: at == index
                                    ? palette.onPrimary
                                    : palette.text),
                            child: Text(label,
                                maxLines: 2, textAlign: TextAlign.center),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A line of a bill or of a list of facts: what, and how much.
class LavkooFact extends StatelessWidget {
  const LavkooFact(this.name, this.value,
      {super.key, this.isStrong = false, this.valueColor, this.child});

  final String name;
  final String value;
  final bool isStrong;
  final Color? valueColor;

  /// In place of [value], for what is more than a word.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final style = isStrong
        ? tajawalHeavy.copyWith(fontSize: 17, color: palette.text)
        : textRegular.copyWith(fontSize: 14, color: palette.mutedText);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isStrong ? 6 : 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(name, style: style)),
        const SizedBox(width: 12),
        Flexible(
          child: child ??
              Text(value,
                  textAlign: TextAlign.end,
                  style: style.copyWith(
                      fontWeight: isStrong ? FontWeight.w800 : FontWeight.w600,
                      color: valueColor ?? palette.text)),
        ),
      ]),
    );
  }
}

/// One step of something that happens in order.
class LavkooStep {
  const LavkooStep(
      {required this.title,
      this.note,
      this.icon,
      required this.isDone,
      this.hasFailed = false,
      this.child});

  final String title;
  final String? note;
  final IconData? icon;
  final bool isDone;

  /// Where the way ended before its end.
  final bool hasFailed;

  /// What this step alone shows: a map, a picture of the parcel at the door.
  final Widget? child;
}

/// What has happened and what is still to come, one under the other, joined by a line that is drawn as far as things have come.
class LavkooSteps extends StatelessWidget {
  const LavkooSteps({super.key, required this.steps});

  final List<LavkooStep> steps;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final now = steps.lastIndexWhere((step) => step.isDone);

    return Column(children: [
      for (final (index, step) in steps.indexed)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: 40,
              child: Column(children: [
                AnimatedContainer(
                  duration: LavkooMotion.of(context).duration,
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: step.hasFailed
                        ? palette.error
                        : step.isDone
                            ? palette.primary
                            : palette.surfaceAlt,
                    border: index == now && !step.hasFailed
                        ? Border.all(color: palette.accent, width: 2.5)
                        : null,
                  ),
                  child: Icon(
                      index < now
                          ? Icons.check_rounded
                          : step.icon ?? Icons.check_rounded,
                      size: 18,
                      color: step.hasFailed
                          ? palette.surface
                          : step.isDone
                              ? palette.onPrimary
                              : palette.mutedText),
                ),
                if (index < steps.length - 1)
                  Expanded(
                    child: Container(
                        width: 2,
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        color: index < now ? palette.primary : palette.border),
                  ),
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                    top: 5, bottom: index < steps.length - 1 ? 22 : 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(step.title,
                        style: textBold.copyWith(
                            fontSize: 15,
                            color: step.isDone
                                ? palette.text
                                : palette.mutedText)),
                    if (step.note case final note? when note.isNotEmpty)
                      Text(note,
                          style: textRegular.copyWith(
                              fontSize: 12.5, color: palette.mutedText)),
                    if (step.child case final child?) ...[
                      const SizedBox(height: 10),
                      child,
                    ],
                  ],
                ),
              ),
            ),
          ]),
        ),
    ]);
  }
}

/// How many of something wait, at the end of a row.
class LavkooCount extends StatelessWidget {
  const LavkooCount(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Container(
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
          color: palette.accent, borderRadius: BorderRadius.circular(13)),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text('$count',
            style: textBold.copyWith(fontSize: 13, color: palette.onAccent)),
      ),
    );
  }
}

/// A card whose content is folded away under its title until somebody asks for it.
class LavkooFold extends StatelessWidget {
  const LavkooFold(
      {super.key, required this.title, required this.child, this.mark});

  final String title;

  /// A number or a letter before the title.
  final String? mark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final motion = LavkooMotion.of(context);

    return LavkooPanel(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          expansionAnimationStyle:
              AnimationStyle(duration: motion.duration, curve: motion.curve),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          iconColor: palette.accent,
          collapsedIconColor: palette.mutedText,
          leading: switch (mark) {
            null => null,
            final mark => LavkooMark(
                size: 34,
                picture: Center(
                  child: Text(mark,
                      textScaler: TextScaler.noScaling,
                      style: textBold.copyWith(
                          fontSize: 14, height: 1, color: palette.primary)),
                ),
              ),
          },
          title: Text(title,
              style: textBold.copyWith(
                  fontSize: 15.5, height: 1.5, color: palette.text)),
          children: [child],
        ),
      ),
    );
  }
}
