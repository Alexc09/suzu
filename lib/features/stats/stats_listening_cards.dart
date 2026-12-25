import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/card_text.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/whole_words.dart';
import 'stats_column_chart.dart';
import 'stats_format.dart';
import 'stats_listening_pictures.dart';
import 'stats_view_model.dart';

/// What one Listening card shows: a chart or a picture, a title above it and a sentence below.
sealed class ListeningCardContent {
  const ListeningCardContent({required this.name, required this.sentence});

  final String name;
  final String sentence;
}

class ChartCardContent extends ListeningCardContent {
  const ChartCardContent({
    required super.name,
    required super.sentence,
    required this.title,
    required this.valuesMs,
    required this.ticks,
    required this.valueNames,
    required this.chartHeight,
    required this.maxColumnWidth,
    this.underTitle,
    this.chartName,
    this.reading,
    this.isInPrimary = false,
  });

  final String title;
  final String? underTitle;
  final List<int> valuesMs;
  final List<ChartTick> ticks;

  /// What each column stands for, for TalkBack.
  final List<String> valueNames;
  final double chartHeight;
  final double maxColumnWidth;

  /// TalkBack's name of a chart that can be read column by column.
  final String? chartName;

  /// The title and the small text while column i is read; null when every column already
  /// carries its time.
  final ({String title, String underTitle}) Function(int i)? reading;

  /// The first card is filled with the primary colour.
  final bool isInPrimary;
}

class PictureCardContent extends ListeningCardContent {
  const PictureCardContent({
    required super.name,
    required super.sentence,
    required this.title,
    required this.builder,
  });

  final String title;
  final Widget Function(Animation<double> entrance) builder;
}

/// The cards for [listening], in the design's order.
List<ListeningCardContent> listeningCards(BuildContext context, StatsListening listening) {
  final topSong = listening.mostPlayed.firstOrNull;
  return [
    _totalCard(context, listening),
    _timeOfDayCard(context, listening),
    _weekdayCard(context, listening),
    if (topSong != null) _topSongCard(context, listening, topSong),
    if (listening.topArtists.isNotEmpty) _topArtistCard(context, listening),
  ];
}

const double _chartHeight = 250;
const double _weekChartHeight = 280;
const double _dayColumnWidth = 24;

int _peakOf(List<int> values) => values.indexOf(values.reduce(math.max));

ChartCardContent _totalCard(BuildContext context, StatsListening listening) {
  final l10n = AppLocalizations.of(context);
  final total = listeningTimeText(l10n, listening.table.totalMs);
  if (listening.isOneWeek) {
    final week = listening.table.lastDays(DateTime.daysPerWeek);
    final locale = Localizations.localeOf(context).toString();
    String dayName(int i) => weekdayName(context, week.dayAt(i).weekday - DateTime.monday);
    return ChartCardContent(
      name: l10n.statsListeningTime,
      isInPrimary: true,
      title: total,
      valuesMs: week.msPerDay,
      ticks: [
        for (var i = 0; i < week.dayCount; i++)
          (
            index: i,
            text: shortWeekdayName(context, week.dayAt(i).weekday - DateTime.monday),
            startsAtColumn: false,
          ),
      ],
      valueNames: [
        for (var i = 0; i < week.dayCount; i++) DateFormat.MMMMEEEEd(locale).format(week.dayAt(i)),
      ],
      chartHeight: _chartHeight,
      maxColumnWidth: _dayColumnWidth,
      chartName: l10n.statsDaysChart,
      reading: (i) => (title: dayName(i), underTitle: listeningTimeText(l10n, week.msPerDay[i])),
      sentence: l10n.statsPerDay(
        listeningTimeText(l10n, (week.totalMs / DateTime.daysPerWeek).round()),
      ),
    );
  }
  final weeks = listening.table.msPerWeek;
  final names = [for (var i = 0; i < weeks.length; i++) l10n.statsWeekAgo(weeks.length - 1 - i)];
  return ChartCardContent(
    name: l10n.statsListeningTime,
    isInPrimary: true,
    title: total,
    valuesMs: weeks,
    ticks: [
      for (final (i, name) in names.indexed)
        (index: i, text: _lastWordOnNewLine(name), startsAtColumn: false),
    ],
    valueNames: names,
    chartHeight: _weekChartHeight,
    maxColumnWidth: 48,
    sentence: l10n.statsTotalWeeks(
      weeks.length,
      l10n.statsBiggestWeek(weeks.length - 1 - _peakOf(weeks)),
    ),
  );
}

String _lastWordOnNewLine(String text) {
  final space = text.lastIndexOf(' ');
  return space < 0 ? text : '${text.substring(0, space)}\n${text.substring(space + 1)}';
}

ChartCardContent _timeOfDayCard(BuildContext context, StatsListening listening) {
  final l10n = AppLocalizations.of(context);
  const tickHours = [0, 6, 12, 18];
  final hours = listening.table.msPerHour;
  final peak = _peakOf(hours);
  return ChartCardContent(
    name: l10n.statsTimeOfDay,
    title: fullHourText(context, peak),
    underTitle: l10n.statsBusiestHour(listeningTimeText(l10n, hours[peak])),
    valuesMs: hours,
    ticks: [
      for (final hour in tickHours)
        (index: hour, text: shortHourText(context, hour), startsAtColumn: true),
    ],
    valueNames: [
      for (var i = 0; i < hours.length; i++)
        l10n.statsHourRange(fullHourText(context, i), fullHourText(context, i + 1)),
    ],
    chartHeight: _chartHeight,
    maxColumnWidth: 12,
    chartName: l10n.statsHoursChart,
    reading: (i) => (
      title: fullHourText(context, i),
      underTitle: l10n.statsUntil(listeningTimeText(l10n, hours[i]), fullHourText(context, i + 1)),
    ),
    sentence: partOfDaySentence(l10n, hours),
  );
}

ChartCardContent _weekdayCard(BuildContext context, StatsListening listening) {
  final l10n = AppLocalizations.of(context);
  const percent = 100;
  final days = listening.table.msPerWeekday;
  final peak = _peakOf(days);
  final total = math.max(1, listening.table.totalMs);
  return ChartCardContent(
    name: l10n.statsDayOfWeek,
    title: weekdayName(context, peak),
    underTitle: l10n.statsInWeeks(
      listeningTimeText(l10n, days[peak]),
      listening.isOneWeek ? 1 : listening.weekCount,
    ),
    valuesMs: days,
    ticks: [
      for (var i = 0; i < days.length; i++)
        (index: i, text: shortWeekdayName(context, i), startsAtColumn: false),
    ],
    valueNames: [for (var i = 0; i < days.length; i++) weekdayName(context, i)],
    chartHeight: _chartHeight,
    maxColumnWidth: _dayColumnWidth,
    chartName: l10n.statsWeekdaysChart,
    reading: (i) => (title: weekdayName(context, i), underTitle: listeningTimeText(l10n, days[i])),
    sentence: l10n.statsWeekdayShare(
      weekdayName(context, peak),
      (days[peak] / total * percent).round(),
    ),
  );
}

PictureCardContent _topSongCard(BuildContext context, StatsListening listening, StatsSong song) {
  final l10n = AppLocalizations.of(context);
  return PictureCardContent(
    name: l10n.statsTopSong,
    title: song.title,
    builder: (_) => TopSongPicture(song: song, queue: listening.mostPlayed),
    sentence: l10n.statsTopSongPlays(song.playCount, listening.weekCount),
  );
}

PictureCardContent _topArtistCard(BuildContext context, StatsListening listening) {
  final l10n = AppLocalizations.of(context);
  final first = listening.topArtists.first;
  final second = listening.topArtists.elementAtOrNull(1);
  final plays = l10n.homePlayCount(first.playCount);
  return PictureCardContent(
    name: l10n.statsTopArtist,
    title: first.artist,
    builder: (entrance) => TopArtistsPicture(listening: listening, entrance: entrance),
    sentence: switch (second) {
      null => l10n.statsTopArtistPlays(plays),
      _ when second.playCount == first.playCount => l10n.statsTopArtistTie(plays, second.artist),
      _ => l10n.statsTopArtistLead(plays, first.playCount - second.playCount, second.artist),
    },
  );
}

/// One card of the row. Its chart plays its entrance once, when the card [isSeen].
class ListeningCard extends ConsumerStatefulWidget {
  const ListeningCard({super.key, required this.content, required this.isSeen});

  final ListeningCardContent content;
  final bool isSeen;

  @override
  ConsumerState<ListeningCard> createState() => _ListeningCardState();
}

class _ListeningCardState extends ConsumerState<ListeningCard> with SingleTickerProviderStateMixin {
  static const EdgeInsets _padding = EdgeInsets.all(24);
  static const double _radius = 32;
  static const double _titleMinHeight = 76;
  static const double _sentenceMinHeight = 48;
  static const double _picturePadding = 14;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: StatsColumnChart.entranceDuration,
  );

  /// The column being read; null until the user picks one.
  int? _readIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playEntrance();
  }

  @override
  void didUpdateWidget(ListeningCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _playEntrance();
  }

  void _playEntrance() {
    if (!widget.isSeen || _entrance.isAnimating || _entrance.isCompleted) return;
    if (AppMotion.isReduced(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final content = widget.content;
    final isInPrimary = content is ChartCardContent && content.isInPrimary;
    final textColor = isInPrimary ? colors.onPrimary : colors.onSurface;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: content.name,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isInPrimary ? colors.primary : colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Text(content.name, style: StatsCardText.name.copyWith(color: textColor)),
              ),
              const SizedBox(height: 8),
              ...switch (content) {
                ChartCardContent() => _chartParts(context, content, textColor),
                PictureCardContent() => [
                  Text(
                    content.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: StatsCardText.pictureTitle.copyWith(color: textColor),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: _picturePadding),
                      child: content.builder(_entrance),
                    ),
                  ),
                ],
              },
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _sentenceMinHeight),
                child: WholeWords(
                  child: Text(
                    content.sentence,
                    style: StatsCardText.sentence.copyWith(color: textColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _chartParts(BuildContext context, ChartCardContent content, Color textColor) {
    final colors = context.colors;
    final readIndex = _readIndex;
    final reading = readIndex == null ? null : content.reading?.call(readIndex);
    final underTitle = reading?.underTitle ?? content.underTitle;
    return [
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _titleMinHeight),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  reading?.title ?? content.title,
                  maxLines: 1,
                  style: StatsCardText.bigNumber.copyWith(color: textColor),
                ),
              ),
              if (underTitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  underTitle,
                  style: StatsCardText.underNumber.copyWith(
                    color: content.isInPrimary ? textColor : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      Expanded(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: content.chartHeight),
            child: _chartSemantics(
              content,
              StatsColumnChart(
                valuesMs: content.valuesMs,
                ticks: content.ticks,
                timeText: (ms) => listeningTimeText(AppLocalizations.of(context), ms),
                maxColumnWidth: content.maxColumnWidth,
                hasGrid: content.reading != null,
                colors: _chartColors(context, isInPrimary: content.isInPrimary),
                entrance: _entrance,
                readIndex: readIndex,
                onRead: content.reading == null ? null : _read,
              ),
            ),
          ),
        ),
      ),
    ];
  }

  void _read(int index) => setState(() => _readIndex = index);

  /// TalkBack reads a chart column by column (swipe up or down), or all of it at once when every
  /// column carries its time.
  Widget _chartSemantics(ChartCardContent content, Widget chart) {
    final l10n = AppLocalizations.of(context);
    String valueOf(int i) =>
        l10n.statsChartValue(content.valueNames[i], listeningTimeText(l10n, content.valuesMs[i]));
    final last = content.valuesMs.length - 1;
    if (content.reading == null) {
      return Semantics(
        container: true,
        label: [for (var i = 0; i <= last; i++) valueOf(i)].join('\n'),
        child: chart,
      );
    }
    final current = _readIndex ?? _peakOf(content.valuesMs);
    return Semantics(
      container: true,
      slider: true,
      label: content.chartName,
      value: valueOf(current),
      increasedValue: current < last ? valueOf(current + 1) : null,
      decreasedValue: current > 0 ? valueOf(current - 1) : null,
      onIncrease: current < last ? () => _read(current + 1) : null,
      onDecrease: current > 0 ? () => _read(current - 1) : null,
      child: chart,
    );
  }
}

/// `--tm` and `--tp`: a normal column is at least 3:1 on the card, the tallest is stronger.
ColumnChartColors _chartColors(BuildContext context, {required bool isInPrimary}) {
  final colors = context.colors;
  final isDark = colors.brightness == Brightness.dark;
  if (isInPrimary) {
    return ColumnChartColors(
      column: mixOklch(colors.onPrimary, colors.primary, 0.72),
      strongColumn: colors.onPrimary,
      label: colors.onPrimary,
      strongLabel: colors.onPrimary,
      line: colors.onPrimary.withValues(alpha: 0.45),
    );
  }
  return ColumnChartColors(
    column: mixOklch(colors.primary, colors.surfaceContainer, isDark ? 0.70 : 0.80),
    strongColumn: mixOklch(colors.primary, colors.onSurface, isDark ? 0.84 : 0.58),
    label: colors.onSurfaceVariant,
    strongLabel: colors.onSurface,
    line: colors.outlineVariant,
  );
}
