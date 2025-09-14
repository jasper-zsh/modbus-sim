enum RegisterDisplayMode { hex, bit, dec, ascii }

class Register {
  final int index;
  int value; // 0..65535
  RegisterDisplayMode mode;
  String? name; // short label
  String? description; // detailed text

  Register({
    required this.index,
    this.value = 0,
    this.mode = RegisterDisplayMode.hex,
    this.name,
    this.description,
  });
}

class RegisterMap {
  final int count;
  final List<Register> _items;

  RegisterMap({required this.count}) : _items = List.generate(count, (i) => Register(index: i));

  Register operator [](int index) => _items[index];
  void set(int index, int value) => _items[index].value = value & 0xFFFF;
  List<Register> get items => _items;

  Map<String, dynamic> toYamlMap() => {
        'count': count,
        'items': _items
            .map((r) => {
                  'index': r.index,
                  'value': r.value,
                  'mode': r.mode.name,
                  if ((r.name ?? '').isNotEmpty) 'name': r.name,
                  if ((r.description ?? '').isNotEmpty) 'description': r.description,
                })
            .toList(),
      };

  static RegisterMap fromYamlMap(Map yaml) {
    final count = (yaml['count'] ?? 0) as int;
    final map = RegisterMap(count: count);
    final items = (yaml['items'] as List?) ?? const [];
    for (final e in items) {
      final m = (e as Map);
      final idx = m['index'] as int;
      final val = m['value'] as int;
      final mode = RegisterDisplayMode.values.firstWhere(
        (d) => d.name == (m['mode'] as String? ?? 'hex'),
        orElse: () => RegisterDisplayMode.hex,
      );
      if (idx >= 0 && idx < map.count) {
        map._items[idx].value = val & 0xFFFF;
        map._items[idx].mode = mode;
        final name = m['name'] as String?;
        final desc = (m['description'] as String?) ?? (m['note'] as String?); // backward compat: note -> description
        map._items[idx].name = name;
        map._items[idx].description = desc;
      }
    }
    return map;
  }
}

String formatRegisterValue(Register r) {
  switch (r.mode) {
    case RegisterDisplayMode.hex:
      return '0x${r.value.toRadixString(16).padLeft(4, '0').toUpperCase()}';
    case RegisterDisplayMode.dec:
      // Treat legacy 'oct' as decimal display.
      return r.value.toString();
    case RegisterDisplayMode.ascii:
      final hi = (r.value >> 8) & 0xFF;
      final lo = r.value & 0xFF;
      final chars = [hi, lo].map((c) => c == 0 ? ' ' : String.fromCharCode(c)).join();
      return chars;
    case RegisterDisplayMode.bit:
      return r.value.toRadixString(2).padLeft(16, '0');
  }
}

int parseRegisterValue(String text, RegisterDisplayMode mode) {
  switch (mode) {
    case RegisterDisplayMode.hex:
      var t = text.trim();
      if (t.toLowerCase().startsWith('0x')) t = t.substring(2);
      return int.parse(t, radix: 16) & 0xFFFF;
    case RegisterDisplayMode.dec:
      // Treat legacy 'oct' as decimal input.
      return int.parse(text.trim(), radix: 10) & 0xFFFF;
    case RegisterDisplayMode.ascii:
      final s = text.padRight(2).substring(0, 2);
      final hi = s.codeUnitAt(0);
      final lo = s.codeUnitAt(1);
      return ((hi & 0xFF) << 8) | (lo & 0xFF);
    case RegisterDisplayMode.bit:
      final bits = text.replaceAll(RegExp(r'[^01]'), '');
      return int.parse(bits, radix: 2) & 0xFFFF;
  }
}
