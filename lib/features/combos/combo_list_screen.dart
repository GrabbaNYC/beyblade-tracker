import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/supabase_service.dart';
import '../../models/combo.dart';

class ComboListScreen extends StatefulWidget {
  const ComboListScreen({super.key});

  @override
  State<ComboListScreen> createState() => _ComboListScreenState();
}

class _ComboListScreenState extends State<ComboListScreen> {
  final _supa = SupabaseService();
  List<Combo> _combos = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _combos = await _supa.getCombos();
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Combos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await context.push('/combos/new');
              _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _combos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('No combos yet.',
                          style: TextStyle(color: Colors.white54)),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () async {
                          await context.push('/combos/new');
                          _load();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Combo'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _combos.length,
                  itemBuilder: (context, i) {
                    final combo = _combos[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(combo.name,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(combo.fullLabel,
                            style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        trailing: combo.isPublic
                            ? const Icon(Icons.public, size: 16, color: Color(0xFF00B4D8))
                            : null,
                        onTap: () async {
                          await context.push('/combos/${combo.id}', extra: combo);
                          _load();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
