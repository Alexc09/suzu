import 'dart:math';

import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';

const double _megabyte = 1e6;
const double _gigabyte = 1e9;

/// "222 MB", "1.4 GB" (design `sizeOf`: 1 MB at least, one decimal from 1 GB).
String fileSizeWords(AppLocalizations l10n, int bytes) {
  final megabytes = (bytes / _megabyte).round();
  return megabytes >= _gigabyte / _megabyte
      ? l10n.exportGigabytes(NumberFormat('0.0', l10n.localeName).format(bytes / _gigabyte))
      : l10n.exportMegabytes(max(1, megabytes));
}
