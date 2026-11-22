import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';

class SampleView extends StatelessWidget {
  const SampleView({super.key, required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final bank = controller.activeBank;

        return StudioCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'BIBLIOTECA DE MUESTRAS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  Text(
                    '${bank.pads.length} · ${bank.name}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudioPalette.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Toca una muestra para escucharla. Usa la barra de herramientas para importar o exportar audio.',
                style: TextStyle(fontSize: 11, color: StudioPalette.textMuted),
              ),
              const SizedBox(height: 12),
              for (final pad in bank.pads)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.graphic_eq, color: pad.accent, size: 18),
                  title: Text(
                    pad.label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: StudioPalette.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    pad.file.replaceFirst('sounds/', ''),
                    style: const TextStyle(
                      fontSize: 10,
                      color: StudioPalette.textMuted,
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Escuchar ${pad.label}',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => controller.playPad(pad),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
