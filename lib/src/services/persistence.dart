import 'package:yaml/yaml.dart' as y;

import '../models/register.dart';
import '../models/serial_config.dart';
import '../state/sim_state.dart';

class SimulationConfig {
  final SimRole role;
  final SerialConfig serial;
  final RegisterMap registers;

  SimulationConfig({required this.role, required this.serial, required this.registers});

  String toYaml() {
    final map = {
      'role': role.name,
      'serial': {
        'port': serial.portName,
        'baudRate': serial.baudRate,
        'dataBits': serial.dataBits,
        'stopBits': serial.stopBits,
        'parity': serial.parity.name,
        'slaveId': serial.slaveId,
      },
      'registers': registers.toYamlMap(),
    };
    return _toYamlString(map, indent: 0);
  }

  static SimulationConfig fromYaml(String text) {
    final doc = y.loadYaml(text);
    final m = (doc as Map);
    final roleStr = (m['role'] as String? ?? 'slave');
    final role = roleStr == 'master' ? SimRole.master : SimRole.slave;
    final s = m['serial'] as Map? ?? {};
    final serial = SerialConfig(
      portName: (s['port'] as String? ?? 'mock://A'),
      baudRate: (s['baudRate'] as int? ?? 9600),
      dataBits: (s['dataBits'] as int? ?? 8),
      stopBits: (s['stopBits'] as int? ?? 1),
      parity: _parseParity(s['parity'] as String?),
      slaveId: (s['slaveId'] as int? ?? 1),
    );
    final registers = RegisterMap.fromYamlMap(m['registers'] as Map? ?? {});
    return SimulationConfig(role: role, serial: serial, registers: registers);
  }
}

Parity _parseParity(String? p) => switch ((p ?? 'none').toLowerCase()) {
      'odd' => Parity.odd,
      'even' => Parity.even,
      _ => Parity.none,
    };

// Simple YAML stringifier to avoid extra dependencies
String _toYamlString(Object? value, {int indent = 0}) {
  final i = '  ' * indent;
  if (value == null) return 'null';
  if (value is num || value is bool) return '$value';
  if (value is String) return '"${value.replaceAll('"', '\\"')}"';
  if (value is List) {
    if (value.isEmpty) return '[]';
    final b = StringBuffer();
    for (final v in value) {
      b.writeln('${i}- ${_toYamlString(v, indent: indent + 1).trimLeft()}');
    }
    return b.toString();
  }
  if (value is Map) {
    if (value.isEmpty) return '{}';
    final b = StringBuffer();
    value.forEach((k, v) {
      b.writeln('${i}${k}: ${_needsBlock(v) ? '' : _toYamlString(v, indent: indent)}');
      if (_needsBlock(v)) {
        b.write(_toYamlString(v, indent: indent + 1));
      }
    });
    return b.toString();
  }
  return '"$value"';
}

bool _needsBlock(Object? v) => v is List || v is Map;

