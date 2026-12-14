class FocusSession {
  const FocusSession({
    this.id,
    required this.label,
    required this.durationMinutes,
    required this.completedAt,
    this.treeStage = 4,
  });

  final int? id;
  final String label;
  final int durationMinutes;
  final int completedAt;
  final int treeStage;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(completedAt);

  Map<String, Object?> toRow(int userId) => {
    'user_id': userId,
    'label': label,
    'duration_minutes': durationMinutes,
    'completed_at': completedAt,
    'tree_stage': treeStage,
  };

  factory FocusSession.fromRow(Map<String, Object?> row) => FocusSession(
    id: row['id'] as int?,
    label: row['label']! as String,
    durationMinutes: row['duration_minutes']! as int,
    completedAt: row['completed_at']! as int,
    treeStage: (row['tree_stage'] as int?) ?? 4,
  );
}
