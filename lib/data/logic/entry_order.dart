/// [current] with the ids that are also in [wanted] in the order of [wanted]. They share out the
/// places they have in [current]; every other id keeps its place. So an id that came since
/// [wanted] was read is not lost, and one that left does not come back.
List<int> withOrder(List<int> current, List<int> wanted) {
  final present = current.toSet();
  final moving = {
    for (final id in wanted)
      if (present.contains(id)) id,
  };
  final next = moving.iterator;
  return [for (final id in current) moving.contains(id) ? (next..moveNext()).current : id];
}
