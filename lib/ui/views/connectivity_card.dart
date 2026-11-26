import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/connectivity_controller.dart';
import '../../controllers/offline_sync_controller.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';

class ConnectivityCard extends StatelessWidget {
  const ConnectivityCard({
    super.key,
    required this.connectivity,
    required this.sync,
  });

  final ConnectivityController connectivity;
  final OfflineSyncController sync;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: connectivity,
      builder: (context, _) {
        return AnimatedBuilder(
          animation: sync,
          builder: (context, _) {
            final online = connectivity.isOnline;
            return StudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        online ? Icons.wifi : Icons.wifi_off,
                        color: online
                            ? StudioPalette.playing
                            : StudioPalette.mute,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Conectividad',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              online ? 'En línea' : 'Sin conexión',
                              style: const TextStyle(
                                fontSize: 11,
                                color: StudioPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${sync.pending} pendiente(s)',
                        style: const TextStyle(
                          fontSize: 11,
                          color: StudioPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                  if (online && sync.pending > 0) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: sync.isSyncing
                            ? null
                            : () => unawaited(sync.syncPending()),
                        icon: const Icon(Icons.cloud_sync_outlined),
                        label: Text(
                          sync.isSyncing
                              ? 'Sincronizando...'
                              : 'Sincronizar cambios',
                        ),
                      ),
                    ),
                  ],
                  if (sync.message != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      sync.message!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: StudioPalette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}
