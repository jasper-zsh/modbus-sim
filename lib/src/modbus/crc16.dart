class Crc16Modbus {
  static int compute(List<int> bytes, [int start = 0, int? end]) {
    int crc = 0xFFFF;
    final e = end ?? bytes.length;
    for (int i = start; i < e; i++) {
      crc ^= bytes[i];
      for (int j = 0; j < 8; j++) {
        final lsb = crc & 0x0001;
        crc >>= 1;
        if (lsb != 0) crc ^= 0xA001;
      }
    }
    return crc & 0xFFFF;
  }
}

