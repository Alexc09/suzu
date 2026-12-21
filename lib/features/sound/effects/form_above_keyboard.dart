import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'form_box.dart';

/// Scrolls the sheet so that everything from the name field [field] down to the end of its [FormBox],
/// where the buttons are, is in sight. Without room for both, the field wins. At once, as it follows
/// the keyboard, which moves by itself.
void showFormFrom(BuildContext field) {
  final position = Scrollable.of(field).position;
  final target = _FormPlace.of(
    field,
  ).scrollFor(position.pixels).clamp(position.minScrollExtent, position.maxScrollExtent);
  if (target != position.pixels) position.jumpTo(target);
}

/// Called as the keyboard grows, before the frame that shows it: in that frame's layout the sheet
/// scrolls by as much as the keyboard takes from it ([FormFollowingScrollController]). Scrolled a
/// frame later, after the sheet had shrunk, the buttons dipped under the keyboard and came back on
/// every frame of its slide, which made the form judder.
void keepFormAboveKeyboard(BuildContext field) {
  final position = Scrollable.of(field).position;
  if (position is _FormFollowingPosition && position.hasViewportDimension) {
    position.followForm(_FormPlace.of(field), viewportDimension: position.viewportDimension);
  }
}

/// The scroll offsets of a form, measured in the last layout.
class _FormPlace {
  const _FormPlace({required this.buttonsAtEnd, required this.fieldAtTop});

  /// Room for the label on the field's edge. No less than the text field itself keeps above its
  /// cursor, or the sheet would move at the first letter.
  static const double _aboveField = 12;

  /// The form's end, with its buttons, at the lower edge of the sheet.
  final double buttonsAtEnd;

  /// The field at the upper edge of the sheet (below a bar that stays).
  final double fieldAtTop;

  factory _FormPlace.of(BuildContext field) {
    final form = _formAround(field);
    final fieldBox = field.findRenderObject()! as RenderBox;
    final viewport = RenderAbstractViewport.of(form);
    // From the form's upper edge and its laid out sizes, as it can still be growing open.
    double scrolledTo(double alignment) =>
        viewport.getOffsetToReveal(form, alignment, rect: Rect.zero).offset;
    final fieldTop = fieldBox.localToGlobal(Offset.zero, ancestor: form).dy;
    return _FormPlace(
      buttonsAtEnd: scrolledTo(1) + form.size.height,
      fieldAtTop: scrolledTo(0) + fieldTop - _aboveField,
    );
  }

  /// Scrolled no more than needed, from [pixels]; [shrink] is how much shorter the sheet's view is
  /// now than when this was measured.
  double scrollFor(double pixels, {double shrink = 0}) =>
      math.min(math.max(pixels, buttonsAtEnd + shrink), fieldAtTop);

  static RenderBox _formAround(BuildContext field) {
    RenderBox? form;
    field.visitAncestorElements((element) {
      if (element.widget is FormBox) form = element.renderObject! as RenderBox;
      return form == null;
    });
    assert(form != null, 'A SoundNameField stands in a FormBox.');
    return form!;
  }
}

/// The scrolling of a sheet with a name field: see [keepFormAboveKeyboard].
class FormFollowingScrollController extends ScrollController {
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _FormFollowingPosition(
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

class _FormFollowingPosition extends ScrollPositionWithSingleContext {
  _FormFollowingPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  _FormPlace? _form;
  double _measuredDimension = 0;

  /// For the next layout only.
  void followForm(_FormPlace form, {required double viewportDimension}) {
    _form = form;
    _measuredDimension = viewportDimension;
    WidgetsBinding.instance.addPostFrameCallback((_) => _form = null);
  }

  @override
  bool applyViewportDimension(double viewportDimension) {
    final form = _form;
    final shrink = _measuredDimension - viewportDimension;
    final isAccepted = super.applyViewportDimension(viewportDimension);
    if (form == null || shrink <= 0) return isAccepted;
    // The largest offset of the last layout, with the sheet now that much shorter.
    final most = math.max(maxScrollExtent + shrink, minScrollExtent);
    final target = form.scrollFor(pixels, shrink: shrink).clamp(minScrollExtent, most);
    if (target == pixels) return isAccepted;
    correctPixels(target);
    // Laid out again with the new offset.
    return false;
  }
}
