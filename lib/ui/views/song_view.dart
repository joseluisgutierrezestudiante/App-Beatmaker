import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../studio_palette.dart';
import '../widgets/rename_pattern_dialog.dart';
import '../widgets/studio_card.dart';

class SongView extends StatelessWidget {
  const SongView({super.key, required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return StudioCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SONG / LOOP',
                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
              ),
              const SizedBox(height: 12),
              _PatternBar(controller: controller),
            ],
          ),
        );
      },
    );
  }
}

class _PatternBar extends StatelessWidget {
  const _PatternBar({required this.controller});

  final StudioController controller;

  Future<void> _showPatternMenu(BuildContext context, int index) async {
    final set = controller.patternSet;
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: StudioPalette.surface,
        title: Text(set.slots[index].name),
        content: Text(
          '${index + 1} de ${set.slots.length} patrones',
          style: const TextStyle(fontSize: 12, color: StudioPalette.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('rename'),
            child: const Text('Renombrar'),
          ),
          TextButton(
            onPressed: set.slots.length <= 1
                ? null
                : () => Navigator.of(dialogContext).pop('delete'),
            child: const Text('Borrar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );

    if (action == null || !context.mounted) return;
    if (action == 'rename') {
      await _renamePattern(context, index);
    }
    if (action == 'delete' && context.mounted) {
      _deletePattern(context, index);
    }
  }

  Future<void> _renamePattern(BuildContext context, int index) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => RenamePatternDialog(
        initialName: controller.patternSet.slots[index].name,
      ),
    );

    if (name == null || !context.mounted) return;
    controller.renamePattern(index, name);
  }

  void _deletePattern(BuildContext context, int index) {
    if (!controller.deletePattern(index)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe quedar al menos un patrón.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final set = controller.patternSet;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              'BANCO DE PATRONES',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 1,
                color: StudioPalette.textMuted,
              ),
            ),
            const Spacer(),
            const Text(
              'Canción',
              style: TextStyle(fontSize: 11, color: StudioPalette.textMuted),
            ),
            Switch(
              key: const Key('song-mode-switch'),
              value: set.songMode,
              onChanged: controller.toggleSongMode,
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var index = 0; index < set.slots.length; index++) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => controller.selectPattern(index),
                    onLongPress: () => _showPatternMenu(context, index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: index == set.current
                            ? StudioPalette.accent.withValues(alpha: 0.16)
                            : StudioPalette.surfaceRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: index == set.current
                              ? StudioPalette.accent
                              : StudioPalette.border,
                        ),
                      ),
                      child: Text(
                        '${index + 1}. ${set.slots[index].name}',
                        style: TextStyle(
                          fontSize: 11,
                          color: index == set.current
                              ? StudioPalette.textPrimary
                              : StudioPalette.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              IconButton(
                tooltip: 'Añadir patrón',
                visualDensity: VisualDensity.compact,
                onPressed: controller.addPattern,
                icon: const Icon(Icons.add_circle_outline, size: 20),
              ),
              IconButton(
                tooltip: 'Renombrar o borrar patrón',
                visualDensity: VisualDensity.compact,
                onPressed: () => _showPatternMenu(context, set.current),
                icon: const Icon(Icons.more_horiz, size: 20),
              ),
            ],
          ),
        ),
        if (set.songMode && set.slots.length < 2)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Añade otro patrón para encadenarlos en modo canción.',
              style: TextStyle(fontSize: 10, color: StudioPalette.mute),
            ),
          ),
      ],
    );
  }
}
