import 'package:flutter/material.dart';
import '../../../state/sim_state.dart';

class StatusBadge extends StatelessWidget {
  final SimState state;
  const StatusBadge({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final running = state.running;
    final role = state.role == SimRole.master ? 'Master' : 'Slave';
    final text = running ? '$role running @ ${state.serial.portName}' : 'Stopped';
    final color = running ? Colors.green : Colors.grey;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: color[700])),
      ],
    );
  }
}

