import 'dart:math';
import 'dart:typed_data';

// Full scale is 32768 for signed PCM16. No samples are persisted.
double dbfs(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final n = bytes.length ~/ 2;
  if (n == 0) return -96;
  double energy = 0;
  for (var i = 0; i < n; i++) {
    final value = data.getInt16(i * 2, Endian.little) / 32768;
    energy += value * value;
  }
  return energy == 0 ? -96 : max(-96, 10 * log(energy / n) / ln10);
}

// Fixed 50 ms RMS windows keep the timing independent of recorder packet size.
class NoiseMeter {
  static const rate = 16000;
  static const samplesPerFrame = rate ~/ 20;
  final _frame = Uint8List(samplesPerFrame * 2);
  int _used = 0, _above = 0;
  double limit = -40;
  double? level, peak;
  bool get alert => _above >= rate;

  void clearStreak() {
    _used = _above = 0;
    _frame.fillRange(0, _frame.length, 0);
  }

  void reset() {
    level = peak = null;
    clearStreak();
  }

  void setLimit(double value) {
    if (limit == value) return;
    limit = value;
    clearStreak();
  }

  bool add(Uint8List bytes) {
    var updated = false;
    for (int i = 0; i < bytes.length;) {
      final count = min(bytes.length - i, _frame.length - _used);
      _frame.setRange(_used, _used + count, bytes, i);
      _used += count;
      i += count;
      if (_used != _frame.length) continue;
      final rms = dbfs(_frame);
      level = rms;
      peak = max(peak ?? rms, rms);
      _above = rms > limit ? min(rate, _above + samplesPerFrame) : 0;
      _used = 0;
      updated = true;
    }
    return updated;
  }
}
