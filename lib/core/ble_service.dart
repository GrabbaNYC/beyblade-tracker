import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'constants.dart';

enum BleStatus { disconnected, scanning, connecting, connected, error }

class LaunchEvent {
  final int power;
  final DateTime timestamp;
  LaunchEvent({required this.power, required this.timestamp});
}

class BleService {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _writeChar;
  BluetoothCharacteristic? _notifyChar;
  StreamSubscription? _notifySub;

  final _statusController = StreamController<BleStatus>.broadcast();
  final _launchController = StreamController<LaunchEvent>.broadcast();
  final _rawDataController = StreamController<List<int>>.broadcast();

  Stream<BleStatus> get statusStream => _statusController.stream;
  Stream<LaunchEvent> get launchStream => _launchController.stream;
  Stream<List<int>> get rawDataStream => _rawDataController.stream;

  BleStatus _status = BleStatus.disconnected;
  BleStatus get status => _status;

  // Accumulates raw pages from the device during a data fetch
  final List<String> _dataPages = [];
  bool _collectingData = false;
  int _expectedPageCount = 0;

  void _setStatus(BleStatus s) {
    _status = s;
    _statusController.add(s);
  }

  Future<void> startScan() async {
    _setStatus(BleStatus.scanning);
    await FlutterBluePlus.startScan(
      withNames: [BeybleConstants.bleDeviceName],
      timeout: const Duration(seconds: 15),
    );

    FlutterBluePlus.scanResults.listen((results) async {
      for (final r in results) {
        if (r.device.advName == BeybleConstants.bleDeviceName) {
          await FlutterBluePlus.stopScan();
          await _connect(r.device);
          break;
        }
      }
    });
  }

  Future<void> _connect(BluetoothDevice device) async {
    _setStatus(BleStatus.connecting);
    _device = device;

    try {
      await device.connect(timeout: const Duration(seconds: 10));
      await _discoverServices();
      _setStatus(BleStatus.connected);
    } catch (e) {
      _setStatus(BleStatus.error);
    }
  }

  Future<void> _discoverServices() async {
    final services = await _device!.discoverServices();

    // Skip standard services — find first proprietary GATT service
    final target = services.firstWhere(
      (s) => !s.uuid.toString().startsWith('00001') &&
             !s.uuid.toString().startsWith('1800') &&
             !s.uuid.toString().startsWith('1801') &&
             !s.uuid.toString().startsWith('180a'),
      orElse: () => services.last,
    );

    final chars = target.characteristics;
    if (chars.length < 2) return;

    _writeChar = chars[0];  // write commands TO device
    _notifyChar = chars[1]; // notifications FROM device

    // Subscribe to notifications
    await _notifyChar!.setNotifyValue(true);
    _notifySub = _notifyChar!.onValueReceived.listen(_onNotification);
  }

  void _onNotification(List<int> value) {
    _rawDataController.add(value);
    final hex = value.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    if (_collectingData) {
      _handleDataPage(hex);
    } else {
      // Every notification when not in a data-fetch is treated as a launch event
      // The device fires a notify on each launch — parse power from bytes 14-15
      if (hex.length >= 20) {
        final power = _parseLittleEndian(hex, 14, 2);
        if (power > 0) {
          _launchController.add(LaunchEvent(
            power: power,
            timestamp: DateTime.now(),
          ));
        }
      }
    }
  }

  void _handleDataPage(String hex) {
    // Strip 2-char page header, read 4-char chunks
    if (hex.length < 2) return;
    final pageData = hex.substring(2);

    // All-zero page signals end of data
    if (pageData.replaceAll('0', '').isEmpty) {
      _collectingData = false;
      _parseAllLaunches();
      return;
    }

    _dataPages.add(pageData);

    if (_dataPages.length >= _expectedPageCount && _expectedPageCount > 0) {
      _collectingData = false;
      _parseAllLaunches();
    }
  }

  void _parseAllLaunches() {
    // Will be consumed by whoever called fetchLaunchHistory
  }

  // Returns a list of launch power values from device history
  Future<List<LaunchEvent>> fetchLaunchHistory() async {
    if (_writeChar == null) return [];

    _dataPages.clear();
    _collectingData = false;

    // Request header first
    await _writeChar!.write(
      [BeybleConstants.bleHeaderByte],
      withoutResponse: true,
    );
    await Future.delayed(const Duration(milliseconds: 300));

    // Get page count from raw data stream
    final headerCompleter = Completer<String>();
    late StreamSubscription sub;
    sub = _rawDataController.stream.listen((value) {
      final hex = value.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      headerCompleter.complete(hex);
      sub.cancel();
    });

    String headerHex;
    try {
      headerHex = await headerCompleter.future.timeout(const Duration(seconds: 3));
    } catch (_) {
      return [];
    }

    if (headerHex.length >= 48) {
      _expectedPageCount = _parseLittleEndian(headerHex, 44, 2);
    }

    // Now fetch full data
    _dataPages.clear();
    _collectingData = true;

    await _writeChar!.write(
      [BeybleConstants.bleGetDataByte],
      withoutResponse: true,
    );

    // Wait for collection to finish (max 10s)
    for (int i = 0; i < 100; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (!_collectingData) break;
    }
    _collectingData = false;

    // Parse all collected pages
    final launches = <LaunchEvent>[];
    for (final page in _dataPages) {
      for (int i = 0; i + 4 <= page.length; i += 4) {
        final chunk = page.substring(i, i + 4);
        if (chunk == '0000') break;
        final power = _parseLittleEndian(chunk, 0, 2);
        if (power > 0) {
          launches.add(LaunchEvent(
            power: power,
            timestamp: DateTime.now(),
          ));
        }
      }
    }

    return launches;
  }

  Future<void> clearDeviceData() async {
    await _writeChar?.write(
      [BeybleConstants.bleClearDataByte],
      withoutResponse: true,
    );
  }

  Future<void> disconnect() async {
    await _notifySub?.cancel();
    await _device?.disconnect();
    _device = null;
    _writeChar = null;
    _notifyChar = null;
    _setStatus(BleStatus.disconnected);
  }

  int _parseLittleEndian(String hex, int byteOffset, int numBytes) {
    try {
      final charOffset = byteOffset * 2;
      if (charOffset + numBytes * 2 > hex.length) return 0;
      final segment = hex.substring(charOffset, charOffset + numBytes * 2);
      // Reverse bytes for little-endian
      final reversed = List.generate(numBytes, (i) {
        return segment.substring((numBytes - 1 - i) * 2, (numBytes - i) * 2);
      }).join();
      return int.parse(reversed, radix: 16);
    } catch (_) {
      return 0;
    }
  }

  void dispose() {
    _notifySub?.cancel();
    _statusController.close();
    _launchController.close();
    _rawDataController.close();
  }
}
