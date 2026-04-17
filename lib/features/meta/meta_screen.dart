import 'package:flutter/material.dart';
import '../../core/supabase_service.dart';
import '../../models/tournament.dart';

class MetaScreen extends StatefulWidget {
  const MetaScreen({super.key});

  @override
  State<MetaScreen> createState() => _MetaScreenState();
}

class _MetaScreenState extends State<MetaScreen>
    with SingleTickerProviderStateMixin {
  final _supa = SupabaseService();
  late TabController _tabs;

  List<Map<String, dynamic>> _tier = [];
  List<Tournament> _tournaments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _supa.getMetaTier(),
      _supa.getTournaments(),
    ]);
    setState(() {
      _tier        = results[0] as List<Map<String, dynamic>>;
      _tournaments = results[1] as List<Tournament>;
      _loading     = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meta'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [Tab(text: 'Top Combos'), Tab(text: 'Tournaments')],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabs,
              children: [_tierTab(), _tournamentsTab()],
            ),
    );
  }

  Widget _tierTab() {
    if (_tier.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No tournament data yet.\nThe scraper will populate this once tournaments are indexed.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, height: 1.6),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tier.length,
      itemBuilder: (context, i) {
        final t = _tier[i];
        final blade   = t['blade']   as String? ?? '?';
        final ratchet = t['ratchet'] as String? ?? '?';
        final bit     = t['bit']     as String? ?? '?';
        final appearances = t['appearances'] as int? ?? 0;
        final avgPlace    = t['avg_place'];
        final bestPlace   = t['best_place'] as int? ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF161B22),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: i < 3
                  ? const Color(0xFF00B4D8).withOpacity(0.4)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              // Rank
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: i < 3
                      ? const Color(0xFF00B4D8).withOpacity(0.2)
                      : Colors.white10,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '#${i + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: i < 3 ? const Color(0xFF00B4D8) : Colors.white54,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(blade,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(
                      '$ratchet / $bit',
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$appearances tournament${appearances == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 12, color: Colors.white38)),
                  Text('Best: #$bestPlace  Avg: $avgPlace',
                      style: const TextStyle(fontSize: 11, color: Colors.white24)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tournamentsTab() {
    if (_tournaments.isEmpty) {
      return const Center(
        child: Text(
          'No tournaments indexed yet.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tournaments.length,
      itemBuilder: (context, i) {
        final t = _tournaments[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(t.name,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
              [
                if (t.location != null) t.location!,
                if (t.eventDate != null)
                  '${t.eventDate!.month}/${t.eventDate!.day}/${t.eventDate!.year}',
              ].join(' · '),
              style: const TextStyle(fontSize: 12, color: Colors.white54),
            ),
            onTap: () => _showTournamentResults(t),
          ),
        );
      },
    );
  }

  Future<void> _showTournamentResults(Tournament t) async {
    final results = await _supa.getTournamentResults(t.id);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(t.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            Expanded(
              child: ListView.builder(
                controller: ctrl,
                itemCount: results.length,
                itemBuilder: (_, i) {
                  final r = results[i];
                  return ListTile(
                    dense: true,
                    leading: r.place != null
                        ? Text('#${r.place}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00B4D8)))
                        : null,
                    title: Text(r.displayCombo),
                    subtitle: r.playerName != null
                        ? Text(r.playerName!,
                            style: const TextStyle(fontSize: 12))
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
