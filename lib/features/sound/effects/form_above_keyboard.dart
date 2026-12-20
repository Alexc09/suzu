import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'form_box.dart';

/// Scrolls the sheet so that everything from the name field [field] down to the end of its [FormBox],
/// where the buttons are, is in sight. Without room for both, the field wins. At once, as it follows
/// the keyboard, which moves by itself.
void showFormFrom(BuildContext field) {
  final form = _formAround(field);
  final fieldBox = field.findRenderObject()! as RenderBox;
  final viewport = RenderAbstractViewport.of(form);
  final position = Scrollable.of(field).position;
  // From the form's upper edge and its laid out sizes, as it can still be growing open.
  double scrolledTo(double alignment) =>
      viewport.getOffsetToReveal(form, alignment, rect: Rect.zero).offset;
  final fieldTop = fieldBox.localToGlobal(Offset.zero, ancestor: form).dy;
  final fieldAtTop = scrolledTo(0) + fieldTop - _aboveField;
  final buttonsAtEnd = scrolledTo(1) + form.size.height;
  final target = math
      .min(math.max(position.pixels, buttonsAtEnd), fieldAtTop)
      .clamp(position.minScrollExtent, position.maxScrollExtent);
  if (target != position.pixels) position.jumpTo(target);
}

/// Room for the label on the field's edge. No less than the text field itself keeps above its cursor,
/// or the sheet would move at the first letter.
const double _aboveField = 12;

RenderBox _formAround(BuildContext field) {
  RenderBox? form;
  field.visitAncestorElements((element) {
    if (element.widget is FormBox) form = element.renderObject! as RenderBox;
    return form == null;
  });
  assert(form != null, 'A SoundNameField stands in a FormBox.');
  return form!;
}
