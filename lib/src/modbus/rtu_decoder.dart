import 'dart:async';

import 'frame.dart';

/// Incrementally decodes raw serial bytes into complete Modbus RTU frames.
class RtuDecoder {
  final List<int> _buf = <int>[];
  final StreamController<ModbusRtuFrame> _out = StreamController.broadcast();

  Stream<ModbusRtuFrame> get stream => _out.stream;

  void add(List<int> chunk) {
    if (chunk.isEmpty) return;
    _buf.addAll(chunk);
    _drain();
  }

  void _drain() {
    // Keep extracting frames greedily from the buffer.
    while (true) {
      final frame = _extractOne();
      if (frame == null) break;
      _out.add(frame);
    }
    // Prevent unbounded growth if data is noisy.
    if (_buf.length > 2048) {
      _buf.removeRange(0, _buf.length - 256);
    }
  }

  ModbusRtuFrame? _extractOne() {
    // Try all possible [start, end) windows to find the earliest valid frame.
    for (int start = 0; start <= _buf.length - 4; start++) {
      for (int end = start + 4; end <= _buf.length; end++) {
        final candidate = _buf.sublist(start, end);
        final frame = ModbusRtuFrame.tryParse(candidate);
        if (frame != null) {
          // Discard everything up to end of this frame.
          _buf.removeRange(0, end);
          return frame;
        }
      }
    }
    return null;
  }

  Future<void> close() async {
    await _out.close();
  }
}

