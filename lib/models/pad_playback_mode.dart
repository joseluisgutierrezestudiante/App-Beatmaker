/// Forma en que un pad responde al disparo.
enum PadPlaybackMode {
  /// Dispara una sola vez y deja que el sonido termine.
  oneShot,

  /// Repite el sample hasta que se vuelve a pulsar o se detiene.
  loop,

  /// Corta la voz anterior del mismo canal antes de volver a disparar.
  retrigger,
}
