class Launch {
  final String? id;
  final String sessionId;
  final String? comboId;
  final int launchPower;
  final int? spinTimeMs;
  final DateTime launchedAt;

  const Launch({
    this.id,
    required this.sessionId,
    this.comboId,
    required this.launchPower,
    this.spinTimeMs,
    required this.launchedAt,
  });

  factory Launch.fromJson(Map<String, dynamic> j) => Launch(
        id: j['id'] as String?,
        sessionId: j['session_id'] as String,
        comboId: j['combo_id'] as String?,
        launchPower: j['launch_power'] as int,
        spinTimeMs: j['spin_time_ms'] as int?,
        launchedAt: DateTime.parse(j['launched_at'] as String),
      );

  Map<String, dynamic> toInsertJson(String userId) => {
        'user_id': userId,
        'session_id': sessionId,
        if (comboId != null) 'combo_id': comboId,
        'launch_power': launchPower,
        if (spinTimeMs != null) 'spin_time_ms': spinTimeMs,
        'launched_at': launchedAt.toIso8601String(),
      };

  Launch copyWith({int? spinTimeMs}) => Launch(
        id: id,
        sessionId: sessionId,
        comboId: comboId,
        launchPower: launchPower,
        spinTimeMs: spinTimeMs ?? this.spinTimeMs,
        launchedAt: launchedAt,
      );

  double? get spinTimeSecs =>
      spinTimeMs != null ? spinTimeMs! / 1000.0 : null;
}
