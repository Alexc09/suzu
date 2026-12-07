import 'package:flutter/material.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';

/// A sheet that shows a "Wrong tag?" view as Song info does, with [context] for what follows a
/// pick. Going back closes the sheet, because there is no Song info under it.
Future<void> showFixView(
  BuildContext context,
  Widget Function(BuildContext context, VoidCallback onClose) view,
) => showAppBottomSheet<void>(
  context: context,
  builder: (sheetContext) => view(context, () => Navigator.of(sheetContext).pop()),
);
