import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/combo.dart';
import '../models/launch.dart';
import '../models/match.dart';
import '../models/tournament.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;
  String? get userId => currentUser?.id;

  // ──────────────────────────────────────────────
  // AUTH
  // ──────────────────────────────────────────────

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String username,
  }) {
    return _client.auth.signUp(
      email: email,
      password: password,
      data: {'username': username},
    );
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() => _client.auth.signOut();

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // ──────────────────────────────────────────────
  // COMBOS
  // ──────────────────────────────────────────────

  Future<List<Combo>> getCombos() async {
    final data = await _client
        .from('combos')
        .select()
        .eq('user_id', userId!)
        .order('created_at', ascending: false);
    return data.map<Combo>((j) => Combo.fromJson(j)).toList();
  }

  Future<Combo> createCombo(Combo combo) async {
    final data = await _client
        .from('combos')
        .insert(combo.toInsertJson(userId!))
        .select()
        .single();
    return Combo.fromJson(data);
  }

  Future<void> updateCombo(Combo combo) async {
    await _client
        .from('combos')
        .update(combo.toUpdateJson())
        .eq('id', combo.id!);
  }

  Future<void> deleteCombo(String comboId) async {
    await _client.from('combos').delete().eq('id', comboId);
  }

  Future<List<Map<String, dynamic>>> getComboStats(String comboId) async {
    final data = await _client
        .from('combo_stats')
        .select()
        .eq('combo_id', comboId)
        .eq('user_id', userId!);
    return List<Map<String, dynamic>>.from(data);
  }

  // ──────────────────────────────────────────────
  // SESSIONS
  // ──────────────────────────────────────────────

  Future<String> startSession({String? comboId}) async {
    final data = await _client
        .from('sessions')
        .insert({
          'user_id': userId,
          if (comboId != null) 'combo_id': comboId,
        })
        .select('id')
        .single();
    return data['id'] as String;
  }

  Future<void> endSession(String sessionId) async {
    await _client
        .from('sessions')
        .update({'ended_at': DateTime.now().toIso8601String()})
        .eq('id', sessionId);
  }

  // ──────────────────────────────────────────────
  // LAUNCHES
  // ──────────────────────────────────────────────

  Future<Launch> saveLaunch(Launch launch) async {
    final data = await _client
        .from('launches')
        .insert(launch.toInsertJson(userId!))
        .select()
        .single();
    return Launch.fromJson(data);
  }

  Future<void> updateSpinTime(String launchId, int spinTimeMs) async {
    await _client
        .from('launches')
        .update({'spin_time_ms': spinTimeMs})
        .eq('id', launchId);
  }

  Future<List<Launch>> getLaunches({String? comboId, int limit = 50}) async {
    var query = _client
        .from('launches')
        .select()
        .eq('user_id', userId!)
        .order('launched_at', ascending: false)
        .limit(limit);

    if (comboId != null) {
      query = query.eq('combo_id', comboId);
    }

    final data = await query;
    return data.map<Launch>((j) => Launch.fromJson(j)).toList();
  }

  // ──────────────────────────────────────────────
  // MATCHES
  // ──────────────────────────────────────────────

  Future<BeyMatch> saveMatch(BeyMatch match) async {
    final data = await _client
        .from('matches')
        .insert(match.toInsertJson(userId!))
        .select()
        .single();
    return BeyMatch.fromJson(data);
  }

  Future<List<BeyMatch>> getMatches({String? comboId, int limit = 50}) async {
    var query = _client
        .from('matches')
        .select()
        .eq('user_id', userId!)
        .order('match_date', ascending: false)
        .limit(limit);

    if (comboId != null) {
      query = query.eq('my_combo_id', comboId);
    }

    final data = await query;
    return data.map<BeyMatch>((j) => BeyMatch.fromJson(j)).toList();
  }

  // ──────────────────────────────────────────────
  // META / TOURNAMENTS
  // ──────────────────────────────────────────────

  Future<List<Tournament>> getTournaments({int limit = 20}) async {
    final data = await _client
        .from('tournaments')
        .select()
        .order('event_date', ascending: false)
        .limit(limit);
    return data.map<Tournament>((j) => Tournament.fromJson(j)).toList();
  }

  Future<List<Map<String, dynamic>>> getMetaTier() async {
    final data = await _client
        .from('meta_tier')
        .select()
        .limit(30);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<List<TournamentResult>> getTournamentResults(String tournamentId) async {
    final data = await _client
        .from('tournament_results')
        .select()
        .eq('tournament_id', tournamentId)
        .order('place');
    return data.map<TournamentResult>((j) => TournamentResult.fromJson(j)).toList();
  }
}
