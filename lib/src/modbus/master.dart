import 'dart:async';

import '../services/serial.dart';
import 'frame.dart';
import 'rtu_decoder.dart';

typedef LogFn = void Function(String message);

class ModbusRtuMaster {
  final SerialPort port;
  final int defaultUnitId;
  final LogFn? onLog;
  final RtuDecoder _decoder = RtuDecoder();
  StreamSubscription<List<int>>? _rawSub;

  ModbusRtuMaster({required this.port, this.defaultUnitId = 1, this.onLog});

  void _ensureListening() {
    if (_rawSub != null) return;
    _rawSub = port.bytes.listen((chunk) {
      _decoder.add(chunk);
    });
  }

  Future<List<int>> _requestResponse(ModbusRtuFrame req, {Duration timeout = const Duration(milliseconds: 500)}) async {
    _ensureListening();
    final c = Completer<ModbusRtuFrame>();
    late final StreamSubscription sub;
    sub = _decoder.stream.listen((frame) {
      // Match expected response by function code (normal or exception) and unit id.
      if (frame.unitId != req.unitId) return;
      final fn = req.function;
      if (frame.function == fn || frame.function == (fn | 0x80)) {
        if (!c.isCompleted) c.complete(frame);
      }
    });
    final bytes = req.toBytes();
    onLog?.call('TX: ${_hex(bytes)}');
    await port.write(bytes);
    try {
      final frame = await c.future.timeout(timeout);
      final raw = frame.toBytes();
      onLog?.call('RX: ${_hex(raw)}');
      // Exception response handling
      if ((frame.function & 0x80) != 0 && frame.pdu.isNotEmpty) {
        final baseFn = frame.function & 0x7F;
        final code = frame.pdu[0];
        onLog?.call('EXC: fn=0x${baseFn.toRadixString(16).padLeft(2, '0')} code=0x${code.toRadixString(16).padLeft(2, '0')} ${_exceptionName(code)}');
      }
      return raw;
    } finally {
      await sub.cancel();
    }
  }

  Future<List<int>> readHoldingRegisters({int? unitId, required int address, required int quantity}) async {
    final uid = unitId ?? defaultUnitId;
    final pdu = [address >> 8, address & 0xFF, quantity >> 8, quantity & 0xFF];
    final req = ModbusRtuFrame(unitId: uid, function: ModbusFunction.readHoldingRegisters, pdu: pdu);
    final res = await _requestResponse(req);
    final frame = ModbusRtuFrame.tryParse(res)!;
    if (frame.function != ModbusFunction.readHoldingRegisters) {
      throw Exception('Unexpected function ${frame.function}');
    }
    final byteCount = frame.pdu[0];
    final data = frame.pdu.sublist(1, 1 + byteCount);
    final out = <int>[];
    for (int i = 0; i < data.length; i += 2) {
      out.add((data[i] << 8) | data[i + 1]);
    }
    return out;
  }

  Future<void> writeSingleRegister({int? unitId, required int address, required int value}) async {
    final uid = unitId ?? defaultUnitId;
    final pdu = [address >> 8, address & 0xFF, value >> 8, value & 0xFF];
    final req = ModbusRtuFrame(unitId: uid, function: ModbusFunction.writeSingleRegister, pdu: pdu);
    await _requestResponse(req);
  }
}

String _hex(List<int> data) => data.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

String _exceptionName(int code) {
  switch (code) {
    case 0x01:
      return '(Illegal Function)';
    case 0x02:
      return '(Illegal Data Address)';
    case 0x03:
      return '(Illegal Data Value)';
    case 0x04:
      return '(Slave Device Failure)';
    case 0x05:
      return '(Acknowledge)';
    case 0x06:
      return '(Slave Device Busy)';
    case 0x08:
      return '(Memory Parity Error)';
    case 0x0A:
      return '(Gateway Path Unavailable)';
    case 0x0B:
      return '(Gateway Target Failed To Respond)';
    default:
      return '';
  }
}
