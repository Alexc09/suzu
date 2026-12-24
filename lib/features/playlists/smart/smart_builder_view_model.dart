import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/smart_playlist_providers.dart';

/// The rule builder page (design `tonal-rules.js` "Rule builder"): the name and rules being
/// edited, Save and Delete. Nothing is saved until Save.
@immutable
class SmartBuilderState {
  const SmartBuilderState({
    this.isLoading = true,
    this.original,
    this.startName = '',
    this.name = '',
    this.rules = const [],
  });

  final bool isLoading;

  /// The saved playlist being edited; null for a new one.
  final SmartPlaylist? original;

  /// The name that the page opened with: the saved one, or the one picked for a new playlist.
  final String startName;
  final String name;
  final List<SmartRule> rules;

  bool get isNew => original == null;

  /// Whether leaving the page would lose something that the user did.
  bool get hasChanges =>
      !isLoading &&
      (name.trim() != startName.trim() || !listEquals(rules, original?.rules ?? const []));

  SmartBuilderState copyWith({
    bool? isLoading,
    SmartPlaylist? original,
    String? startName,
    String? name,
    List<SmartRule>? rules,
  }) => SmartBuilderState(
    isLoading: isLoading ?? this.isLoading,
    original: original ?? this.original,
    startName: startName ?? this.startName,
    name: name ?? this.name,
    rules: rules ?? this.rules,
  );

  @override
  bool operator ==(Object other) =>
      other is SmartBuilderState &&
      other.isLoading == isLoading &&
      other.original == original &&
      other.startName == startName &&
      other.name == name &&
      listEquals(other.rules, rules);

  @override
  int get hashCode => Object.hash(isLoading, original, startName, name, Object.hashAll(rules));
}

/// What Save did, or why it could not.
sealed class SmartSaveResult {
  const SmartSaveResult();
}

/// "Type a name first."
class SmartSaveNeedsName extends SmartSaveResult {
  const SmartSaveNeedsName();
}

/// "You already have a playlist called “X”." ([clashingName] as that playlist is named).
class SmartSaveNameTaken extends SmartSaveResult {
  const SmartSaveNameTaken(this.clashingName);
  final String clashingName;
}

/// "Add at least one rule first".
class SmartSaveNeedsRule extends SmartSaveResult {
  const SmartSaveNeedsRule();
}

/// Saved. [before] is the playlist as it was before an edit (for Undo); null for a new one.
class SmartSaved extends SmartSaveResult {
  const SmartSaved({required this.id, required this.name, this.before});
  final int id;
  final String name;
  final SmartPlaylist? before;
}

class SmartBuilderViewModel extends Notifier<SmartBuilderState> {
  SmartBuilderViewModel(this.playlistId);

  /// The playlist to edit, or null for a new one.
  final int? playlistId;

  SmartPlaylistRepository get _repository => ref.read(smartPlaylistRepositoryProvider);

  @override
  SmartBuilderState build() => const SmartBuilderState();

  /// Loads the playlist, or for a new one picks a free name: [baseName] ("New smart
  /// playlist"), else [numberedName] 2, 3 … [alsoTaken] holds the Favourites list's name.
  Future<void> start({
    required String baseName,
    required String Function(int number) numberedName,
    Iterable<String> alsoTaken = const [],
  }) async {
    final id = playlistId;
    if (id == null) {
      final name = await _repository.suggestName(baseName, numberedName, alsoTaken: alsoTaken);
      if (ref.mounted) state = state.copyWith(isLoading: false, startName: name, name: name);
      return;
    }
    final playlist = await _repository.byId(id);
    if (!ref.mounted) return;
    state = playlist == null
        ? state.copyWith(isLoading: false)
        : SmartBuilderState(
            isLoading: false,
            original: playlist,
            startName: playlist.name,
            name: playlist.name,
            rules: playlist.rules,
          );
  }

  void setName(String name) => state = state.copyWith(name: name);

  /// Puts [rule] at [index], or adds it at the end when [index] is null.
  void putRule(int? index, SmartRule rule) {
    final rules = [...state.rules];
    if (index == null || index >= rules.length) {
      rules.add(rule);
    } else {
      rules[index] = rule;
    }
    state = state.copyWith(rules: rules);
  }

  /// Removes the rule at [index] and returns it (for Undo with [insertRule]).
  SmartRule removeRule(int index) {
    final rules = [...state.rules];
    final removed = rules.removeAt(index);
    state = state.copyWith(rules: rules);
    return removed;
  }

  void insertRule(int index, SmartRule rule) {
    final rules = [...state.rules]..insert(index.clamp(0, state.rules.length), rule);
    state = state.copyWith(rules: rules);
  }

  /// The index of the rule on [field], or null (one rule per field: the Add a rule sheet edits
  /// it instead of adding a second).
  int? ruleIndexOf(SmartField field) {
    final index = state.rules.indexWhere((rule) => rule.field == field);
    return index < 0 ? null : index;
  }

  /// Saves the name and the finished rules. [alsoTaken] holds the Favourites list's name.
  Future<SmartSaveResult> save({Iterable<String> alsoTaken = const []}) async {
    final name = state.name.replaceAll(RegExp(r'\s+'), ' ').trim();
    final original = state.original;
    final check = await _repository.checkName(
      name,
      exceptSmartPlaylistId: original?.id,
      alsoTaken: alsoTaken,
    );
    switch (check.problem) {
      case AnyPlaylistNameProblem.empty:
        return const SmartSaveNeedsName();
      case AnyPlaylistNameProblem.taken:
        return SmartSaveNameTaken(check.clashingName!);
      case null:
        break;
    }
    final rules = [
      for (final rule in state.rules)
        if (rule.isReady) rule,
    ];
    if (rules.isEmpty) return const SmartSaveNeedsRule();
    if (original == null) {
      final id = await _repository.create(name, rules);
      return SmartSaved(id: id, name: name);
    }
    await _repository.update(original.id, name: name, rules: rules);
    return SmartSaved(id: original.id, name: name, before: original);
  }

  /// Deletes the playlist being edited and returns it as it was (for Undo).
  Future<SmartPlaylist?> delete() async {
    final original = state.original;
    return original == null ? null : _repository.delete(original.id);
  }
}

final smartBuilderViewModelProvider = NotifierProvider.autoDispose
    .family<SmartBuilderViewModel, SmartBuilderState, int?>(SmartBuilderViewModel.new);
