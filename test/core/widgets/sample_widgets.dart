import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/ai_tag_chip.dart';
import 'package:music_player/core/widgets/album_card.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/mix_card.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/section_header.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';

/// Made-up sample data for widget tests and goldens (never the owner's library).
const sampleCover = CoverArt(seedKey: 'song-1', title: 'Morning Light');
const longTitle =
    'A very long song title that keeps going and going (Extended Version) feat. Someone';

final miniPlayerSample = MiniPlayerViewState(
  songKey: 'song-1',
  title: 'Morning Light',
  artist: 'The Example Band',
  isPlaying: false,
  progress: 0.2,
);

/// One builder per shared widget, so every test variant covers all of them.
final Map<String, Widget Function()> sharedWidgetSamples = {
  'song row': () => Column(
    children: [
      SongRow(
        title: 'Morning Light',
        artist: 'The Example Band',
        duration: const Duration(minutes: 3, seconds: 16),
        cover: sampleCover,
        onTap: () {},
        onMore: () {},
      ),
      SongRow(
        title: longTitle,
        artist: null,
        duration: const Duration(minutes: 4, seconds: 2),
        cover: const CoverArt(seedKey: 'song-2', title: longTitle),
        isNowPlaying: true,
        onTap: () {},
        onMore: () {},
      ),
    ],
  ),
  'album card': () => SizedBox(
    width: 184,
    child: AlbumCard(title: 'Night Drive', songCount: 12, cover: sampleCover, onTap: () {}),
  ),
  'mix card': () => MixCard(
    title: 'Energetic · Morning Light, City Rain & more',
    songCount: 80,
    singingCount: 50,
    mood: MixMood.energetic,
    isOnHome: true,
    guess: 'Sounds like J-pop, Trance · mostly Japanese',
    covers: const [
      sampleCover,
      CoverArt(seedKey: 'song-2', title: 'City Rain'),
      CoverArt(seedKey: 'song-3', title: 'Paper Boats'),
    ],
    onTap: () {},
  ),
  'AI tag chips': () => Wrap(
    spacing: 8,
    children: [
      AiTagChip(confidence: AiTagConfidence.sure, styleNames: const ['Pop', 'K-pop'], onTap: () {}),
      AiTagChip(confidence: AiTagConfidence.maybe, styleNames: const ['Pop'], onTap: () {}),
      AiTagChip(confidence: AiTagConfidence.unsure, styleNames: const [], onTap: () {}),
      AiTagChip(confidence: AiTagConfidence.fixedByYou, styleNames: const ['K-pop'], onTap: () {}),
    ],
  ),
  'section headers': () => const Column(
    children: [
      SectionHeader(title: 'Recently played'),
      SmallSectionHeader(
        icon: AppIcons.favorite,
        title: 'Favourites',
        trailing: '8 songs',
        isIconFilled: true,
      ),
    ],
  ),
  'top bar': () => AppTopBar(
    title: 'Library',
    isTitleVisible: true,
    isScrolled: true,
    onBack: () {},
    onStats: () {},
    onSettings: () {},
  ),
  'bottom navigation': () => AppBottomNav(
    items: const [
      AppNavItem(icon: AppIcons.home, label: 'Home'),
      AppNavItem(icon: AppIcons.libraryMusic, label: 'Library'),
      AppNavItem(icon: AppIcons.queueMusic, label: 'Playlists'),
      AppNavItem(icon: AppIcons.search, label: 'Search'),
    ],
    selectedIndex: 0,
    onSelected: (_) {},
  ),
  'mini player': () => Padding(
    padding: const EdgeInsets.all(12),
    child: MiniPlayer(
      state: miniPlayerSample,
      onOpen: () {},
      onPlayPause: () {},
      onSkipNext: () {},
      onSkipPrevious: () {},
    ),
  ),
  'bottom sheet frame': () => const BottomSheetFrame(
    title: 'Song info',
    subtitle: 'What the app heard in this song.',
    child: SizedBox(height: 80),
  ),
  'empty state': () => EmptyState(
    icon: AppIcons.libraryMusic,
    title: 'No music found on this phone',
    message: 'The app looked in Music and Download.',
    actions: [PillButton(label: 'Scan again', icon: AppIcons.refresh, onPressed: () {})],
  ),
  'list skeleton': () => const ListSkeleton(rowCount: 3),
};
