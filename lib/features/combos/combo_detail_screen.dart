import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/supabase_service.dart';
import '../../models/combo.dart';
import '../../models/launch.dart';
import '../../models/match.dart';

class ComboDetailScreen extends StatefulWidget {
  final Combo combo;
  const ComboDetailScreen({super.key, required this.combo});

  @override
  State<ComboDetailScreen> createState() => _ComboDetailScreenState();
}

class _ComboDetailScreenState extends State<ComboDetailScreen>
    with SingleTickerProviderStateMixin {
  final _supa = SupabaseService();
  late TabController _tabs;

  List<Launch> _launches = [];
  List<BeyMatch> _matches = [];
  Map<String, dynamic> _stats = {};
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
      _supa.getLaunches(comboId: widget.combo.id),
      _supa.getMatches(comboId: widget.combo.id),
      _supa.getComboStats(widget.combo.id!),
    ]);
    setState(() {
      _launches = results[0] as List<Launch>;
      _matches  = results[1] as List<BeyMatch>;
      final statsList = results[2] as List<Map<String, dynamic>>;
      _stats = statsList.isNotEmpty ? statsList.first : {};
      _loading = false;
    });
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete combo?'),
        content: const Text('This will remove the combo and all associated data.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _supa.deleteCombo(widget.combo.id!);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.combo;
    return Scaffold(
      appBar: AppBar(
        title: Text(c.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await context.push('/combos/${c.id}/edit', extra: c);
              _load();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [Tab(text: 'Stats'), Tab(text: 'History')],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabs,
              children: [_statsTab(), _historyTab()],
            ),
    );
  }

  Widget _statsTab() {
    final wins   = (_stats['wins']   as num?)?.toInt() ?? 0;
    final losses = (_stats['losses'] as num?)?.toInt() ?? 0;
    final draws  = (_stats['draws']  as num?)?.toInt() ?? 0;
    final total  = wins + losses + draws;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Combo parts
        _card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _partRow('Blade',   widget.combo.blade),
            const Divider(height: 20),
            _partRow('Ratchet', widget.combo.ratchet),
            const Divider(height: 20),
            _partRow('Bit',     widget.combo.bit),
          ],
        )),
        const SizedBox(height: 12),
        // Launch stats
        Row(
          children: [
            Expanded(child: _statTile('Launches',
                '${_stats['total_launches'] ?? 0}')),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Avg Power',
                '${_stats['avg_launch_power'] ?? '--'}')),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Best Power',
                '${_stats['max_launch_power'] ?? '--'}')),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _statTile('Avg Spin',
                '${_stats['avg_spin_time_s'] ?? '--'}s')),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Best Spin',
                '${_stats['max_spin_time_s'] ?? '--'}s')),
            const SizedBox(width: 8),
            Expanded(child: _statTile('Matches', '$total')),
          ],
        ),
        if (total > 0) ...[
          const SizedBox(height: 16),
          // Win/loss chart
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Match Results',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SizedBox(
                height: 160,
                child: PieChart(PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: [
                    if (wins > 0) PieChartSectionData(
                      value: wins.toDouble(),
                      title: 'W $wins',
                      color: Colors.green,
                      radius: 55,
                    ),
                    if (losses > 0) PieChartSectionData(
                      value: losses.toDouble(),
                      title: 'L $losses',
                      color: Colors.redAccent,
                      radius: 55,
                    ),
                    if (draws > 0) PieChartSectionData(
                      value: draws.toDouble(),
                      title: 'D $draws',
                      color: Colors.blueGrey,
                      radius: 55,
                    ),
                  ],
                )),
              ),
            ],
          )),
        ],
        // Launch power over time
        if (_launches.length >= 2) ...[
          const SizedBox(height: 12),
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Launch Power Over Time',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SizedBox(
                height: 120,
                child: LineChart(LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: _launches.reversed.toList().asMap().entries.map((e) =>
                          FlSpot(e.key.toDouble(), e.value.launchPower.toDouble())
                      ).toList(),
                      isCurved: true,
                      color: const Color(0xFF00B4D8),
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                )),
              ),
            ],
          )),
        ],
      ],
    );
  }

  Widget _historyTab() {
    if (_launches.isEmpty && _matches.isEmpty) {
      return const Center(
        child: Text('No history yet.', style: TextStyle(color: Colors.white54)),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: 'Launches (${_launches.length})'),
              Tab(text: 'Matches (${_matches.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _launches.length,
                  itemBuilder: (_, i) {
                    final l = _launches[i];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.bolt, color: Color(0xFF00B4D8)),
                      title: Text('Power: ${l.launchPower}'),
                      subtitle: Text(
                        l.spinTimeSecs != null
                            ? 'Spin: ${l.spinTimeSecs!.toStringAsFixed(1)}s'
                            : 'No spin time recorded',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Text(
                        _formatDate(l.launchedAt),
                        style: const TextStyle(fontSize: 11, color: Colors.white38),
                      ),
                    );
                  },
                ),
                ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _matches.length,
                  itemBuilder: (_, i) {
                    final m = _matches[i];
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        m.result == MatchResult.win
                            ? Icons.emoji_events
                            : m.result == MatchResult.loss
                                ? Icons.close
                                : Icons.remove,
                        color: m.result == MatchResult.win
                            ? Colors.amber
                            : m.result == MatchResult.loss
                                ? Colors.redAccent
                                : Colors.blueGrey,
                      ),
                      title: Text(m.result.label),
                      subtitle: Text(
                        'vs ${m.opponentLabel}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Text(
                        _formatDate(m.matchDate),
                        style: const TextStyle(fontSize: 11, color: Colors.white38),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF161B22),
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );

  Widget _partRow(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
    ],
  );

  Widget _statTile(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    decoration: BoxDecoration(
      color: const Color(0xFF161B22),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF00B4D8))),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.white54)),
      ],
    ),
  );

  String _formatDate(DateTime d) =>
      '${d.month}/${d.day}/${d.year}';
}
