import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/sheet_message.dart';
import '../../core/widgets/undo_snackbar.dart';

/// Where the messages of the open sheets go in which the sound is changed, the front one last. A
/// message of the page would lie under them.
final soundSheetsProvider = Provider<List<MessagePlace>>((ref) => []);

/// Round the content of such a sheet, inside its [SheetMessageScope].
class SoundSheet extends ConsumerStatefulWidget {
  const SoundSheet({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SoundSheet> createState() => _SoundSheetState();
}

class _SoundSheetState extends ConsumerState<SoundSheet> {
  late final List<MessagePlace> _sheets = ref.read(soundSheetsProvider);
  late final MessagePlace _place = messagePlaceOf(context);

  @override
  void initState() {
    super.initState();
    _sheets.add(_place);
  }

  @override
  void dispose() {
    _sheets.remove(_place);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
