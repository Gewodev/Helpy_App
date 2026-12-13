class WaterLog {
  final int? id;
  final int glasses;
  final int timestamp;

  WaterLog({
    this.id,
    required this.glasses,
    int? timestamp,
  }) : timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() => {
        'id': id,
        'glasses': glasses,
        'timestamp': timestamp,
      };

  factory WaterLog.fromMap(Map<String, dynamic> map) => WaterLog(
        id: map['id'] as int?,
        glasses: map['glasses'] as int,
        timestamp: map['timestamp'] as int,
      );
}
