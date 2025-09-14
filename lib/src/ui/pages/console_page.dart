import 'package:flutter/material.dart';
import '../../state/sim_state.dart';

class ConsolePage extends StatefulWidget {
  final SimState state;
  const ConsolePage({super.key, required this.state});

  @override
  State<ConsolePage> createState() => _ConsolePageState();
}

class _ConsolePageState extends State<ConsolePage> {
  @override
  void initState() {
    super.initState();
    widget.state.changes.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final logs = widget.state.logs.reversed.toList(growable: false);
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Row(
            children: [
              ElevatedButton(
                onPressed: () => setState(() => widget.state.logs.clear()),
                child: const Text('Clear'),
              ),
              const SizedBox(width: 8),
              Text('Total ${logs.length} entries'),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: logs.length,
              itemBuilder: (context, i) {
                final line = logs[i];
                final style = _styleFor(context, line);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                  child: Text(line, style: style, softWrap: true),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _styleFor(BuildContext context, String line) {
  final base = Theme.of(context).textTheme.bodyMedium!;
  Color color = base.color!;
  FontWeight weight = FontWeight.normal;
  // Strip timestamp prefix if present for checks
  final idx = line.indexOf('] ');
  final core = idx >= 0 ? line.substring(idx + 2) : line;
  if (core.startsWith('ERR:')) {
    color = Colors.redAccent;
    weight = FontWeight.w600;
  } else if (core.startsWith('EXC:')) {
    color = Colors.orange;
    weight = FontWeight.w600;
  } else if (core.startsWith('TX:')) {
    color = Colors.blueGrey;
  } else if (core.startsWith('RX:')) {
    color = Colors.teal;
  }
  return base.copyWith(color: color, fontFamily: 'monospace', fontWeight: weight);
}
