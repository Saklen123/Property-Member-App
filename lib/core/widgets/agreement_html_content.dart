import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

class AgreementHtmlContent extends StatelessWidget {
  const AgreementHtmlContent({
    required this.html,
    this.style = const TextStyle(
      color: Color(0xFF0F172A),
      fontSize: 14,
      height: 1.55,
    ),
    super.key,
  });

  final String html;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final nodes = html_parser.parseFragment(html).nodes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _buildBlocks(nodes, style),
    );
  }
}

List<Widget> _buildBlocks(List<dom.Node> nodes, TextStyle style) {
  final widgets = <Widget>[];
  for (final node in nodes) {
    if (node is dom.Text) {
      if (node.text.trim().isNotEmpty) {
        widgets.add(_richText([node], style));
      }
      continue;
    }
    if (node is! dom.Element) continue;
    final tag = node.localName?.toLowerCase() ?? '';
    if (tag == 'script' || tag == 'style') continue;
    if (tag == 'br') {
      widgets.add(const SizedBox(height: 8));
    } else if (tag == 'hr') {
      widgets.add(const Divider(height: 24));
    } else if (tag == 'ul' || tag == 'ol') {
      widgets.addAll(_buildList(node, style));
    } else if (tag == 'p' || _headingSizes.containsKey(tag)) {
      final isHeading = _headingSizes.containsKey(tag);
      final textStyle = isHeading
          ? style.copyWith(
              fontSize: _headingSizes[tag],
              fontWeight: FontWeight.w700,
            )
          : style;
      widgets.add(
        Padding(
          padding: EdgeInsets.only(
            top: isHeading ? 12 : 0,
            bottom: isHeading ? 6 : 10,
          ),
          child: _richText(node.nodes, textStyle),
        ),
      );
    } else if (_containsBlocks(node.nodes)) {
      widgets.addAll(_buildBlocks(node.nodes, style));
    } else if (node.nodes.isNotEmpty) {
      widgets.add(_richText(node.nodes, style));
    }
  }
  return widgets;
}

List<Widget> _buildList(dom.Element list, TextStyle style) {
  final ordered = list.localName?.toLowerCase() == 'ol';
  final items = list.children
      .where((element) => element.localName?.toLowerCase() == 'li')
      .toList();
  return [
    for (var index = 0; index < items.length; index++)
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Text(
                ordered ? '${index + 1}.' : '•',
                style: style,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _richText(
                    items[index]
                        .nodes
                        .where((node) =>
                            node is! dom.Element ||
                            !{'ul', 'ol'}
                                .contains(node.localName?.toLowerCase()))
                        .toList(),
                    style,
                  ),
                  ...items[index]
                      .children
                      .where((element) => {'ul', 'ol'}
                          .contains(element.localName?.toLowerCase()))
                      .expand((nested) => _buildList(nested, style)),
                ],
              ),
            ),
          ],
        ),
      ),
  ];
}

bool _containsBlocks(List<dom.Node> nodes) => nodes.any(
      (node) =>
          node is dom.Element &&
          {
            'p',
            'div',
            'section',
            'article',
            'ul',
            'ol',
            'blockquote',
            'h1',
            'h2',
            'h3',
            'h4',
            'h5',
            'h6',
          }.contains(node.localName?.toLowerCase()),
    );

Widget _richText(List<dom.Node> nodes, TextStyle style) => RichText(
      text: TextSpan(
        style: style,
        children: nodes.map((node) => _inlineSpan(node, style)).toList(),
      ),
    );

TextSpan _inlineSpan(dom.Node node, TextStyle style) {
  if (node is dom.Text) {
    return TextSpan(text: node.text.replaceAll(RegExp(r'\s+'), ' '));
  }
  if (node is! dom.Element) return const TextSpan();
  final tag = node.localName?.toLowerCase() ?? '';
  if (tag == 'br') return const TextSpan(text: '\n');
  final nestedStyle = switch (tag) {
    'strong' || 'b' => style.copyWith(fontWeight: FontWeight.w700),
    'em' || 'i' => style.copyWith(fontStyle: FontStyle.italic),
    'u' => style.copyWith(decoration: TextDecoration.underline),
    's' || 'del' => style.copyWith(decoration: TextDecoration.lineThrough),
    'a' => style.copyWith(
        color: const Color(0xFF0A1E45),
        decoration: TextDecoration.underline,
      ),
    'code' => style.copyWith(
        fontFamily: 'monospace',
        backgroundColor: const Color(0xFFF1F5F9),
      ),
    _ => style,
  };
  return TextSpan(
    style: nestedStyle,
    children:
        node.nodes.map((child) => _inlineSpan(child, nestedStyle)).toList(),
  );
}

const _headingSizes = {
  'h1': 20.0,
  'h2': 18.0,
  'h3': 16.0,
  'h4': 15.0,
  'h5': 14.0,
  'h6': 14.0,
};
