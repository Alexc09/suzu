import 'package:flutter/material.dart';

import '../../data/chords/own_progression.dart';
import 'chord_progressions_page.dart';

/// Opens the page "Chord progressions": all that Suzu knows, and the user's own. Over a sheet too, which is
/// there again after Back.
Future<void> openChordProgressions(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const ChordProgressionsPage()));

/// Opens "New progression", or "Edit progression" for [edited].
Future<void> openOwnProgressionEditor(BuildContext context, {OwnProgression? edited}) async {}
