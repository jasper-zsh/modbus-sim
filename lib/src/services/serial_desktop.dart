import 'dart:async';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart' as flsp;

import '../models/serial_config.dart';
import 'serial.dart';

class DesktopSerialManager implements SerialManager {
  @override
  List<String> listPorts() {
    try {
      return List<String>.from(flsp.SerialPort.availablePorts);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<SerialPort> open(String name, [SerialConfig? config]) async {
    final port = flsp.SerialPort(name);
    if (!port.openReadWrite()) {
      throw StateError('Failed to open serial port: $name');
    }
    // Apply configuration after opening, per libserialport API semantics.
    if (config != null) {
      final cfg = port.config; // existing config object
      cfg.baudRate = config.baudRate;
      cfg.bits = config.dataBits;
      cfg.stopBits = config.stopBits; // 1 or 2
      cfg.parity = switch (config.parity) {
        Parity.odd => flsp.SerialPortParity.odd,
        Parity.even => flsp.SerialPortParity.even,
        _ => flsp.SerialPortParity.none,
      };
      port.config = cfg;
    }
    return _DesktopSerialPort(port);
  }
}

class _DesktopSerialPort implements SerialPort {
  final flsp.SerialPort _port;
  late final flsp.SerialPortReader _reader;
  late final Stream<List<int>> _stream;

  _DesktopSerialPort(this._port) {
    _reader = flsp.SerialPortReader(_port, timeout: 50);
    _stream = _reader.stream.map((Uint8List data) => data.toList()).asBroadcastStream();
  }

  @override
  String get name => _port.name ?? '';

  @override
  Stream<List<int>> get bytes => _stream;

  @override
  Future<void> write(List<int> data) async {
    final u8 = Uint8List.fromList(data);
    _port.write(u8);
  }

  @override
  Future<void> close() async {
    try {
      _reader.close();
    } catch (_) {}
    try {
      _port.close();
    } catch (_) {}
    try {
      _port.dispose();
    } catch (_) {}
  }
}

/// Combines real desktop serial ports with built-in mock ports.
class CombinedSerialManager implements SerialManager {
  final DesktopSerialManager _desktop = DesktopSerialManager();
  final MockSerialManager _mock = MockSerialManager();

  bool get _isDesktop => !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  @override
  List<String> listPorts() {
    final real = _isDesktop ? _desktop.listPorts() : const <String>[];
    // Always include mock endpoints for testing
    return [...real, 'mock://A', 'mock://B'];
  }

  @override
  Future<SerialPort> open(String name, [SerialConfig? config]) {
    if (name.startsWith('mock://')) return _mock.open(name, config);
    if (_isDesktop) return _desktop.open(name, config);
    throw UnsupportedError('Serial not supported on this platform');
  }
}
