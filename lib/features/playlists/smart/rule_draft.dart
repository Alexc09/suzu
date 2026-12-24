import 'package:flutter/foundation.dart';

import '../../../data/logic/search.dart';
import '../../../data/logic/search_fold.dart';
import '../../../data/smart_playlist_providers.dart';
import 'length_scale.dart';

/// A rule being changed on the rule sheet (design `tonal-rules.js` "the rule sheet"): pure, so
/// the sheet only shows it and passes on taps.
@immutable
class SmartRuleDraft {
  const SmartRuleDraft._(this.rule);

  /// A new rule as the design starts it ([SmartRule.start]), or an existing one to change.
  factory SmartRuleDraft.of(SmartRule rule) => SmartRuleDraft._(rule);

  final SmartRule rule;

  SmartField get field => rule.field;

  /// "between" starts from these when the field had only one number (design: Tempo 100–130,
  /// Year 2015–2020).
  static const Map<SmartField, (int, int)> betweenStart = {
    SmartField.bpm: (100, 130),
    SmartField.year: (2015, 2020),
  };

  SmartRuleDraft withOp(SmartOp op) {
    if (op == SmartOp.between && rule.secondNumber == null) {
      final (from, to) = betweenStart[field] ?? (rule.number ?? 0, rule.number ?? 0);
      return SmartRuleDraft._(
        rule.copyWith(op: op, number: () => rule.number ?? from, secondNumber: () => to),
      );
    }
    return SmartRuleDraft._(rule.copyWith(op: op));
  }

  /// Ticks or unticks [value]; a one-value field (radio) always picks it.
  SmartRuleDraft toggled(String value) {
    if (field.oneValue) return SmartRuleDraft._(rule.copyWith(values: [value]));
    final values = isPicked(value)
        ? [
            for (final v in rule.values)
              if (!isSameSmartValue(field, v, value)) v,
          ]
        : [...rule.values, value];
    return SmartRuleDraft._(rule.copyWith(values: values));
  }

  SmartRuleDraft withNumber(int? number) => SmartRuleDraft._(rule.copyWith(number: () => number));

  SmartRuleDraft withSecondNumber(int? number) =>
      SmartRuleDraft._(rule.copyWith(secondNumber: () => number));

  /// The limits of a Length rule, the lower one first.
  LengthLimits get lengthLimits {
    final (number, second) = (rule.number, rule.secondNumber);
    return switch (rule.op) {
      SmartOp.shorterThan => (shortest: null, longest: number),
      SmartOp.between when number != null && second != null && second < number => (
        shortest: second,
        longest: number,
      ),
      SmartOp.between => (shortest: number, longest: second),
      _ => (shortest: number, longest: null),
    };
  }

  /// The operator follows from which limits there are; without any the rule is not finished.
  SmartRuleDraft withLengthLimits(LengthLimits limits) {
    final (:shortest, :longest) = limits;
    return SmartRuleDraft._(
      SmartRule(
        field: field,
        op: longest == null
            ? SmartOp.longerThan
            : shortest == null
            ? SmartOp.shorterThan
            : SmartOp.between,
        number: shortest ?? longest,
        secondNumber: shortest == null ? null : longest,
      ),
    );
  }

  /// "Any of these" or "All of these". Kept while fewer than two values are picked, so
  /// unticking one and ticking another does not lose the choice.
  SmartRuleDraft withNeedsAll(bool needsAll) => SmartRuleDraft._(rule.copyWith(needsAll: needsAll));

  /// "Any of these / All of these" is shown: "is not" always means none of them.
  bool get showsNeedsAll => field.canNeedAll && !rule.op.isNegative;

  /// One mood needs no choice between any and all.
  bool get canPickNeedsAll => showsNeedsAll && rule.values.length > 1;

  bool isPicked(String value) => rule.values.any((v) => isSameSmartValue(field, v, value));

  /// The rule to save: a "between" typed high to low is put low to high, so it reads "BPM
  /// between 90 and 100", not "between 100 and 90" (design review B04). "All of these" is
  /// dropped where it says nothing.
  SmartRule get finishedRule {
    if (rule.needsAll && !rule.matchesAll) return rule.copyWith(needsAll: false);
    final (from, to) = (rule.number, rule.secondNumber);
    if (rule.op != SmartOp.between || from == null || to == null || from <= to) return rule;
    return rule.copyWith(number: () => to, secondNumber: () => from);
  }

  @override
  bool operator ==(Object other) => other is SmartRuleDraft && other.rule == rule;

  @override
  int get hashCode => rule.hashCode;
}

/// A typed whole number, or null when the field is empty or not a number.
int? parseRuleNumber(String text) {
  final value = num.tryParse(text.trim());
  return value == null || !value.isFinite ? null : value.round();
}

/// How many songs match [others] plus [draft] when it is finished; null while it is not
/// finished ("Pick at least one to see how many songs match").
int? liveMatchCount(SmartRuleDraft draft, List<SmartRule> others, SmartLibrary library) {
  if (!draft.rule.isReady) return null;
  return songIdsMatchingSmartRules([...others, draft.rule], library).length;
}

/// The rows a list field shows (design `listRows`): the values that match [query] (best match
/// first, those found only by one of their `otherNamesOf` last, then most songs, then by name).
/// Picking a value never moves it (the user, 2026-12-14: "the list items should remain in place"); a picked value is always shown, at the end while a
/// search leaves it out. At most [maxShown] values that are not picked; [hiddenCount] says how
/// many more there are.
@immutable
class SmartListRows {
  const SmartListRows({required this.rows, required this.hiddenCount});

  final List<SmartValueCount> rows;
  final int hiddenCount;
}

/// The design's limit on rows before "12 more. Type to find them."
const int smartListMaxShown = 40;

SmartListRows smartListRows({
  required List<SmartValueCount> values,
  required List<String> picked,
  required String query,
  required String Function(String value) labelOf,
  List<String> Function(String value)? otherNamesOf,
  int maxShown = smartListMaxShown,
}) {
  final folded = foldForMatching(query).text;
  const otherNameMatch = 2;
  // A picked value the search leaves out ranks after every match, so it can still be unpicked.
  const pickedOutsideSearch = 3;
  final ranked = <(int, SmartValueCount, String)>[];
  for (final value in values) {
    final label = labelOf(value.value);
    var rank = folded.isEmpty ? 0 : _matchRank(label, folded);
    if (rank < 0 && matchesOtherName(otherNamesOf?.call(value.value) ?? const [], query)) {
      rank = otherNameMatch;
    }
    if (rank >= 0) {
      ranked.add((rank, value, label));
    } else if (picked.contains(value.value)) {
      ranked.add((pickedOutsideSearch, value, label));
    }
  }
  ranked.sort((a, b) {
    final byRank = a.$1.compareTo(b.$1);
    if (byRank != 0) return byRank;
    final byCount = b.$2.songCount.compareTo(a.$2.songCount);
    return byCount != 0 ? byCount : a.$3.toLowerCase().compareTo(b.$3.toLowerCase());
  });
  final rows = <SmartValueCount>[];
  var hiddenCount = 0;
  var unpickedShown = 0;
  for (final (_, value, _) in ranked) {
    if (picked.contains(value.value)) {
      rows.add(value);
    } else if (unpickedShown < maxShown) {
      rows.add(value);
      unpickedShown++;
    } else {
      hiddenCount++;
    }
  }
  return SmartListRows(rows: rows, hiddenCount: hiddenCount);
}

/// 0 when a word of [label] starts with [foldedQuery], 1 when it is inside a word, -1 when not
/// there (the design's `rank`, with the Search tab's folding).
int _matchRank(String label, String foldedQuery) {
  final text = foldForMatching(label).text;
  if (!text.contains(foldedQuery)) {
    return joinedPattern(foldedQuery)?.hasMatch(text) ?? false ? 0 : -1;
  }
  return text.startsWith(foldedQuery) || text.contains(' $foldedQuery') ? 0 : 1;
}
