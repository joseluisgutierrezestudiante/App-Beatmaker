import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/api_controller.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';

class ApiStatusCard extends StatelessWidget {
  const ApiStatusCard({super.key, required this.controller});

  final ApiController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return StudioCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.cloud_outlined, color: StudioPalette.accent),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Estado del servidor',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualizar estado',
                    icon: const Icon(Icons.refresh),
                    onPressed: controller.isLoading
                        ? null
                        : () => unawaited(controller.refresh()),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildBody(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    switch (controller.status) {
      case ApiLoadStatus.idle:
        return const Text(
          'Pulsa actualizar para consultar el servidor.',
          style: TextStyle(fontSize: 12, color: StudioPalette.textMuted),
        );
      case ApiLoadStatus.loading:
        return const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text(
              'Consultando...',
              style: TextStyle(fontSize: 12, color: StudioPalette.textMuted),
            ),
          ],
        );
      case ApiLoadStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              controller.error ?? 'Error desconocido.',
              style: const TextStyle(fontSize: 12, color: StudioPalette.error),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => unawaited(controller.refresh()),
              icon: const Icon(Icons.replay),
              label: const Text('Reintentar'),
            ),
          ],
        );
      case ApiLoadStatus.ready:
        final status = controller.data;
        if (status == null) {
          return const SizedBox.shrink();
        }
        final updated = status.checkedAt?.toLocal().toString().substring(0, 16);
        return Row(
          children: [
            Icon(
              Icons.circle,
              size: 9,
              color: status.isOnline
                  ? StudioPalette.playing
                  : StudioPalette.mute,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.status,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (status.version != null)
                    Text(
                      'Versión ${status.version}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: StudioPalette.textMuted,
                      ),
                    ),
                  if (updated != null)
                    Text(
                      'Actualizado $updated',
                      style: const TextStyle(
                        fontSize: 11,
                        color: StudioPalette.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
    }
  }
}
