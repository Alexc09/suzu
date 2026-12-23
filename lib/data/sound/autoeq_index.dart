import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../logic/text_fold.dart';

/// How a headphone model is worn (AutoEq's results folders).
enum AutoEqFit { overEar, inEar, earbud }

/// One headphone model's correction from the bundled AutoEq database
/// (`assets/autoeq/autoeq.json`, built by `tool/autoeq/`).
@immutable
class AutoEqModel {
  const AutoEqModel({
    required this.id,
    required this.name,
    required this.source,
    required this.fit,
    required this.filters,
  });

  final String id;

  /// The model's name, as AutoEq writes it ("Sennheiser HD 600").
  final String name;

  /// Who measured it, as AutoEq names the source ("oratory1990", "crinacle (711)").
  final String source;
  final AutoEqFit fit;
  final List<EqFilter> filters;
}

/// The whole database with each model's search text folded once.
class AutoEqIndex {
  AutoEqIndex(List<AutoEqModel> models)
    : models = List.unmodifiable(models),
      _byId = {for (final model in models) model.id: model},
      _folded = [for (final model in models) foldForSearch('${model.name} ${model.source}')];

  static const String assetPath = 'assets/autoeq/autoeq.json';

  final List<AutoEqModel> models;
  final Map<String, AutoEqModel> _byId;
  final List<String> _folded;

  AutoEqModel? byId(String id) => _byId[id];

  /// The models in [ids] that exist, in that order ("Popular models").
  List<AutoEqModel> byIds(List<String> ids) => [for (final id in ids) ?_byId[id]];

  /// Models whose name and source contain every word of [query], accents and case ignored. Spaces
  /// and hyphens inside a model's name may be left out: "hd600", "wh1000xm4".
  /// Models whose words all start a word come first, then by name, then by source.
  List<AutoEqModel> search(String query) {
    final words = foldForSearch(
      query,
    ).split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final joined = [for (final word in words) _joinedPattern(word)];
    final wordStartHits = <AutoEqModel>[];
    final insideHits = <AutoEqModel>[];
    for (final (index, folded) in _folded.indexed) {
      var isHit = true;
      var atWordStarts = true;
      for (final (at, word) in words.indexed) {
        if (_startsAWord(folded, word) || (joined[at]?.hasMatch(folded) ?? false)) continue;
        atWordStarts = false;
        isHit = folded.contains(word);
        if (!isHit) break;
      }
      if (!isHit) continue;
      (atWordStarts ? wordStartHits : insideHits).add(models[index]);
    }
    int byNameThenSource(AutoEqModel a, AutoEqModel b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.source.compareTo(b.source);
    }

    return [...wordStartHits..sort(byNameThenSource), ...insideHits..sort(byNameThenSource)];
  }

  /// [word] from the start of a word on, with spaces and signs between its letters and digits or
  /// without. Null for a word of only letters or only digits: "hd" and "600" are words themselves,
  /// and "one" is not "on ear".
  static RegExp? _joinedPattern(String word) {
    final signs = RegExp(r'[^\p{L}\p{N}]', unicode: true);
    final plain = word.replaceAll(signs, '');
    final hasBoth =
        plain.contains(RegExp(r'\p{L}', unicode: true)) &&
        plain.contains(RegExp(r'\p{N}', unicode: true));
    if (!hasBoth) return null;
    return RegExp(
      r'(?<![\p{L}\p{N}])' + plain.runes.map(String.fromCharCode).join(r'[^\p{L}\p{N}]*'),
      unicode: true,
    );
  }

  static bool _startsAWord(String folded, String word) {
    for (var at = folded.indexOf(word); at >= 0; at = folded.indexOf(word, at + 1)) {
      if (at == 0 || folded[at - 1] == ' ' || folded[at - 1] == '(') return true;
    }
    return false;
  }

  /// Parses the database file. Throws [FormatException] when it is not one; a single bad model
  /// is skipped, so one odd entry never hides the rest.
  static AutoEqIndex parse(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, Object?> || decoded['models'] is! List) {
      throw const FormatException('AutoEq file has no "models" list');
    }
    return AutoEqIndex([for (final raw in decoded['models']! as List) ?_modelOf(raw)]);
  }

  static AutoEqModel? _modelOf(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final (id, name, source, kind, rawFilters) = (
      raw['id'],
      raw['name'],
      raw['src'],
      raw['kind'],
      raw['f'],
    );
    if (id is! String || name is! String || source is! String || rawFilters is! List) {
      return null;
    }
    final fit = switch (kind) {
      'Over-ear' => AutoEqFit.overEar,
      'In-ear' => AutoEqFit.inEar,
      'Earbud' => AutoEqFit.earbud,
      _ => null,
    };
    final filters = [for (final filter in rawFilters) ?_filterOf(filter)];
    if (fit == null || filters.length != rawFilters.length) return null;
    return AutoEqModel(
      id: id,
      name: name,
      source: source,
      fit: fit,
      filters: List.unmodifiable(filters),
    );
  }

  static EqFilter? _filterOf(Object? raw) {
    if (raw is! List || raw.length != 4 || !raw.skip(1).every((n) => n is num)) return null;
    final type = switch (raw[0]) {
      'LSC' => EqFilterType.lowShelf,
      'PK' => EqFilterType.peak,
      'HSC' => EqFilterType.highShelf,
      _ => null,
    };
    final q = (raw[3] as num).toDouble();
    if (type == null || q <= 0) return null;
    return EqFilter(
      type: type,
      frequencyHz: (raw[1] as num).toDouble(),
      gainDb: (raw[2] as num).toDouble(),
      q: q,
    );
  }
}
