import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';

class PadView extends StatelessWidget {
  const PadView({super.key, required this.controller});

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
                  const Text(
                    'PADS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    bank.name,
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudioPalette.textMuted,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${bank.pads.length} sonidos / ${controller.banks.length} bancos',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudioPalette.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _BankTabs(controller: controller),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bank.pads.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.5,
                ),
                itemBuilder: (context, index) {
                  final pad = bank.pads[index];

                  return Material(
                    color: StudioPalette.surfaceRaised,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: pad.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: InkWell(
                      onTap: () => controller.playPad(pad),
                      splashColor: pad.accent.withValues(alpha: 0.18),
                      highlightColor: pad.accent.withValues(alpha: 0.08),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 18,
                                  height: 2,
                                  decoration: BoxDecoration(
                                    color: pad.accent,
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                ),
                                const Spacer(),
                                if (pad.chokeGroup != null)
                                  Icon(
                                    Icons.link,
                                    size: 11,
                                    color: pad.accent.withValues(alpha: 0.8),
                                  ),
                              ],
                            ),
                            Text(
                              pad.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: StudioPalette.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BankTabs extends StatelessWidget {
  const _BankTabs({required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final banks = controller.banks;

    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: banks.length,
        itemBuilder: (context, index) {
          final bank = banks[index];
          final selected = controller.currentBank == index;
          final letter = String.fromCharCode(65 + index);

          return Padding(
            padding: EdgeInsets.only(right: index == banks.length - 1 ? 0 : 8),
            child: Semantics(
              selected: selected,
              label: '$letter · ${bank.name}',
              child: InkWell(
                onTap: () => controller.setCurrentBank(index),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? bank.accent.withValues(alpha: 0.16)
                        : StudioPalette.surfaceRaised,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? bank.accent.withValues(alpha: 0.8)
                          : StudioPalette.border,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        letter,
                        style: TextStyle(
                          color: selected
                              ? StudioPalette.textPrimary
                              : StudioPalette.textMuted,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 14,
                        height: 2,
                        decoration: BoxDecoration(
                          color: bank.accent,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
