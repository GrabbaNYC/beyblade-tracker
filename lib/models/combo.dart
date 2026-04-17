class Combo {
  final String? id;
  final String name;
  final String blade;
  final String ratchet;
  final String bit;
  final String? notes;
  final bool isPublic;
  final DateTime? createdAt;

  const Combo({
    this.id,
    required this.name,
    required this.blade,
    required this.ratchet,
    required this.bit,
    this.notes,
    this.isPublic = false,
    this.createdAt,
  });

  factory Combo.fromJson(Map<String, dynamic> j) => Combo(
        id: j['id'] as String?,
        name: j['name'] as String,
        blade: j['blade'] as String,
        ratchet: j['ratchet'] as String,
        bit: j['bit'] as String,
        notes: j['notes'] as String?,
        isPublic: j['is_public'] as bool? ?? false,
        createdAt: j['created_at'] != null
            ? DateTime.parse(j['created_at'] as String)
            : null,
      );

  Map<String, dynamic> toInsertJson(String userId) => {
        'user_id': userId,
        'name': name,
        'blade': blade,
        'ratchet': ratchet,
        'bit': bit,
        if (notes != null) 'notes': notes,
        'is_public': isPublic,
      };

  Map<String, dynamic> toUpdateJson() => {
        'name': name,
        'blade': blade,
        'ratchet': ratchet,
        'bit': bit,
        'notes': notes,
        'is_public': isPublic,
        'updated_at': DateTime.now().toIso8601String(),
      };

  Combo copyWith({
    String? id,
    String? name,
    String? blade,
    String? ratchet,
    String? bit,
    String? notes,
    bool? isPublic,
  }) =>
      Combo(
        id: id ?? this.id,
        name: name ?? this.name,
        blade: blade ?? this.blade,
        ratchet: ratchet ?? this.ratchet,
        bit: bit ?? this.bit,
        notes: notes ?? this.notes,
        isPublic: isPublic ?? this.isPublic,
        createdAt: createdAt,
      );

  String get fullLabel => '$blade / $ratchet / $bit';
}
