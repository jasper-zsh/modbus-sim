import 'dart:async';

import '../models/register.dart';
import '../models/serial_config.dart';
import '../services/persistence.dart';
import '../services/serial.dart';
import '../services/serial_desktop.dart';
import '../modbus/master.dart';
import '../modbus/slave.dart';

enum SimRole { master, slave }

class SimState {
  SimRole role = SimRole.slave;
  SerialConfig serial = SerialConfig.example();
  RegisterMap registers = RegisterMap(count: 32);
  final List<String> logs = <String>[];
  String? configPath; // last opened/saved config file path
  bool dirty = false;
  bool running = false;

  // Runtime
  SerialManager serialManager = CombinedSerialManager();
  SerialPort? _port;
  ModbusRtuMaster? _master;
  ModbusRtuSlave? _slave;
  final StreamController<void> _notify = StreamController.broadcast();

  Stream<void> get changes => _notify.stream;

  void log(String message) {
    final ts = DateTime.now().toIso8601String();
    logs.add('[$ts] $message');
    _notify.add(null);
  }

  void markDirty() {
    dirty = true;
    _notify.add(null);
  }

  void setSavedPath(String path) {
    configPath = path;
    dirty = false;
    log('Config saved: $path');
  }

  void setLoadedFrom(String path) {
    configPath = path;
    dirty = false;
    log('Config loaded: $path');
  }

  Future<void> start() async {
    if (running) {
      log('Already running.');
      return;
    }
    await stop();
    _port = await serialManager.open(serial.portName, serial);
    log('Opened serial: ${serial.portName}');
    if (role == SimRole.slave) {
      _slave = ModbusRtuSlave(
        port: _port!,
        unitId: serial.slaveId,
        registers: registers,
        onLog: log,
      )..start();
      log('Slave started. Unit=${serial.slaveId}');
    } else {
      _master = ModbusRtuMaster(
        port: _port!,
        defaultUnitId: serial.slaveId,
        onLog: log,
      );
      log('Master ready. Default Unit=${serial.slaveId}');
    }
    running = true;
    _notify.add(null);
  }

  Future<void> stop() async {
    await _slave?.dispose();
    _slave = null;
    _master = null;
    if (_port != null) {
      await _port!.close();
      log('Serial closed: ${serial.portName}');
    }
    _port = null;
    if (running) {
      running = false;
      _notify.add(null);
    }
  }

  Future<void> masterRead(int start, int quantity) async {
    final m = _master;
    if (m == null) return log('Master not started');
    final values = await m.readHoldingRegisters(unitId: serial.slaveId, address: start, quantity: quantity);
    log('Read: ${values.map((e) => e.toRadixString(16).padLeft(4, '0')).toList()}');
  }

  Future<void> masterWriteSingle(int address, int value) async {
    final m = _master;
    if (m == null) return log('Master not started');
    await m.writeSingleRegister(unitId: serial.slaveId, address: address, value: value & 0xFFFF);
    log('Wrote single @${address} = ${value & 0xFFFF}');
  }

  // YAML persistence
  String toYaml() => SimulationConfig(
        role: role,
        serial: serial,
        registers: registers,
      ).toYaml();

  void loadYaml(String yamlText) {
    final cfg = SimulationConfig.fromYaml(yamlText);
    role = cfg.role;
    serial = cfg.serial;
    replaceRegisterMap(cfg.registers);
    log('Loaded config from YAML.');
    _notify.add(null);
  }

  List<String> availablePorts() => serialManager.listPorts();

  void replaceRegisterMap(RegisterMap newMap) {
    registers = newMap;
    if (_slave != null) {
      _slave!.registers = registers;
      log('Slave register map updated (${registers.count}).');
    }
    markDirty();
  }

  void dispose() {
    stop();
    _notify.close();
  }
}
