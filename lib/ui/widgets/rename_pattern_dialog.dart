import 'package:flutter/material.dart';

import '../studio_palette.dart';

class RenamePatternDialog extends StatefulWidget {
  const RenamePatternDialog({super.key, required this.initialName});

  final String initialName;

  @override
  State<RenamePatternDialog> createState() => _RenamePatternDialogState();
}

class _RenamePatternDialogState extends State<RenamePatternDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: StudioPalette.surface,
      title: const Text('Renombrar patrón'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          labelText: 'Nombre',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}
