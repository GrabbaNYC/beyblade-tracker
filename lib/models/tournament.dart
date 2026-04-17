class Tournament {
  final String id;
  final String name;
  final DateTime? eventDate;
  final String? location;
  final String? sourceUrl;
  final DateTime scrapedAt;

  const Tournament({
    required this.id,
    required this.name,
    this.eventDate,
    this.location,
    this.sourceUrl,
    required this.scrapedAt,
  });

  factory Tournament.fromJson(Map<String, dynamic> j) => Tournament(
        id: j['id'] as String,
        name: j['name'] as String,
        eventDate: j['event_date'] != null
            ? DateTime.parse(j['event_date'] as String)
            : null,
        location: j['location'] as String?,
        sourceUrl: j['source_url'] as String?,
        scrapedAt: DateTime.parse(j['scraped_at'] as String),
      );
}

class TournamentResult {
  final String id;
  final String tournamentId;
  final int? place;
  final String? playerName;
  final String? blade;
  final String? ratchet;
  final String? bit;
  final String? comboLabel;

  const TournamentResult({
    required this.id,
    required this.tournamentId,
    this.place,
    this.playerName,
    this.blade,
    this.ratchet,
    this.bit,
    this.comboLabel,
  });

  factory TournamentResult.fromJson(Map<String, dynamic> j) => TournamentResult(
        id: j['id'] as String,
        tournamentId: j['tournament_id'] as String,
        place: j['place'] as int?,
        playerName: j['player_name'] as String?,
        blade: j['blade'] as String?,
        ratchet: j['ratchet'] as String?,
        bit: j['bit'] as String?,
        comboLabel: j['combo_label'] as String?,
      );

  String get displayCombo {
    if (blade != null) {
      return '$blade / ${ratchet ?? '?'} / ${bit ?? '?'}';
    }
    return comboLabel ?? 'Unknown combo';
  }
}
