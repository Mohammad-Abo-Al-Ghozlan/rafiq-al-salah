import '../content/domain/content_models.dart';

/// One guided run through the adhkar after a prayer. Immutable.
class DhikrSession {
  const DhikrSession._(this.items, this.counts, this.index);

  /// Resumes at the first item that is not finished.
  factory DhikrSession.resume(List<DhikrItem> items, Map<String, int> saved) {
    final counts = [
      for (final item in items) (saved[item.id] ?? 0).clamp(0, item.repeat),
    ];
    var index = 0;
    while (index < items.length && counts[index] >= items[index].repeat) {
      index++;
    }
    return DhikrSession._(items, counts, index);
  }

  final List<DhikrItem> items;
  final List<int> counts;

  /// Equals `items.length` when everything is done.
  final int index;

  bool get isComplete => index >= items.length;
  bool get canUndo => index > 0 || (counts.isNotEmpty && counts.first > 0);
  DhikrItem get item => items[index];
  int get count => counts[index];

  /// Counts once, and moves on when the item reaches its target.
  DhikrSession tap() {
    if (isComplete) return this;
    final next = count + 1;
    return DhikrSession._(
      items,
      _withCount(index, next),
      next >= item.repeat ? index + 1 : index,
    );
  }

  /// Reverts the last tap, stepping back to the previous item if needed.
  DhikrSession undo() {
    if (!canUndo) return this;
    final target = !isComplete && count > 0 ? index : index - 1;
    return DhikrSession._(
      items,
      _withCount(target, counts[target] - 1),
      target,
    );
  }

  List<int> _withCount(int at, int value) => [
    for (var i = 0; i < counts.length; i++) i == at ? value : counts[i],
  ];
}
