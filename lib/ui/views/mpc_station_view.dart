import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../../models/mpc_pad.dart';
import '../../models/pad_bank.dart';
import '../mpc_palette.dart';
import '../widgets/mpc_pad_grid.dart';

/// Estación de producción estilo MPC/Akai.
///
/// Interfaz táctil de pads y grabación; el motor gestiona las voces y mezcla.
class MpcStationView extends StatefulWidget {
  const MpcStationView({super.key, required this.controller, this.onRecord});

  final StudioController controller;
  final VoidCallback? onRecord;

  @override
  State<MpcStationView> createState() => _MpcStationViewState();
}

class _MpcStationViewState extends State<MpcStationView> {
  String? _lastPad;

  StudioController get _controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final bank = _controller.activeBank;
        final pads = [
          for (var index = 0; index < bank.pads.length; index++)
            _asMpcPad(bank.pads[index], index),
        ];

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: MpcPalette.chassis,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MpcPalette.border),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildBrandStrip(bank),
              const SizedBox(height: 10),
              _buildSelectedSample(),
              const SizedBox(height: 10),
              _buildRecordButton(),
              const SizedBox(height: 12),
              _buildPads(bank, pads),
            ],
          ),
        );
      },
    );
  }

  MpcPad _asMpcPad(PadSound pad, int index) {
    return MpcPad(
      id: pad.id,
      label: pad.label,
      audioPath: _controller.sampleFor(pad).path,
      ledColor: MpcPalette.padLedFor(index),
      isMuted: !_controller.isPadAudible(pad.id),
    );
  }

  Widget _buildBrandStrip(PadBank bank) {
    final letter = String.fromCharCode(65 + _controller.currentBank);

    return Row(
      children: [
        Text(
          'MPC-16',
          style: TextStyle(
            color: MpcPalette.amber,
            fontFamily: 'monospace',
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
            shadows: [
              Shadow(
                color: MpcPalette.amber.withValues(alpha: 0.4),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'LO-FI / HIP-HOP',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: MpcPalette.creamDim,
              fontFamily: 'monospace',
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: MpcPalette.panelRaised,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: MpcPalette.border),
          ),
          child: Text(
            'BANCO $letter',
            style: const TextStyle(
              color: MpcPalette.creamDim,
              fontFamily: 'monospace',
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedSample() {
    final selectedId = _controller.selectedPadId;
    PadSound? selected;
    for (final bank in _controller.banks) {
      for (final pad in bank.pads) {
        if (pad.id == selectedId) selected = pad;
      }
    }

    return _MpcPanel(
      child: Row(
        children: [
          const Icon(Icons.graphic_eq_rounded, color: MpcPalette.amber),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              selected == null
                  ? 'SELECCIONA UN PAD'
                  : '${selected.label}  ·  ${_controller.sampleFor(selected).name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MpcPalette.cream,
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
          ),
          Text(
            _lastPad == null ? 'READY' : 'PAD READY',
            style: const TextStyle(
              color: MpcPalette.creamDim,
              fontFamily: 'monospace',
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordButton() {
    return _MpcPanel(
      child: Row(
        children: [
          Expanded(
            child: Text(
              'GRABAR EN ${_selectedLabel()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MpcPalette.creamDim,
                fontFamily: 'monospace',
                fontSize: 10,
              ),
            ),
          ),
          SizedBox(
            width: 76,
            child: _TransportButton(
              icon: Icons.stop_rounded,
              label: 'STOP',
              color: MpcPalette.creamDim,
              onPressed: () {
                final id =
                    _controller.selectedPadId ??
                    _controller.activeBank.pads.first.id;
                _controller.stopPad(id);
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 116,
            child: _TransportButton(
              icon: Icons.fiber_manual_record_rounded,
              label: 'REC',
              color: MpcPalette.red,
              onPressed: widget.onRecord,
            ),
          ),
        ],
      ),
    );
  }

  String _selectedLabel() {
    final id = _controller.selectedPadId;
    for (final bank in _controller.banks) {
      for (final pad in bank.pads) {
        if (pad.id == id) return pad.label;
      }
    }
    return _controller.activeBank.pads.first.label;
  }

  Widget _buildPads(PadBank bank, List<MpcPad> pads) {
    return _MpcPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'PAD BANK',
                style: TextStyle(
                  color: MpcPalette.cream,
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  bank.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MpcPalette.creamDim,
                    fontFamily: 'monospace',
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '16 sonidos / 8 bancos',
                style: TextStyle(
                  color: MpcPalette.creamDeep,
                  fontFamily: 'monospace',
                  fontSize: 9,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _BankSelector(controller: _controller),
          const SizedBox(height: 10),
          MpcPadGrid(
            pads: pads,
            onTrigger: (pad) => _triggerPad(pad),
            onToggleMute: _togglePadMute,
          ),
        ],
      ),
    );
  }

  void _triggerPad(MpcPad pad) {
    if (pad.isMuted) return;
    setState(() => _lastPad = pad.label);
    final sound = _padSoundFor(pad);
    _controller.selectPad(sound);
    _controller.playPad(sound);
  }

  PadSound _padSoundFor(MpcPad pad) {
    final bank = _controller.activeBank;
    return bank.pads.firstWhere(
      (sound) => sound.id == pad.id,
      orElse: () => bank.pads.first,
    );
  }

  void _togglePadMute(MpcPad pad) {
    _controller.togglePadMute(pad.id);
  }
}

class _MpcPanel extends StatelessWidget {
  const _MpcPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MpcPalette.panelRaised, MpcPalette.panel],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MpcPalette.border),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: child,
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            height: 42,
            decoration: BoxDecoration(
              color: MpcPalette.chassisDeep,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: enabled
                    ? color.withValues(alpha: 0.45)
                    : MpcPalette.border,
              ),
              boxShadow: null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: enabled ? color : MpcPalette.creamDeep,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: enabled ? color : MpcPalette.creamDeep,
                    fontFamily: 'monospace',
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BankSelector extends StatelessWidget {
  const _BankSelector({required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: controller.banks.length,
        itemBuilder: (context, index) {
          final selected = controller.currentBank == index;
          final letter = String.fromCharCode(65 + index);

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Semantics(
              selected: selected,
              label: 'Banco $letter',
              child: InkWell(
                onTap: () => controller.setCurrentBank(index),
                borderRadius: BorderRadius.circular(6),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? MpcPalette.amber.withValues(alpha: 0.16)
                        : MpcPalette.chassisDeep,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? MpcPalette.amber : MpcPalette.border,
                    ),
                  ),
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: selected ? MpcPalette.amber : MpcPalette.creamDim,
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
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
