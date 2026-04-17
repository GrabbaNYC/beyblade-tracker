import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/ble_service.dart';
import '../../core/supabase_service.dart';
import '../../models/combo.dart';
import '../../models/launch.dart';
import '../../widgets/launch_power_gauge.dart';

final bleServiceProvider = Provider<BleService>((ref) {
  final service = BleService();
  ref.onDispose(service.dispose);
  return service;
});

final supabaseProvider = Provider<SupabaseService>((_) => SupabaseService());

class LaunchScreen extends ConsumerStatefulWidget {
  const LaunchScreen({super.key});

  @override
  ConsumerState<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends ConsumerState<LaunchScreen> {
  final _supa = SupabaseService();

  List<Combo> _combos = [];
  Combo? _selectedCombo;
  String? _sessionId;

  // BLE state
  BleStatus _bleStatus = BleStatus.disconnected;
  StreamSubscription? _statusSub;
  StreamSubscription? _launchSub;

  // Current launch
  int? _lastPower;
  bool _timerRunning = false;
  int _timerMs = 0;
  Timer? _timer;
  String? _pendingLaunchId; // launch saved, waiting for spin time

  // Session history
  final List<_SessionEntry> _sessionEntries = [];

  @override
  void initState() {
    super.initState();
    _loadCombos();
    final ble = ref.read(bleServiceProvider);
    _statusSub = ble.statusStream.listen((s) => setState(() => _bleStatus = s));
    _launchSub = ble.launchStream.listen(_onLaunch);
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _launchSub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadCombos() async {
    try {
      final combos = await _supa.getCombos();
      setState(() => _combos = combos);
    } catch (_) {}
  }

  Future<void> _toggleBle() async {
    final ble = ref.read(bleServiceProvider);
    if (_bleStatus == BleStatus.disconnected || _bleStatus == BleStatus.error) {
      await ble.startScan();
      // Start a session when connected
      ble.statusStream.firstWhere((s) => s == BleStatus.connected).then((_) async {
        _sessionId = await _supa.startSession(comboId: _selectedCombo?.id);
      });
    } else {
      if (_sessionId != null) await _supa.endSession(_sessionId!);
      await ble.disconnect();
      setState(() { _sessionId = null; });
    }
  }

  Future<void> _onLaunch(LaunchEvent event) async {
    if (_sessionId == null) return;

    setState(() {
      _lastPower = event.power;
      _timerRunning = true;
      _timerMs = 0;
    });

    // Auto-start spin timer
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      if (_timerRunning) setState(() => _timerMs += 10);
    });

    // Save launch immediately (spin_time_ms filled in when user stops timer)
    final launch = Launch(
      sessionId: _sessionId!,
      comboId: _selectedCombo?.id,
      launchPower: event.power,
      launchedAt: event.timestamp,
    );
    final saved = await _supa.saveLaunch(launch);
    setState(() => _pendingLaunchId = saved.id);
  }

  Future<void> _stopTimer() async {
    _timer?.cancel();
    setState(() => _timerRunning = false);

    if (_pendingLaunchId != null) {
      await _supa.updateSpinTime(_pendingLaunchId!, _timerMs);
      setState(() {
        _sessionEntries.insert(0, _SessionEntry(
          power: _lastPower ?? 0,
          spinTimeMs: _timerMs,
        ));
        _pendingLaunchId = null;
      });
    }
  }

  String _formatTime(int ms) {
    final s = ms ~/ 1000;
    final m = ms % 1000 ~/ 10;
    return '${s.toString().padLeft(2, '0')}.${m.toString().padLeft(2, '0')}s';
  }

  String get _bleLabel {
    switch (_bleStatus) {
      case BleStatus.disconnected: return 'Connect BeyBattle Pass';
      case BleStatus.scanning:    return 'Scanning...';
      case BleStatus.connecting:  return 'Connecting...';
      case BleStatus.connected:   return 'Connected — Tap to disconnect';
      case BleStatus.error:       return 'Error — Tap to retry';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isConnected = _bleStatus == BleStatus.connected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Launch'),
        actions: [
          if (_combos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: DropdownButton<Combo>(
                value: _selectedCombo,
                hint: const Text('Select combo', style: TextStyle(fontSize: 13)),
                underline: const SizedBox(),
                dropdownColor: const Color(0xFF161B22),
                items: _combos.map((c) => DropdownMenuItem(
                  value: c,
                  child: Text(c.name, style: const TextStyle(fontSize: 13)),
                )).toList(),
                onChanged: (c) => setState(() => _selectedCombo = c),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // BLE connection bar
          GestureDetector(
            onTap: _toggleBle,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              color: isConnected
                  ? const Color(0xFF00B4D8).withOpacity(0.15)
                  : Colors.white10,
              child: Row(
                children: [
                  Icon(
                    isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
                    size: 18,
                    color: isConnected ? const Color(0xFF00B4D8) : Colors.white54,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _bleLabel,
                    style: TextStyle(
                      fontSize: 13,
                      color: isConnected ? const Color(0xFF00B4D8) : Colors.white54,
                    ),
                  ),
                  if (_bleStatus == BleStatus.scanning || _bleStatus == BleStatus.connecting)
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Main launch area
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Power gauge
                  LaunchPowerGauge(power: _lastPower ?? 0),

                  const SizedBox(height: 32),

                  // Spin timer
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161B22),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Spin Time',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 13,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatTime(_timerMs),
                          style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                            color: _timerRunning
                                ? const Color(0xFF00B4D8)
                                : Colors.white,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_timerRunning)
                          FilledButton.icon(
                            onPressed: _stopTimer,
                            icon: const Icon(Icons.stop),
                            label: const Text('Bey Stopped'),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                            ),
                          )
                        else if (_lastPower != null)
                          Text(
                            'Launch power: $_lastPower',
                            style: const TextStyle(color: Colors.white54, fontSize: 13),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Session history
                  if (_sessionEntries.isNotEmpty) ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'This session',
                        style: TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _sessionEntries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, i) {
                          final e = _sessionEntries[i];
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF161B22),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Launch ${_sessionEntries.length - i}',
                                    style: const TextStyle(color: Colors.white54, fontSize: 13)),
                                Row(
                                  children: [
                                    const Icon(Icons.bolt, size: 16, color: Color(0xFF00B4D8)),
                                    const SizedBox(width: 4),
                                    Text('${e.power}',
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                    const SizedBox(width: 16),
                                    const Icon(Icons.timer, size: 16, color: Color(0xFF00B4D8)),
                                    const SizedBox(width: 4),
                                    Text(_formatTime(e.spinTimeMs),
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ] else
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Connect your BeyBattle Pass\nand launch to start tracking.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white38, height: 1.6),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionEntry {
  final int power;
  final int spinTimeMs;
  _SessionEntry({required this.power, required this.spinTimeMs});
}
