import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';

class SequencerView extends StatelessWidget {
  const SequencerView({super.key, required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return ValueListenableBuilder<int>(
          valueListenable: controller.sequencer.currentStep,
          builder: (context, currentStep, _) {
            final pattern = controller.pattern;

            return StudioCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text(
                        'SECUENCIADOR',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        controller.sequencer.isPlaying && currentStep >= 0
                            ? 'PASO ${(currentStep + 1).toString().padLeft(2, '0')} / ${pattern.steps}'
                            : 'DETENIDO',
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          color: StudioPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Toca para activar · mantén pulsado para acentuar',
                    style: TextStyle(fontSize: 10, color: StudioPalette.textMuted),
                  ),
                  const SizedBox(height: 12),
                  for (var row = 0; row < pattern.trackCount; row++)
                    _TrackRow(
                      controller: controller,
                      row: row,
                      currentStep: currentStep,
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.controller,
    required this.row,
    required this.currentStep,
  });

  final StudioController controller;
  final int row;
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final sequencer = controller.sequencer;
    final audible = sequencer.isAudible(row);
    final muted = sequencer.isMuted(row);
    final soloed = sequencer.isSoloed(row);
    final accent = StudioPalette.trackAccents[
        row % StudioPalette.trackAccents.length];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 20,
                  decoration: BoxDecoration(
                    color: audible ? accent : StudioPalette.textDim,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    controller.names[row],
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: audible
                          ? StudioPalette.textPrimary
                          : StudioPalette.textDim,
                    ),
                  ),
                ),
                _TrackToggle(
                  label: 'M',
                  active: muted,
                  activeColor: StudioPalette.mute,
                  onTap: () => controller.toggleMute(row),
                ),
                _TrackToggle(
                  label: 'S',
                  active: soloed,
                  activeColor: StudioPalette.solo,
                  onTap: () => controller.toggleSolo(row),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var step = 0; step < controller.pattern.steps; step++)
                    _StepCell(
                      controller: controller,
                      row: row,
                      step: step,
                      currentStep: currentStep,
                      accent: accent,
                      audible: audible,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackToggle extends StatelessWidget {
  const _TrackToggle({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: active ? activeColor : StudioPalette.borderStrong,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: active
                  ? StudioPalette.canvasDeep
                  : StudioPalette.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepCell extends StatelessWidget {
  const _StepCell({
    required this.controller,
    required this.row,
    required this.step,
    required this.currentStep,
    required this.accent,
    required this.audible,
  });

  final StudioController controller;
  final int row;
  final int step;
  final int currentStep;
  final Color accent;
  final bool audible;

  @override
  Widget build(BuildContext context) {
    final pattern = controller.pattern;
    final velocity = pattern.velocity(row, step);
    final active = velocity > 0;
    final accented = pattern.isAccented(row, step);
    final isPlayhead = controller.sequencer.isPlaying && currentStep == step;

    return GestureDetector(
      key: Key('step-$row-$step'),
      onTap: () => controller.toggleStep(row, step),
      onLongPress: () => controller.toggleAccent(row, step),
      child: Container(
        width: 24,
        height: 26,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? accent.withValues(
                  alpha: audible ? (accented ? 0.95 : 0.45) : 0.2,
                )
              : step % 4 == 0
              ? StudioPalette.stepQuarter
              : StudioPalette.stepIdle,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isPlayhead
                ? StudioPalette.playhead
                : accented && audible
                ? accent.withValues(alpha: 0.95)
                : Colors.transparent,
            width: isPlayhead ? 1.2 : 1,
          ),
        ),
        child: active
            ? Container(
                width: accented ? 7 : 4,
                height: accented ? 7 : 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: StudioPalette.textPrimary.withValues(
                    alpha: accented ? 0.9 : 0.4,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
