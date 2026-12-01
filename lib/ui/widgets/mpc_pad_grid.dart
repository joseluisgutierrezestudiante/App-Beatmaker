import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/mpc_pad.dart';
import '../mpc_palette.dart';

/// Cuadrícula 4x4 de pads con respuesta táctil inmediata.
///
/// Se usa [Listener] en lugar de un botón Material para que el sonido se
/// dispare en `onPointerDown`, sin esperar a que el dedo se levante.
class MpcPadGrid extends StatelessWidget {
  const MpcPadGrid({
    super.key,
    required this.pads,
    required this.onTrigger,
    required this.onToggleMute,
  });

  final List<MpcPad> pads;
  final ValueChanged<MpcPad> onTrigger;
  final ValueChanged<MpcPad> onToggleMute;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pads.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, index) {
        final pad = pads[index];
        return _MpcPadTile(
          pad: pad,
          index: index,
          onTrigger: () => onTrigger(pad),
          onToggleMute: () => onToggleMute(pad),
        );
      },
    );
  }
}

class _MpcPadTile extends StatefulWidget {
  const _MpcPadTile({
    required this.pad,
    required this.index,
    required this.onTrigger,
    required this.onToggleMute,
  });

  final MpcPad pad;
  final int index;
  final VoidCallback onTrigger;
  final VoidCallback onToggleMute;

  @override
  State<_MpcPadTile> createState() => _MpcPadTileState();
}

class _MpcPadTileState extends State<_MpcPadTile> {
  // Varios dedos pueden tocar el mismo pad; el LED sigue encendido mientras
  // quede al menos un puntero activo.
  final Set<int> _pointers = {};

  bool get _pressed => _pointers.isNotEmpty;

  void _pointerDown(PointerDownEvent event) {
    _pointers.add(event.pointer);
    HapticFeedback.selectionClick();
    widget.onTrigger();
    if (mounted) setState(() {});
  }

  void _pointerUp(PointerEvent event) {
    if (!_pointers.remove(event.pointer)) return;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pad = widget.pad;
    final muted = pad.isMuted;
    final led = muted ? MpcPalette.creamDeep : pad.ledColor;

    return Semantics(
      button: true,
      enabled: !muted,
      label: muted
          ? '${pad.label}, silenciado. Mantén pulsado para activar.'
          : '${pad.label}. Mantén pulsado para silenciar.',
      child: GestureDetector(
        onLongPress: widget.onToggleMute,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _pointerDown,
          onPointerUp: _pointerUp,
          onPointerCancel: _pointerUp,
          child: AnimatedScale(
            scale: _pressed ? 0.96 : 1,
            duration: const Duration(milliseconds: 60),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              curve: Curves.easeOut,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _pressed
                      ? [MpcPalette.padPressed, MpcPalette.padBottom]
                      : [MpcPalette.padTop, MpcPalette.padBottom],
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: _pressed ? led : MpcPalette.border,
                  width: _pressed ? 1.6 : 1,
                ),
                boxShadow: [
                  const BoxShadow(
                    color: Colors.black54,
                    blurRadius: 5,
                    offset: Offset(0, 4),
                  ),
                  if (_pressed)
                    BoxShadow(
                      color: led.withValues(alpha: 0.42),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                ],
              ),
              child: Stack(
                children: [
                  // Número de pad, como en una MPC real.
                  Positioned(
                    top: 7,
                    left: 8,
                    child: Text(
                      (widget.index + 1).toString().padLeft(2, '0'),
                      style: TextStyle(
                        color: muted
                            ? MpcPalette.creamDeep
                            : MpcPalette.creamDim,
                        fontFamily: 'monospace',
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 7,
                    right: 8,
                    child: _PadLed(color: led, active: _pressed && !muted),
                  ),
                  // Etiqueta central del sonido.
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 22, 8, 18),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            pad.label,
                            maxLines: 1,
                            style: TextStyle(
                              color: muted
                                  ? MpcPalette.creamDeep
                                  : MpcPalette.cream,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Franja LED inferior; refuerza la lectura del estado.
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 7,
                    child: Row(
                      children: [
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 70),
                            height: 2,
                            decoration: BoxDecoration(
                              color: led.withValues(
                                alpha: muted
                                    ? 0.2
                                    : _pressed
                                    ? 0.95
                                    : 0.45,
                              ),
                              borderRadius: BorderRadius.circular(1),
                              boxShadow: _pressed && !muted
                                  ? [
                                      BoxShadow(
                                        color: led.withValues(alpha: 0.6),
                                        blurRadius: 6,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                        if (muted) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.volume_off_rounded,
                            size: 10,
                            color: MpcPalette.creamDeep,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PadLed extends StatelessWidget {
  const _PadLed({required this.color, required this.active});

  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: active ? 1 : 0.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: active ? 0.8 : 0.15),
            blurRadius: active ? 9 : 3,
          ),
        ],
      ),
    );
  }
}
