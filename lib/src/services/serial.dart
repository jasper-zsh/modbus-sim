import 'dart:async';
import '../models/serial_config.dart';

abstract class SerialPort {
  String get name;
  Future<void> write(List<int> data);
  Stream<List<int>> get bytes;
  Future<void> close();
}

abstract class SerialManager {
  List<String> listPorts();
  Future<SerialPort> open(String name, [SerialConfig? config]);
}

/// Simple in-memory mock: two endpoints A<->B share a link.
class MockSerialManager implements SerialManager {
  final _link = _MockLink();

  @override
  Future<SerialPort> open(String name, [SerialConfig? _]) async {
    if (name == 'mock://A') return _MockPort('mock://A', _link.aToB, _link.bToA);
    if (name == 'mock://B') return _MockPort('mock://B', _link.bToA, _link.aToB);
    // Unknown mock port: create an isolated loopback
    final link = _MockLink();
    return _MockPort(name, link.aToB, link.bToA);
  }

  @override
  List<String> listPorts() => const ['mock://A', 'mock://B'];
}

class _MockLink {
  final StreamController<List<int>> aToB = StreamController.broadcast();
  final StreamController<List<int>> bToA = StreamController.broadcast();
}

class _MockPort implements SerialPort {
  final String _name;
  final StreamController<List<int>> _out; // to remote
  final StreamController<List<int>> _in; // from remote

  _MockPort(this._name, this._out, this._in);

  @override
  String get name => _name;

  @override
  Stream<List<int>> get bytes => _in.stream;

  @override
  Future<void> write(List<int> data) async {
    // Simulate slight async delay
    await Future<void>.delayed(const Duration(milliseconds: 1));
    _out.add(List<int>.from(data));
  }

  @override
  Future<void> close() async {
    // no-op for mock
  }
}
