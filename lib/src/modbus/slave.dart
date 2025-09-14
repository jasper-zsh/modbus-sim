import 'dart:async';

import '../models/register.dart';
import '../services/serial.dart';
import 'frame.dart';
import 'rtu_decoder.dart';

typedef LogFn = void Function(String message);

class ModbusRtuSlave {
  final SerialPort port;
  final int unitId;
  RegisterMap registers;
  final LogFn? onLog;
  final RtuDecoder _decoder = RtuDecoder();
  StreamSubscription<List<int>>? _rawSub;
  StreamSubscription? _frameSub;

  ModbusRtuSlave({required this.port, required this.unitId, required this.registers, this.onLog});

  void start() {
    _rawSub ??= port.bytes.listen((chunk) => _decoder.add(chunk), onError: (e) => onLog?.call('ERR: $e'));
    _frameSub ??= _decoder.stream.listen(_handle);
  }

  void _handle(ModbusRtuFrame req) async {
    if (req.unitId != unitId) return; // not for us

    switch (req.function) {
      case ModbusFunction.readHoldingRegisters:
        if (req.pdu.length < 4) return;
        final addr = (req.pdu[0] << 8) | req.pdu[1];
        final qty = (req.pdu[2] << 8) | req.pdu[3];
        final values = <int>[];
        for (int i = 0; i < qty; i++) {
          final r = registers.items[(addr + i) % registers.count];
          values.add(r.value);
        }
        final data = <int>[];
        for (final v in values) {
          data..add((v >> 8) & 0xFF)..add(v & 0xFF);
        }
        final pdu = [data.length, ...data];
        final res = ModbusRtuFrame(unitId: unitId, function: ModbusFunction.readHoldingRegisters, pdu: pdu).toBytes();
        onLog?.call('RX: ${_hex(req.toBytes())}');
        onLog?.call('TX: ${_hex(res)}');
        await port.write(res);
        break;
      case ModbusFunction.writeSingleRegister:
        if (req.pdu.length < 4) return;
        final addr = (req.pdu[0] << 8) | req.pdu[1];
        final value = (req.pdu[2] << 8) | req.pdu[3];
        registers.set(addr % registers.count, value);
        final echo = ModbusRtuFrame(unitId: unitId, function: ModbusFunction.writeSingleRegister, pdu: req.pdu).toBytes();
        onLog?.call('RX: ${_hex(req.toBytes())}');
        onLog?.call('TX: ${_hex(echo)}');
        await port.write(echo);
        break;
      default:
        // Ignore unsupported functions for now
        break;
    }
  }

  Future<void> dispose() async {
    await _frameSub?.cancel();
    await _rawSub?.cancel();
    await _decoder.close();
  }
}

String _hex(List<int> data) => data.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
