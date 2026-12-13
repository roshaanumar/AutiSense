class EmotionSessionLog {
  final DateTime _start = DateTime.now();
  final List<Map<String, dynamic>> _changes = [];
  final Map<String, int> _counts = {};
  String? _lastLabel;
  int _frames = 0;

  // Call once per processed frame. Frames themselves are not stored.
  void recordFrame(String label) {
    _frames++;
    _counts[label] = (_counts[label] ?? 0) + 1;
    if (label != _lastLabel) {
      _changes.add({
        'secondsIn': DateTime.now().difference(_start).inMilliseconds / 1000,
        'label': label,
      });
      _lastLabel = label;
    }
  }

  Map<String, dynamic> summary() {
    final seconds = DateTime.now().difference(_start).inMilliseconds / 1000;
    return {
      'durationSeconds': seconds,
      'frames': _frames,
      'fps': seconds > 0 ? _frames / seconds : 0,
      'labelCounts': _counts,
      'labelChanges': _changes,
    };
  }
}