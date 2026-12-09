import 'package:flutter/material.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/sheet_message.dart';

/// A sheet that shows a "Wrong tag?" view as Song info does, with [context] for what follows a
/// pick. Going back closes the sheet, because there is no Song info under it.
Future<void> showFixView(
  BuildContext context,
  Widget Function(BuildContext context, VoidCallback onClose) view,
) => showAppBottomSheet<void>(
  context: context,
  builder: (sheetContext) => view(context, () => Navigator.of(sheetContext).pop()),
);

/// Shown in place of Song info by [showFixViewInSongInfo] once the fix view goes back.
const fakeSongInfoText = 'Made-up Song info';

/// As Song info does it: the view takes the sheet's place, a pick goes back to [fakeSongInfoText]
/// in the same open sheet, and the sheet's context (with its [SheetMessageScope]) runs what
/// follows the pick. Closing the sheet moves a message still showing to the page.
Future<void> showFixViewInSongInfo(
  BuildContext context,
  Widget Function(BuildContext sheetContext, VoidCallback onClose) view,
) async {
  final page = ScaffoldMessenger.of(context);
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => SheetMessageScope(
      message: message,
      child: _FakeSongInfo(view: view),
    ),
  );
  message.moveToPage(page);
}

class _FakeSongInfo extends StatefulWidget {
  const _FakeSongInfo({required this.view});

  final Widget Function(BuildContext sheetContext, VoidCallback onClose) view;

  @override
  State<_FakeSongInfo> createState() => _FakeSongInfoState();
}

class _FakeSongInfoState extends State<_FakeSongInfo> {
  bool _isFixViewShown = true;

  @override
  Widget build(BuildContext context) => _isFixViewShown
      ? widget.view(context, () => setState(() => _isFixViewShown = false))
      : const SizedBox(height: 200, child: Center(child: Text(fakeSongInfoText)));
}
