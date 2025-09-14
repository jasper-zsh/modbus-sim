import 'crc16.dart';

class ModbusFunction {
  static const int readHoldingRegisters = 0x03;
  static const int writeSingleRegister = 0x06;
  static const int writeMultipleRegisters = 0x10;
}

class ModbusRtuFrame {
  final int unitId;
  final int function;
  final List<int> pdu; // function-specific bytes

  ModbusRtuFrame({required this.unitId, required this.function, required this.pdu});

  List<int> toBytes() {
    final bytes = <int>[unitId & 0xFF, function & 0xFF, ...pdu];
    final crc = Crc16Modbus.compute(bytes);
    bytes.add(crc & 0xFF);
    bytes.add((crc >> 8) & 0xFF);
    return bytes;
  }

  static ModbusRtuFrame? tryParse(List<int> bytes) {
    if (bytes.length < 4) return null; // addr + func + CRC16
    final payloadLen = bytes.length - 2;
    final computedCrc = Crc16Modbus.compute(bytes, 0, payloadLen);
    final givenCrc = bytes[payloadLen] | (bytes[payloadLen + 1] << 8);
    if ((computedCrc & 0xFFFF) != (givenCrc & 0xFFFF)) return null;
    final unitId = bytes[0];
    final func = bytes[1];
    final pdu = bytes.sublist(2, payloadLen);
    return ModbusRtuFrame(unitId: unitId, function: func, pdu: pdu);
  }
}

