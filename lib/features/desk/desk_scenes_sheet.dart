import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/format/clock_time_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/sheet_message.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/settings/desk_settings_store.dart';
import 'desk_night.dart';
import 'desk_scene.dart';
import 'desk_settings.dart';
import 'desk_stage.dart';
import 'desk_view_model.dart';

/// Opens the sheet "Scenes" over the desk page, dark like the page also while the app is light. A
/// tap on a picture closes it and gives that scene; null when it is closed in another way.
Future<DeskScene?> showDeskScenesSheet(
  BuildContext context, {
  required List<DeskScene> scenes,
  required DeskScene current,
}) async {
  final page = ScaffoldMessenger.of(context);
  final message = SheetMessage();
  final picked = await showAppBottomSheet<DeskScene>(
    context: context,
    size: SheetSize.large,
    isAlwaysDark: true,
    builder: (_) => SheetMessageScope(
      message: message,
      child: DeskScenesSheet(scenes: scenes, current: current),
    ),
  );
  message.moveToPage(page);
  return picked;
}

/// A small picture of every scene with the playing song, and "Dim at night".
class DeskScenesSheet extends StatelessWidget {
  const DeskScenesSheet({super.key, required this.scenes, required this.current});

  final List<DeskScene> scenes;
  final DeskScene current;

  /// Sideways the options stand beside the pictures.
  static const double _optionsWidth = 300;

  /// Below this the pictures beside them would be too small to tell apart.
  static const double _besideFrom = 720;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final isUpright = screen.height > screen.width;
    final pictures = _ScenePictures(scenes: scenes, current: current, isUpright: isUpright);
    return BottomSheetFrame(
      title: AppLocalizations.of(context).deskScenes,
      child: LayoutBuilder(
        builder: (context, room) => !isUpright && room.maxWidth >= _besideFrom
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: pictures),
                  const SizedBox(width: _optionsWidth, child: _Options()),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [pictures, const _Options()],
              ),
      ),
    );
  }
}

/// Three in a row, smaller where they don't fit.
class _ScenePictures extends ConsumerStatefulWidget {
  const _ScenePictures({required this.scenes, required this.current, required this.isUpright});

  final List<DeskScene> scenes;
  final DeskScene current;
  final bool isUpright;

  @override
  ConsumerState<_ScenePictures> createState() => _ScenePicturesState();
}

class _ScenePicturesState extends ConsumerState<_ScenePictures> {
  static const int _columns = 3;
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(20, 8, 20, 4);

  // The song and the time of opening: nothing moves in a small picture.
  late final ValueListenable<DeskProgress> _progress = AlwaysStoppedAnimation(
    ref.read(deskProgressProvider).value,
  );
  late final ValueListenable<DateTime> _clock = AlwaysStoppedAnimation(
    ref.read(clockProvider).now(),
  );

  @override
  Widget build(BuildContext context) {
    final isUpright = widget.isUpright;
    final song = ref.watch(deskSongProvider);
    final data = DeskSceneData(
      title: song.title,
      artist: song.artist,
      coverBytes: song.coverBytes,
      hue: ref.watch(deskCoverHueProvider) ?? tonalDefaultHue,
      progress: _progress,
      clock: _clock,
      // As a scene looks in use, also while the song is paused.
      isPlaying: true,
      isNight: false,
      isMoving: false,
      isUpright: isUpright,
    );
    final designSize = isUpright ? const Size(96, 213) : const Size(160, 72);
    final gap = isUpright ? 22.0 : 18.0;
    const gaps = _columns - 1;
    return Padding(
      padding: _padding,
      child: LayoutBuilder(
        builder: (context, room) {
          final width = math.min(designSize.width, (room.maxWidth - gaps * gap) / _columns);
          return Center(
            child: SizedBox(
              // A hair more, or rounding could send the third picture to the next row.
              width: _columns * width + gaps * gap + 0.01,
              child: Wrap(
                spacing: gap,
                runSpacing: isUpright ? 16 : 14,
                children: [
                  for (final scene in widget.scenes)
                    _ScenePicture(
                      scene: scene,
                      data: data,
                      size: designSize * (width / designSize.width),
                      isPicked: scene.id == widget.current.id,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ScenePicture extends StatelessWidget {
  const _ScenePicture({
    required this.scene,
    required this.data,
    required this.size,
    required this.isPicked,
  });

  final DeskScene scene;
  final DeskSceneData data;
  final Size size;
  final bool isPicked;

  static const BorderRadius _pressRadius = BorderRadius.all(Radius.circular(16));
  static const double _nameGap = 8;
  static const double _nameLineHeight = 1.25;
  static final Color _outline = oklch(1, 0, 0, 0.14);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(data.isUpright ? 14 : 10);
    final pickedColor = oklch(0.85, 0.09, data.hue);
    return SizedBox(
      width: size.width,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: isPicked,
          child: Pressable(
            onTap: () => Navigator.of(context).pop(scene),
            borderRadius: _pressRadius,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: _nameGap,
              children: [
                DecoratedBox(
                  // The design's outline lies outside the picture.
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: isPicked ? pickedColor : _outline,
                        spreadRadius: isPicked ? 3 : 1,
                      ),
                    ],
                  ),
                  child: SizedBox.fromSize(
                    size: size,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: radius,
                          child: DeskStage(scene: scene, data: data, isSmallPicture: true),
                        ),
                        if (isPicked)
                          Positioned(
                            top: _Tick.inset,
                            right: _Tick.inset,
                            child: _Tick(color: pickedColor, hue: data.hue),
                          ),
                      ],
                    ),
                  ),
                ),
                WholeWords(
                  child: Text(
                    scene.name(AppLocalizations.of(context)),
                    textAlign: TextAlign.center,
                    style: context.appText.note.copyWith(
                      color: context.colors.onSurface,
                      fontWeight: FontWeight.w600,
                      height: _nameLineHeight,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.color, required this.hue});

  static const double inset = 6;
  static const double _size = 24;
  static const double _iconSize = 18;

  final Color color;
  final double hue;

  @override
  Widget build(BuildContext context) => Container(
    width: _size,
    height: _size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    child: Icon(AppIcons.check, size: _iconSize, color: oklch(0.18, 0.03, hue)),
  );
}

/// "Dim at night" and the note about the charger.
class _Options extends ConsumerWidget {
  const _Options();

  static const EdgeInsets _notePadding = EdgeInsets.symmetric(horizontal: 24);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Only the hour counts; any day does.
    String clockAt(int hour) => formatClockTime(context, DateTime(2000, 1, 1, hour));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionList(
          bottom: 8,
          children: [
            SettingsSwitchRow(
              icon: AppIcons.bedtime,
              title: l10n.deskDimAtNight,
              subtitle: l10n.deskDimAtNightHint(clockAt(deskDimFromHour), clockAt(deskDimToHour)),
              value: ref.watch(
                deskSettingsProvider.select(
                  (settings) => (settings.value ?? const DeskSettings()).dimsAtNight,
                ),
              ),
              onChanged: (dimsAtNight) => saveOrTell(context, () async {
                await ref.read(deskSettingsProvider.notifier).setDimsAtNight(dimsAtNight);
                return true;
              }),
            ),
            // Here come Android's screen saver and the iPhone's StandBy.
          ],
        ),
        Padding(
          padding: _notePadding,
          child: Text(
            l10n.deskStaysOnNote,
            style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
