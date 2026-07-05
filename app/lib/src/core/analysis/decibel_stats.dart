/// Single definition of "this frame counts as voice", shared by turn
/// tracking and tone analysis so the two detectors can never disagree
/// about what a voiced frame is.
const double kDefaultVoiceThresholdDb = 45;

/// Phones are not certified sound level meters: we convert dBFS from the
/// microphone into an *estimated* dB SPL with a per-device calibration
/// offset. Tone elevation detection is relative to each voice's own
/// baseline, so it stays robust even if the absolute value is off.
class DecibelConverter {
  /// Offset so that normal speech (~-30 dBFS on most phones) reads ~60 dB.
  final double calibrationOffset;

  const DecibelConverter({this.calibrationOffset = 90});

  double splFromDbfs(double dbfs) => (dbfs + calibrationOffset).clamp(0.0, 130.0);
}
