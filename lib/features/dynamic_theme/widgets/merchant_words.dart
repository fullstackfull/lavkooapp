import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';

/// Words a merchant set in the builder's own editor: paragraphs, lists, headings and links.
///
/// They are drawn as native text. What would bring in a page or a program of its own is left out,
/// and a link goes the way every link of the page goes.
class MerchantWords extends StatelessWidget {
  const MerchantWords(this.words,
      {super.key, required this.size, this.align = TextAlign.start});

  final String words;
  final double size;
  final TextAlign align;

  static const ThemeActionResolver _actions = ThemeActionResolver();
  static const Set<String> _ways = {'https', 'http', 'mailto', 'tel'};
  static const Set<String> _foreign = {
    'iframe', 'object', 'embed', 'script', 'style', 'form', 'input', //
    'video', 'audio', 'svg', 'link', 'meta', 'base',
  };

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return HtmlWidget(
      words,
      textStyle: TextStyle(
        color: style.textPrimary,
        fontSize: size,
        height: style.look.typography.lineHeight,
      ),
      customStylesBuilder: (element) => switch (element.localName) {
        'a' => {'color': _hex(style.primary)},
        'p' when align != TextAlign.start => {'text-align': align.name},
        _ => null,
      },
      customWidgetBuilder: (element) =>
          _foreign.contains(element.localName) ? const SizedBox.shrink() : null,
      onTapUrl: (url) {
        if (_ways.contains(Uri.tryParse(url)?.scheme)) {
          _actions.go(context, ThemeAction(type: 'url', url: url));
        }
        return true;
      },
      // A markup mistake must cost these words, never the page.
      onErrorBuilder: (context, element, error) => const SizedBox.shrink(),
    );
  }

  static String _hex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
}
