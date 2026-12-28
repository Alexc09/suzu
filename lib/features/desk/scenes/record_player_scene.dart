import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../desk_scene.dart';

const recordPlayerScene = DeskScene(id: 'record', name: _name, backdrop: _backdrop, build: _build);

String _name(AppLocalizations l10n) => l10n.deskSceneRecord;

Decoration _backdrop(DeskSceneData data) => const BoxDecoration(color: Colors.black);

Widget _build(BuildContext context, DeskSceneData data) => Center(
  child: Text(data.title, style: const TextStyle(color: Colors.white)),
);
