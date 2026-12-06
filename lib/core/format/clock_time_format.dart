import 'package:flutter/material.dart';

/// "14:29" or "2:29 PM", as the phone's clock shows times (its 12/24-hour setting and the app
/// language). Every time of day on screen goes through this, so they all match (review R2-F06).
String formatClockTime(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
