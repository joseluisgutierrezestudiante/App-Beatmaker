import 'package:flutter/material.dart';

import '../../controllers/api_controller.dart';
import '../../controllers/connectivity_controller.dart';
import '../../controllers/offline_sync_controller.dart';
import '../../controllers/reminder_controller.dart';
import '../../controllers/studio_controller.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';
import 'api_status_card.dart';
import 'connectivity_card.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({
    super.key,
    required this.controller,
    required this.reminderController,
    this.apiController,
    this.connectivityController,
    this.syncController,
  });

  final StudioController controller;
  final ReminderController reminderController;
  final ApiController? apiController;
  final ConnectivityController? connectivityController;
  final OfflineSyncController? syncController;

  Future<void> _toggleReminder(BuildContext context, bool enabled) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = await reminderController.toggleReminder(enabled);
    if (message != null && context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _pickReminderTime(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: reminderController.reminderTime,
    );
    if (picked == null || !context.mounted) return;

    reminderController.setReminderTime(picked);
    if (reminderController.reminderOn) {
      final message = await reminderController.scheduleReminder();
      if (message != null && context.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _scheduleInTenMinutes(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = await reminderController.scheduleReminderInTenMinutes();
    if (message != null && context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: reminderController,
      builder: (context, _) {
        return Column(
          children: [
            StudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: StudioPalette.accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Recordatorio diario',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              reminderController.reminderOn
                                  ? 'Cada día a las ${reminderController.formatTime(reminderController.reminderTime)}'
                                  : 'Apagado',
                              style: const TextStyle(
                                fontSize: 12,
                                color: StudioPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _pickReminderTime(context),
                        child: Text(
                          reminderController.formatTime(
                            reminderController.reminderTime,
                          ),
                        ),
                      ),
                      Switch(
                        value: reminderController.reminderOn,
                        onChanged: (value) => _toggleReminder(context, value),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: reminderController.notificationsReady
                          ? () => _scheduleInTenMinutes(context)
                          : null,
                      icon: const Icon(Icons.schedule),
                      label: const Text('Recordarme en 10 minutos'),
                    ),
                  ),
                ],
              ),
            ),
            if (apiController != null) ...[
              const SizedBox(height: 12),
              ApiStatusCard(controller: apiController!),
            ],
            if (connectivityController != null && syncController != null) ...[
              const SizedBox(height: 12),
              ConnectivityCard(
                connectivity: connectivityController!,
                sync: syncController!,
              ),
            ],
            const SizedBox(height: 12),
            StudioCard(
              child: Row(
                children: [
                  const Icon(Icons.graphic_eq, color: StudioPalette.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'MONOLITO BEATS',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${controller.banks.length} bancos · ${controller.names.length} pistas · ${controller.pattern.steps} pasos',
                          style: const TextStyle(
                            fontSize: 11,
                            color: StudioPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.circle,
                    size: 9,
                    color: controller.audioReady
                        ? StudioPalette.playing
                        : StudioPalette.mute,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
