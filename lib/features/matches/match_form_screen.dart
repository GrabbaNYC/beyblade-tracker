import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/supabase_service.dart';
import '../../models/combo.dart';
import '../../models/match.dart';

class MatchFormScreen extends StatefulWidget {
  const MatchFormScreen({super.key});

  @override
  State<MatchFormScreen> createState() => _MatchFormScreenState();
}

class _MatchFormScreenState extends State<MatchFormScreen> {
  final _supa = SupabaseService();

  List<Combo> _combos = [];
  Combo? _myCombo;
  MatchResult _result = MatchResult.win;

  final _oppBlade   = TextEditingController();
  final _oppRatchet = TextEditingController();
  final _oppBit     = TextEditingController();
  final _notes     = TextEditingController();

  int? _selectedPower;
  int? _selectedSpinMs;

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _supa.getCombos().then((c) => setState(() => _combos = c));
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      final match = BeyMatch(
        myComboId: _myCombo?.id,
        opponentBlade:   _oppBlade.text.trim().isEmpty   ? null : _oppBlade.text.trim(),
        opponentRatchet: _oppRatchet.text.trim().isEmpty ? null : _oppRatchet.text.trim(),
        opponentBit:     _oppBit.text.trim().isEmpty     ? null : _oppBit.text.trim(),
        myLaunchPower: _selectedPower,
        mySpinTimeMs:  _selectedSpinMs,
        result: _result,
        matchDate: DateTime.now(),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      await _supa.saveMatch(match);
      if (mounted) context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log Match')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // My combo
          const Text('My Combo', style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 8),
          DropdownButtonFormField<Combo>(
            value: _myCombo,
            hint: const Text('Select my combo'),
            dropdownColor: const Color(0xFF161B22),
            items: _combos.map((c) => DropdownMenuItem(
              value: c,
              child: Text(c.name),
            )).toList(),
            onChanged: (c) => setState(() => _myCombo = c),
          ),

          const SizedBox(height: 24),

          // Result
          const Text('Result', style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 8),
          SegmentedButton<MatchResult>(
            segments: const [
              ButtonSegment(value: MatchResult.win,  label: Text('Win')),
              ButtonSegment(value: MatchResult.loss, label: Text('Loss')),
              ButtonSegment(value: MatchResult.draw, label: Text('Draw')),
            ],
            selected: {_result},
            onSelectionChanged: (s) => setState(() => _result = s.first),
          ),

          const SizedBox(height: 24),

          // Opponent combo
          const Text("Opponent's Combo",
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 8),
          TextField(controller: _oppBlade,   decoration: const InputDecoration(labelText: 'Blade')),
          const SizedBox(height: 8),
          TextField(controller: _oppRatchet, decoration: const InputDecoration(labelText: 'Ratchet')),
          const SizedBox(height: 8),
          TextField(controller: _oppBit,     decoration: const InputDecoration(labelText: 'Bit')),

          const SizedBox(height: 24),

          // Notes
          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Notes (optional)'),
          ),

          const SizedBox(height: 32),
          FilledButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save Match'),
          ),
        ],
      ),
    );
  }
}
