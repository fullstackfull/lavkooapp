import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:html/parser.dart' as htmlparser;
import 'package:html/dom.dart' as dom;


class PolicySection {
  final String title;
  final List<Widget> contentWidgets;

  PolicySection({required this.title, required this.contentWidgets});
}

class HtmlPolicyWidget extends StatelessWidget {
  final String htmlString;
  final String title;

  const HtmlPolicyWidget({super.key, required this.htmlString, this.title = ''});

  String _extractPlainText(String html) {
    var document = htmlparser.parse(html);
    return document.body?.text ?? html;
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final sections = _parseHtmlToSections(htmlString, look);
    if (sections.isEmpty) {
      return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _buildParagraph(look, _extractPlainText(htmlString)));
    }

    // What stands before the first heading is read without being asked for.
    final hasIntro = sections.first.title == _untitled;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (hasIntro)
        LavkooPanel(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: sections.first.contentWidgets),
        ),
      for (final (index, section) in sections.skip(hasIntro ? 1 : 0).indexed)
        if (section.contentWidgets.isNotEmpty)
          LavkooFold(
            mark: '${index + 1}',
            title: section.title,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: section.contentWidgets),
          ),
    ]);
  }

  static const String _untitled = 'معلومات';







  String cleanText(String text) {
    return text.replaceAll('\u00A0', ' ').replaceAll('&nbsp;', ' ').trim();
  }

  List<PolicySection> _parseHtmlToSections(String html, LavkooLook look) {
    dom.Document document = htmlparser.parse(html);
    List<PolicySection> sections = [];

    String currentTitle = '';
    List<Widget> currentWidgets = [];

    void addCurrentSection() {
      if (currentTitle.isNotEmpty || currentWidgets.isNotEmpty) {
        sections.add(PolicySection(
          title: currentTitle.isNotEmpty ? currentTitle : _untitled,
          contentWidgets: List.from(currentWidgets),
        ));
      }
      currentTitle = '';
      currentWidgets = [];
    }

    var elements = document.body?.children ?? [];

    // If there is only one element or no headers at all, treat it differently
    bool hasHeaders = elements.any((el) {
      if (['h1', 'h2', 'h3', 'h4', 'h5', 'h6'].contains(el.localName)) return true;
      if (el.localName == 'p') {
        var boldElements = el.querySelectorAll('strong, b');
        if (boldElements.isNotEmpty) {
          final cleanElText = cleanText(el.text);
          final cleanBoldText = cleanText(boldElements.first.text ?? '');
          return cleanBoldText.length >= cleanElText.length * 0.7 &&
              cleanElText.length < 60 &&
              !cleanElText.endsWith(':');
        }
      }
      return false;
    });

    if (!hasHeaders) {
      for (var element in elements) {
        if (element.localName == 'ul' || element.localName == 'ol') {
          for (var li in element.children) {
            if (li.localName == 'li') {
              currentWidgets.add(_buildBulletPoint(look, li.text));
            }
          }
        } else if (element.localName == 'table') {
          // Very simple table parsing
          for (var tr in element.querySelectorAll('tr')) {
            var tds = tr.querySelectorAll('td, th');
            if (tds.length >= 2) {
              currentWidgets.add(_buildTableRow(look, tds[0].text, tds[1].text));
            } else if (tds.isNotEmpty) {
              currentWidgets.add(_buildParagraph(look, tds[0].text));
            }
          }
        } else {
          if (element.text.trim().isNotEmpty) {
            currentWidgets.add(_buildParagraph(look, element.text));
          }
        }
      }
      addCurrentSection();
      return sections;
    }

    for (var element in elements) {
      String tagName = element.localName ?? '';

      bool isHeader = ['h1', 'h2', 'h3', 'h4', 'h5', 'h6'].contains(tagName);

      if (!isHeader && tagName == 'p') {
        var boldElements = element.querySelectorAll('strong, b');
        if (boldElements.isNotEmpty) {
          final cleanElText = cleanText(element.text);
          final cleanBoldText = cleanText(boldElements.first.text ?? '');
          isHeader = cleanBoldText.length >= cleanElText.length * 0.7 &&
              cleanElText.length < 60 &&
              !cleanElText.endsWith(':');
        }
      }

      if (isHeader) {
        addCurrentSection();
        currentTitle = cleanText(element.text);

      } else if (tagName == 'ul' || tagName == 'ol') {
        for (var li in element.children) {
          if (li.localName == 'li') {
            currentWidgets.add(_buildBulletPoint(look, li.text));
          }
        }
      } else if (tagName == 'table') {
        for (var tr in element.querySelectorAll('tr')) {
          var tds = tr.querySelectorAll('td, th');
          if (tds.length >= 2) {
            currentWidgets.add(_buildTableRow(look, tds[0].text, tds[1].text));
          } else if (tds.isNotEmpty) {
            currentWidgets.add(_buildParagraph(look, tds[0].text));
          }
        }
      } else {
        if (element.text.trim().isNotEmpty) {
          currentWidgets.add(_buildParagraph(look, element.text));
        }
      }
    }

    addCurrentSection();
    return sections;
  }



  Widget _buildParagraph(LavkooLook look, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text.trim(),
          style: textRegular.copyWith(
              fontSize: 15, height: 1.8, color: look.palette.mutedText)),
    );
  }

  Widget _buildBulletPoint(LavkooLook look, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 11),
          child: SizedBox.square(
            dimension: 6,
            child: DecoratedBox(
                decoration: BoxDecoration(
                    color: look.palette.accent, shape: BoxShape.circle)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text.trim(),
              style: textRegular.copyWith(
                  fontSize: 15, height: 1.8, color: look.palette.mutedText)),
        ),
      ]),
    );
  }

  Widget _buildTableRow(LavkooLook look, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          flex: 2,
          child: Text(label.trim(),
              style: textBold.copyWith(
                  fontSize: 14, height: 1.6, color: look.palette.text)),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(value.trim(),
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.6, color: look.palette.mutedText)),
        ),
      ]),
    );
  }
}