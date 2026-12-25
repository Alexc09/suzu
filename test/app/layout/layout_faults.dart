import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Finds what longer words break on a page: overflow, words cut with "…", words broken in the
/// middle, and text taller than its box. It reads the render tree, as Flutter reports an overflow
/// only once per widget.

/// The made-up songs of the tests: a song's own name may end in "…".
final RegExp _songWords = RegExp(
  r'Made-up|Test Ar|Test Al|Artist A|Album A|Song \d|\.mp3|/storage/',
);

/// Letters of scripts that may break a line anywhere, or that the test fonts draw as boxes.
final RegExp _breaksAnywhere = RegExp(r'[\u3040-\u30ff\u4e00-\u9fff\uac00-\ud7af]');

/// Rounding in text layout.
const double _tolerance = 0.6;

/// Every fault on screen now, each as "what: text (file:line)".
Set<String> layoutFaults(WidgetTester tester) {
  final faults = <String>{};
  for (final view in tester.binding.renderViews) {
    _visit(view, faults, isBox: false);
  }
  return faults;
}

void _visit(RenderObject object, Set<String> faults, {required bool isBox}) {
  if (object is RenderBox && !object.hasSize) return;
  if (object.toStringShort().contains('OVERFLOWING')) {
    faults.add('overflow: ${_firstWords(object)} (${_place(object)})');
  }
  if (object is RenderParagraph) {
    final fault = _paragraphFault(object);
    if (fault != null) faults.add('$fault (${_place(object)})');
  }
  // Pages under another page and tabs out of sight have no semantics children; parts that only
  // hide their words from screen readers do count.
  final isHiddenFromReaders =
      object is RenderExcludeSemantics || object is RenderSemanticsAnnotations;
  void visitChild(RenderObject child) => _visit(child, faults, isBox: isBox);
  isHiddenFromReaders
      ? object.visitChildren(visitChild)
      : object.visitChildrenForSemantics(visitChild);
}

String? _paragraphFault(RenderParagraph paragraph) {
  final text = paragraph.text.toPlainText(includePlaceholders: false).trim();
  if (text.isEmpty || _songWords.hasMatch(text) || paragraph.size.isEmpty) return null;
  // Icons are text too, in a private part of Unicode.
  if (text.runes.every(
    (rune) => rune >= 0xe000 && rune <= 0x10ffff && !(rune >= 0x1f000 && rune < 0x20000),
  )) {
    return null;
  }
  final shown = '"${text.replaceAll('\n', ' / ')}"';
  if (paragraph.didExceedMaxLines) return 'cut: $shown';
  if (paragraph.textSize.height > paragraph.size.height + _tolerance) return 'too tall: $shown';
  if (paragraph.textSize.width > paragraph.size.width + _tolerance) return 'too wide: $shown';
  final widestWord = paragraph.getMinIntrinsicWidth(double.infinity);
  if (paragraph.softWrap &&
      widestWord > paragraph.size.width + _tolerance &&
      !_breaksAnywhere.hasMatch(text)) {
    return 'broken word: $shown';
  }
  return null;
}

String _firstWords(RenderObject object) {
  final words = <String>[];
  void visit(RenderObject child) {
    if (child is RenderParagraph) words.add(child.text.toPlainText(includePlaceholders: false));
    child.visitChildren(visit);
  }

  object.visitChildren(visit);
  return '"${words.take(4).join(' | ')}"';
}

/// The first place in the app's own code that made [object].
String _place(RenderObject object) {
  final creator = object.debugCreator;
  if (creator is! DebugCreator) return '?';
  String? place = _placeOf(creator.element);
  if (place != null) return place;
  creator.element.visitAncestorElements((ancestor) {
    place = _placeOf(ancestor);
    return place == null;
  });
  return place ?? '?';
}

String? _placeOf(Element element) {
  final json = element.toDiagnosticsNode().toJsonMap(
    InspectorSerializationDelegate(service: WidgetInspectorService.instance),
  );
  final location = json['creationLocation'];
  if (location is! Map<String, Object?>) return null;
  final file = '${location['file']}';
  final start = file.lastIndexOf('/lib/');
  if (start < 0 || file.contains('/packages/flutter/')) return null;
  return '${file.substring(start + 1)}:${location['line']}';
}

/// A folder for a picture of every screen checked, to look at by eye
/// (`LAYOUT_PICTURES=<folder> flutter test …`). Null takes none.
final String? _picturesFolder = Platform.environment['LAYOUT_PICTURES'];

Future<void> takeLayoutPicture(WidgetTester tester, String name) async {
  final folder = _picturesFolder;
  if (folder == null) return;
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(
      Offset.zero & (view.size * view.flutterView.devicePixelRatio),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$folder/${name.replaceAll(RegExp('[ /]'), '_')}.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
