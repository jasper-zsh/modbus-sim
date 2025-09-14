enum Parity { none, odd, even }

class SerialConfig {
  final String portName; // e.g., COM3, /dev/ttyUSB0, mock://A
  final int baudRate; // e.g., 9600
  final int dataBits; // 7 or 8
  final int stopBits; // 1 or 2
  final Parity parity;
  final int slaveId; // also used as default unit for master

  const SerialConfig({
    required this.portName,
    this.baudRate = 9600,
    this.dataBits = 8,
    this.stopBits = 1,
    this.parity = Parity.none,
    this.slaveId = 1,
  });

  SerialConfig copyWith({
    String? portName,
    int? baudRate,
    int? dataBits,
    int? stopBits,
    Parity? parity,
    int? slaveId,
  }) => SerialConfig(
        portName: portName ?? this.portName,
        baudRate: baudRate ?? this.baudRate,
        dataBits: dataBits ?? this.dataBits,
        stopBits: stopBits ?? this.stopBits,
        parity: parity ?? this.parity,
        slaveId: slaveId ?? this.slaveId,
      );

  static SerialConfig example() => const SerialConfig(portName: 'mock://A');
}

