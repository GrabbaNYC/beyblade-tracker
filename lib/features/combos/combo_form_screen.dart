import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/supabase_service.dart';
import '../../models/combo.dart';

class ComboFormScreen extends StatefulWidget {
  final Combo? combo; // null = new, non-null = edit
  const ComboFormScreen({super.key, this.combo});

  @override
  State<ComboFormScreen> createState() => _ComboFormScreenState();
}

class _ComboFormScreenState extends State<ComboFormScreen> {
  final _supa = SupabaseService();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _blade;
  late final TextEditingController _ratchet;
  late final TextEditingController _bit;
  late final TextEditingController _notes;
  bool _isPublic = false;
  bool _loading = false;

  bool get _isEditing => widget.combo != null;

  @override
  void initState() {
    super.initState();
    final c = widget.combo;
    _name    = TextEditingController(text: c?.name ?? '');
    _blade   = TextEditingController(text: c?.blade ?? '');
    _ratchet = TextEditingController(text: c?.ratchet ?? '');
    _bit     = TextEditingController(text: c?.bit ?? '');
    _notes   = TextEditingController(text: c?.notes ?? '');
    _isPublic = c?.isPublic ?? false;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final combo = Combo(
        id: widget.combo?.id,
        name: _name.text.trim(),
        blade: _blade.text.trim(),
        ratchet: _ratchet.text.trim(),
        bit: _bit.text.trim(),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        isPublic: _isPublic,
      );
      if (_isEditing) {
        await _supa.updateCombo(combo);
      } else {
        await _supa.createCombo(combo);
      }
      if (mounted) context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Combo' : 'New Combo')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _field(_name, 'Combo Name', required: true),
            const SizedBox(height: 16),
            _field(_blade, 'Blade', hint: 'e.g. Dran Sword', required: true),
            const SizedBox(height: 16),
            _field(_ratchet, 'Ratchet', hint: 'e.g. 3-60', required: true),
            const SizedBox(height: 16),
            _field(_bit, 'Bit', hint: 'e.g. Flat', required: true),
            const SizedBox(height: 16),
            _field(_notes, 'Notes', maxLines: 3),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Share publicly'),
              subtitle: const Text(
                'Other users can see this combo in the meta feed',
                style: TextStyle(fontSize: 12, color: Colors.white54),
              ),
              value: _isPublic,
              onChanged: (v) => setState(() => _isPublic = v),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_isEditing ? 'Save Changes' : 'Create Combo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    String? hint,
    bool required = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
      ),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
          : null,
    );
  }
}
