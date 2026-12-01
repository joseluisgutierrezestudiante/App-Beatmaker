import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../../models/pad_bank.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';

class MixerView extends StatelessWidget {
  const MixerView({super.key, required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final pads = controller.activeBank.pads;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MASTER',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.volume_down_rounded, size: 18),
                      Expanded(
                        child: Slider(
                          value: controller.masterVolume,
                          onChanged: controller.setMasterVolume,
                        ),
                      ),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '${(controller.masterVolume * 100).round()}%',
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'CANALES',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      Text(
                        controller.activeBank.name,
                        style: const TextStyle(
                          fontSize: 11,
                          color: StudioPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final pad in pads) _ChannelStrip(pad: pad, controller: controller),
                ],
              ),
            ),
            if (controller.consoleSaving)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 2),
              ),
          ],
        );
      },
    );
  }
}

class _ChannelStrip extends StatelessWidget {
  const _ChannelStrip({required this.pad, required this.controller});

  final PadSound pad;
  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final channel = controller.channelFor(pad.id);
    final gain = controller.effectiveGain(pad.id);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 5),
      decoration: BoxDecoration(
        color: StudioPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudioPalette.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: pad.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pad.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                'OUT ${(gain * 100).round()}%',
                style: TextStyle(
                  color: gain == 0 ? StudioPalette.error : StudioPalette.textMuted,
                  fontFamily: 'monospace',
                  fontSize: 10,
                ),
              ),
              const SizedBox(width: 6),
              _MixerButton(
                label: 'M',
                selected: channel.isMuted,
                selectedColor: StudioPalette.error,
                tooltip: channel.isMuted ? 'Activar ${pad.label}' : 'Silenciar ${pad.label}',
                onPressed: () => controller.togglePadMute(pad.id),
              ),
              const SizedBox(width: 4),
              _MixerButton(
                label: 'S',
                selected: channel.isSolo,
                selectedColor: StudioPalette.accent,
                tooltip: channel.isSolo ? 'Quitar solo de ${pad.label}' : 'Solo ${pad.label}',
                onPressed: () => controller.togglePadSolo(pad.id),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.volume_down_rounded, size: 16),
              Expanded(
                child: Slider(
                  value: channel.volume,
                  onChanged: (value) => controller.setPadVolume(pad.id, value),
                ),
              ),
              SizedBox(
                width: 38,
                child: Text(
                  '${(channel.volume * 100).round()}%',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MixerButton extends StatelessWidget {
  const _MixerButton({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      style: IconButton.styleFrom(
        foregroundColor: selected ? selectedColor : StudioPalette.textMuted,
        backgroundColor: selected
            ? selectedColor.withValues(alpha: 0.14)
            : StudioPalette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: Text(
        label,
        style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800),
      ),
    );
  }
}
