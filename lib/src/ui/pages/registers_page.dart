import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/register.dart';
import '../../state/sim_state.dart';

class RegistersPage extends StatefulWidget {
  final SimState state;
  const RegistersPage({super.key, required this.state});

  @override
  State<RegistersPage> createState() => _RegistersPageState();
}

class _RegistersPageState extends State<RegistersPage> {
  late SimState s;
  int _count = 32;

  @override
  void initState() {
    super.initState();
    s = widget.state;
    _count = s.registers.count;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Register count:'),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 100),
                child: TextFormField(
                  initialValue: _count.toString(),
                  keyboardType: TextInputType.number,
                  onChanged: (t) => _count = int.tryParse(t) ?? _count,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => setState(() => s.replaceRegisterMap(RegisterMap(count: _count))),
                child: const Text('Apply'),
              ),
              const Spacer(),
              if (s.role == SimRole.master) ...[
                ElevatedButton(
                  onPressed: () => s.masterRead(0, 4),
                  child: const Text('Master: Read 4@0'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => s.masterWriteSingle(0, 0x1234),
                  child: const Text('Master: Write @0=0x1234'),
                )
              ]
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: s.registers.count,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final r = s.registers[i];
                return _RegisterRow(
                  reg: r,
                  onChanged: (val, mode) => setState(() {
                    r.value = val & 0xFFFF;
                    r.mode = mode;
                    s.markDirty();
                  }),
                  onMetaChanged: (name, desc) => setState(() {
                    r.name = (name?.isEmpty ?? true) ? null : name;
                    r.description = (desc?.isEmpty ?? true) ? null : desc;
                    s.markDirty();
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RegisterRow extends StatefulWidget {
  final Register reg;
  final void Function(int value, RegisterDisplayMode mode) onChanged;
  final void Function(String? name, String? description)? onMetaChanged;
  const _RegisterRow({required this.reg, required this.onChanged, this.onMetaChanged});

  @override
  State<_RegisterRow> createState() => _RegisterRowState();
}

class _RegisterRowState extends State<_RegisterRow> {
  late TextEditingController _ctrl;
  late RegisterDisplayMode _mode;
  late FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _mode = widget.reg.mode;
    _ctrl = TextEditingController(text: formatRegisterValue(widget.reg));
    _focus = FocusNode();
    _focus.addListener(() {
      if (!_focus.hasFocus) {
        _apply(_ctrl.text);
      }
    });
  }

  @override
  void didUpdateWidget(covariant _RegisterRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reg.value != widget.reg.value || oldWidget.reg.mode != widget.reg.mode) {
      _mode = widget.reg.mode;
      _ctrl.text = formatRegisterValue(widget.reg);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nameText = (widget.reg.name ?? '').trim();
    final hasName = nameText.isNotEmpty;
    final hasDesc = (widget.reg.description ?? '').isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(width: 56, child: Text('#${widget.reg.index}')),
              SizedBox(
                width: 160,
                child: InkWell(
                  onTap: () => _editMeta(context),
                  child: Text(
                    hasName ? nameText : '未命名',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: hasName ? Colors.black87 : Colors.grey[500]),
                  ),
                ),
              ),
              if (_mode != RegisterDisplayMode.bit)
                Expanded(child: _buildEditorForMode(context))
              else
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatRegisterValue(widget.reg),
                          style: const TextStyle(fontFamily: 'monospace'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _editBits(context),
                        icon: const Icon(Icons.tune),
                        label: const Text('编辑位'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 8),
              DropdownButton<RegisterDisplayMode>(
                value: _mode,
                items: RegisterDisplayMode.values
                    .map((m) => DropdownMenuItem(value: m, child: Text(_modeLabel(m))))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _mode = v;
                    // 切换展示形式：直接重渲染文本为当前数值的目标格式，不解析旧文本
                    _ctrl.text = formatRegisterValue(
                      Register(index: widget.reg.index, value: widget.reg.value, mode: v),
                    );
                  });
                  // 通知外部仅更新显示模式，不改变值
                  widget.onChanged(widget.reg.value, v);
                },
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: hasName || hasDesc ? '编辑名称/描述' : '添加名称/描述',
                icon: Icon(hasName || hasDesc ? Icons.description : Icons.description_outlined),
                color: (hasName || hasDesc) ? Colors.amber[700] : null,
                onPressed: () => _editMeta(context),
              ),
            ],
          ),
          if (hasDesc) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => _editMeta(context),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: 56, child: Icon(Icons.notes, size: 16, color: Colors.grey)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.reg.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
                    ),
                  ),
                ],
              ),
            )
          ],
        ],
      ),
    );
  }

  void _apply(String text) {
    try {
      final value = parseRegisterValue(text, _mode);
      widget.onChanged(value, _mode);
    } catch (_) {
      // ignore parse error; keep old
    }
  }

  Widget _buildEditorForMode(BuildContext context) {
    switch (_mode) {
      case RegisterDisplayMode.hex:
        return TextField(
          focusNode: _focus,
          controller: _ctrl,
          onSubmitted: _apply,
          onEditingComplete: () => _apply(_ctrl.text),
          inputFormatters: [
            // 允许 0-9 a-f A-F 和 0x 前缀字符
            FilteringTextInputFormatter.allow(RegExp(r'^(0x)?[0-9a-fA-F]*\z|[0-9a-fA-F]+\z')),
          ],
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), hintText: '0xABCD'),
        );
      case RegisterDisplayMode.dec:
        return TextField(
          focusNode: _focus,
          controller: _ctrl,
          onSubmitted: _apply,
          onEditingComplete: () => _apply(_ctrl.text),
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
          ],
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), hintText: '0..65535'),
        );
      case RegisterDisplayMode.ascii:
        return TextField(
          focusNode: _focus,
          controller: _ctrl,
          maxLength: 2,
          onChanged: (t) => _apply(t),
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: const InputDecoration(isDense: true, counterText: '', border: OutlineInputBorder(), hintText: 'AB'),
        );
      case RegisterDisplayMode.bit:
        // handled in build
        return const SizedBox.shrink();
    }
  }

  String _modeLabel(RegisterDisplayMode m) {
    switch (m) {
      case RegisterDisplayMode.hex:
        return 'HEX';
      case RegisterDisplayMode.dec:
        return 'DEC';
      case RegisterDisplayMode.ascii:
        return 'ASCII';
      case RegisterDisplayMode.bit:
        return 'BIT';
    }
  }

  Future<void> _editBits(BuildContext context) async {
    int value = widget.reg.value & 0xFFFF;
    final bits = List<bool>.generate(16, (i) => ((value >> i) & 1) == 1);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('编辑位 (#${widget.reg.index})'),
          content: SizedBox(
            width: 420,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(16, (i) {
                final bit = 15 - i; // 显示从高位到低位
                return FilterChip(
                  selected: bits[bit],
                  label: Text('b$bit'),
                  onSelected: (sel) {
                    setState(() {
                      bits[bit] = sel;
                    });
                  },
                );
              }),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定')),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      int newVal = 0;
      for (int i = 0; i < 16; i++) {
        if (bits[i]) newVal |= (1 << i);
      }
      widget.onChanged(newVal, RegisterDisplayMode.bit);
      _ctrl.text = formatRegisterValue(Register(index: widget.reg.index, value: newVal, mode: RegisterDisplayMode.bit));
      setState(() {});
    }
  }

  Future<void> _editMeta(BuildContext context) async {
    final nameCtrl = TextEditingController(text: widget.reg.name ?? '');
    final descCtrl = TextEditingController(text: widget.reg.description ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('寄存器 #${widget.reg.index} 名称/描述'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: '名称',
                  hintText: '例如：温度、压力...（可留空）',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: '描述',
                  hintText: '更详细的说明（可留空）',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    if (saved == true) {
      widget.onMetaChanged?.call(nameCtrl.text, descCtrl.text);
      setState(() {});
    }
  }
}
