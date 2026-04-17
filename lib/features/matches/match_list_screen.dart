import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/supabase_service.dart';
import '../../models/match.dart';

class MatchListScreen extends StatefulWidget {
  const MatchListScreen({super.key});

  @override
  State<MatchListScreen> createState() => _MatchListScreenState();
}

class _MatchListScreenState extends State<MatchListScreen> {
  final _supa = SupabaseService();
  List<BeyMatch> _matches = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _matches = await _supa.getMatches();
    } finally {
      setState(() => _loading = false);
    }
  }

  Color _resultColor(MatchResult r) {
    switch (r) {
      case MatchResult.win:  return Colors.green;
      case MatchResult.loss: return Colors.redAccent;
      case MatchResult.draw: return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wins   = _matches.where((m) => m.result == MatchResult.win).length;
    final losses = _matches.where((m) => m.result == MatchResult.loss).length;
    final draws  = _matches.where((m) => m.result == MatchResult.draw).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Matches'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await context.push('/matches/new');
              _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_matches.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        _pill('W $wins', Colors.green),
                        const SizedBox(width: 8),
                        _pill('L $losses', Colors.redAccent),
                        const SizedBox(width: 8),
                        _pill('D $draws', Colors.blueGrey),
                      ],
                    ),
                  ),
                Expanded(
                  child: _matches.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('No matches logged.',
                                  style: TextStyle(color: Colors.white54)),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () async {
                                  await context.push('/matches/new');
                                  _load();
                                },
                                icon: const Icon(Icons.add),
                                label: const Text('Log Match'),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _matches.length,
                          itemBuilder: (context, i) {
                            final m = _matches[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: _resultColor(m.result).withOpacity(0.2),
                                  child: Text(
                                    m.result.label[0],
                                    style: TextStyle(
                                      color: _resultColor(m.result),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text('vs ${m.opponentLabel}',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(
                                  [
                                    if (m.myLaunchPower != null) 'Power: ${m.myLaunchPower}',
                                    if (m.mySpinTimeMs != null)
                                      'Spin: ${(m.mySpinTimeMs! / 1000).toStringAsFixed(1)}s',
                                  ].join('  ·  '),
                                  style: const TextStyle(fontSize: 12, color: Colors.white54),
                                ),
                                trailing: Text(
                                  '${m.matchDate.month}/${m.matchDate.day}',
                                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _pill(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.4)),
    ),
    child: Text(label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
  );
}
