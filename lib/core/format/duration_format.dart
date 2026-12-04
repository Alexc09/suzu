/// "3:16" for a song length; "1:02:05" from one hour up. Negative values show as 0:00.
String formatSongDuration(Duration duration) {
  final totalSeconds = duration.isNegative ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ Duration.secondsPerHour;
  final minutes = (totalSeconds % Duration.secondsPerHour) ~/ Duration.secondsPerMinute;
  final seconds = (totalSeconds % Duration.secondsPerMinute).toString().padLeft(2, '0');
  if (hours > 0) return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
  return '$minutes:$seconds';
}
