enum MatchResult { win, loss, draw }

extension MatchResultExt on MatchResult {
  String get label {
    switch (this) {
      case MatchResult.win:  return 'Win';
      case MatchResult.loss: return 'Loss';
      case MatchResult.draw: return 'Draw';
    }
  }

  String get value {
    switch (this) {
      case MatchResult.win:  return 'win';
      case MatchResult.loss: return 'loss';
      case MatchResult.draw: return 'draw';
    }
  }
}

class BeyMatch {
  final String? id;
  final String? myComboId;
  final String? opponentComboName;
  final String? opponentBlade;
  final String? opponentRatchet;
  final String? opponentBit;
  final int? myLaunchPower;
  final int? mySpinTimeMs;
  final MatchResult result;
  final DateTime matchDate;
  final String? notes;
  final DateTime? createdAt;

  const BeyMatch({
    this.id,
    this.myComboId,
    this.opponentComboName,
    this.opponentBlade,
    this.opponentRatchet,
    this.opponentBit,
    this.myLaunchPower,
    this.mySpinTimeMs,
    required this.result,
    required this.matchDate,
    this.notes,
    this.createdAt,
  });

  factory BeyMatch.fromJson(Map<String, dynamic> j) {
    final resultStr = j['result'] as String;
    final result = MatchResult.values.firstWhere((r) => r.value == resultStr);
    return BeyMatch(
      id: j['id'] as String?,
      myComboId: j['my_combo_id'] as String?,
      opponentComboName: j['opponent_combo_name'] as String?,
      opponentBlade: j['opponent_blade'] as String?,
      opponentRatchet: j['opponent_ratchet'] as String?,
      opponentBit: j['opponent_bit'] as String?,
      myLaunchPower: j['my_launch_power'] as int?,
      mySpinTimeMs: j['my_spin_time_ms'] as int?,
      result: result,
      matchDate: DateTime.parse(j['match_date'] as String),
      notes: j['notes'] as String?,
      createdAt: j['created_at'] != null
          ? DateTime.parse(j['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toInsertJson(String userId) => {
        'user_id': userId,
        if (myComboId != null) 'my_combo_id': myComboId,
        if (opponentComboName != null) 'opponent_combo_name': opponentComboName,
        if (opponentBlade != null) 'opponent_blade': opponentBlade,
        if (opponentRatchet != null) 'opponent_ratchet': opponentRatchet,
        if (opponentBit != null) 'opponent_bit': opponentBit,
        if (myLaunchPower != null) 'my_launch_power': myLaunchPower,
        if (mySpinTimeMs != null) 'my_spin_time_ms': mySpinTimeMs,
        'result': result.value,
        'match_date': matchDate.toIso8601String().split('T').first,
        if (notes != null) 'notes': notes,
      };

  String get opponentLabel {
    if (opponentBlade != null) {
      return '$opponentBlade / ${opponentRatchet ?? '?'} / ${opponentBit ?? '?'}';
    }
    return opponentComboName ?? 'Unknown';
  }
}
