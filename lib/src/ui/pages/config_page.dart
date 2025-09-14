import 'package:flutter/material.dart';
import 'package:file_saver/file_saver.dart';
// unified file dialogs
import 'package:file_selector/file_selector.dart';
import 'dart:convert';
import 'dart:io' show File, Platform;
import 'dart:typed_data';
import '../../models/serial_config.dart';
import '../../state/sim_state.dart';
import 'widgets/status_badge.dart';

class ConfigPage extends StatefulWidget {
  final SimState state;
  const ConfigPage({super.key, required this.state});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  late SimState s;

  @override
  void initState() {
    super.initState();
    s = widget.state;
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ListView(
        children: [
          Row(
            children: [
              const Icon(Icons.insert_drive_file, size: 18, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.configPath ?? '(未保存)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Chip(
                label: Text(s.dirty ? '未保存' : '已保存'),
                backgroundColor: s.dirty ? Colors.orange[100] : Colors.green[100],
                labelStyle: TextStyle(color: s.dirty ? Colors.orange[900] : Colors.green[900]),
              )
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Role:'),
              const SizedBox(width: 12),
              SegmentedButton<SimRole>(
                segments: const [
                  ButtonSegment(value: SimRole.master, label: Text('Master')),
                  ButtonSegment(value: SimRole.slave, label: Text('Slave')),
                ],
                selected: {s.role},
                onSelectionChanged: (sel) {
                  if (s.running) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('请先停止运行后再切换角色')),
                    );
                    return;
                  }
                  setState(() { s.role = sel.first; s.markDirty(); });
                },
              ),
              const Spacer(),
              StatusBadge(state: s),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: s.running
                    ? null
                    : () async {
                        await s.start();
                        if (mounted) setState(() {});
                      },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: s.running
                    ? () async {
                        await s.stop();
                        if (mounted) setState(() {});
                      }
                    : null,
                icon: const Icon(Icons.stop),
                label: const Text('Stop'),
              )
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _Labeled(child: _PortPicker(s: s, enabled: !s.running)),
              _Labeled(
                label: 'Baud',
                child: DropdownButton<int>(
                  value: s.serial.baudRate,
                  items: const [9600, 19200, 38400, 57600, 115200]
                      .map((b) => DropdownMenuItem(value: b, child: Text('$b')))
                      .toList(),
                  onChanged: !s.running
                      ? (v) => setState(() { s.serial = s.serial.copyWith(baudRate: v ?? 9600); s.markDirty(); })
                      : null,
                ),
              ),
              _Labeled(
                label: 'Data bits',
                child: DropdownButton<int>(
                  value: s.serial.dataBits,
                  items: const [7, 8]
                      .map((b) => DropdownMenuItem(value: b, child: Text('$b')))
                      .toList(),
                  onChanged: !s.running
                      ? (v) => setState(() { s.serial = s.serial.copyWith(dataBits: v ?? 8); s.markDirty(); })
                      : null,
                ),
              ),
              _Labeled(
                label: 'Stop bits',
                child: DropdownButton<int>(
                  value: s.serial.stopBits,
                  items: const [1, 2]
                      .map((b) => DropdownMenuItem(value: b, child: Text('$b')))
                      .toList(),
                  onChanged: !s.running
                      ? (v) => setState(() { s.serial = s.serial.copyWith(stopBits: v ?? 1); s.markDirty(); })
                      : null,
                ),
              ),
              _Labeled(
                label: 'Parity',
                child: DropdownButton<Parity>(
                  value: s.serial.parity,
                  items: Parity.values.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
                  onChanged: !s.running
                      ? (v) => setState(() { s.serial = s.serial.copyWith(parity: v ?? Parity.none); s.markDirty(); })
                      : null,
                ),
              ),
              _Labeled(
                label: 'Unit/Slave ID',
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 80),
                  child: TextFormField(
                    initialValue: s.serial.slaveId.toString(),
                    keyboardType: TextInputType.number,
                    enabled: !s.running,
                    onChanged: (t) { s.serial = s.serial.copyWith(slaveId: int.tryParse(t) ?? s.serial.slaveId); s.markDirty(); },
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  // Always serialize current state to YAML.
                  final yamlText = s.toYaml();
                  final bytes = Uint8List.fromList(utf8.encode(yamlText));
                  final ts = DateTime.now();
                  final name = 'modbus_sim_${ts.year}${_2(ts.month)}${_2(ts.day)}_${_2(ts.hour)}${_2(ts.minute)}';
                  try {
                    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
                      final group = XTypeGroup(label: 'YAML', extensions: ['yaml', 'yml']);
                      final loc = await getSaveLocation(
                        acceptedTypeGroups: [group],
                        suggestedName: '$name.yaml',
                      );
                      if (loc != null) {
                        await File(loc.path).writeAsBytes(bytes);
                        s.setSavedPath(loc.path);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已保存配置文件')),
                          );
                        }
                      }
                    } else {
                      // Mobile fallback
                      final path = await FileSaver.instance.saveAs(
                        name: name,
                        bytes: bytes,
                        ext: 'yaml',
                        mimeType: MimeType.other,
                        customMimeType: 'text/yaml',
                      );
                      if (path != null) s.setSavedPath(path);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已保存配置文件')),
                        );
                      }
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('保存失败: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.save_alt),
                label: const Text('Save As…'),
              ),
              const SizedBox(width: 8),
              if ((s.configPath ?? '').isNotEmpty && (Platform.isWindows || Platform.isLinux || Platform.isMacOS))
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final yamlText = s.toYaml();
                      final bytes = Uint8List.fromList(utf8.encode(yamlText));
                      final path = s.configPath!;
                      await File(path).writeAsBytes(bytes);
                      s.setSavedPath(path);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('已保存: $path')),
                        );
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('保存失败: $e')),
                      );
                    }
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Save'),
                ),
              if ((s.configPath ?? '').isNotEmpty) const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final typeGroup = XTypeGroup(label: 'YAML', extensions: ['yaml', 'yml']);
                    final xfile = await openFile(acceptedTypeGroups: [typeGroup]);
                    if (xfile == null) return;
                    final content = await xfile.readAsString();
                    s.loadYaml(content);
                    s.setLoadedFrom(xfile.path);
                    setState(() {});
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('已加载配置文件')),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('读取 YAML 失败: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.folder_open),
                label: const Text('Open YAML file…'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _2(int n) => n.toString().padLeft(2, '0');

class _PortPicker extends StatefulWidget {
  final SimState s;
  final bool enabled;
  const _PortPicker({required this.s, this.enabled = true});

  @override
  State<_PortPicker> createState() => _PortPickerState();
}

class _PortPickerState extends State<_PortPicker> {
  late String _port;

  @override
  void initState() {
    super.initState();
    _port = widget.s.serial.portName;
  }

  @override
  Widget build(BuildContext context) {
    final ports = widget.s.availablePorts();
    return DropdownButton<String>(
      value: _port,
      items: ports.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
      onChanged: widget.enabled ? (v) {
        if (v == null) return;
        setState(() => _port = v);
        widget.s.serial = widget.s.serial.copyWith(portName: v);
        widget.s.markDirty();
      } : null,
    );
  }
}

class _Labeled extends StatelessWidget {
  final String label;
  final Widget child;
  const _Labeled({this.label = 'Port', required this.child});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        const SizedBox(width: 8),
        child,
      ],
    );
  }
}
