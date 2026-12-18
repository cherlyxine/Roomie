import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomie/services/sound.dart';

Uint8List pcm(int value, int samples) {
  final data = ByteData(samples * 2);
  for (int i = 0; i < samples; i++) {
    data.setInt16(2 * i, value, Endian.little);
  }
  return data.buffer.asUint8List();
}

void main() {
  test('PCM16 little endian RMS, floor and signed full scale', () {
    expect(dbfs(Uint8List(0)), -96);
    expect(dbfs(pcm(0, 800)), -96);
    expect(dbfs(pcm(-32768, 800)), 0);
    expect(dbfs(pcm(32767, 800)), closeTo(0, .001));
    expect(dbfs(Uint8List.fromList([0, 64, 0, 192])), closeTo(-6.0206, .001));
    expect(dbfs(Uint8List.fromList([0, 128, 0, 0])), closeTo(-3.0103, .001));
  });
  test('exactly one second across odd packet boundaries', () {
    final m = NoiseMeter();
    final bytes = pcm(16384, 16000);
    m.add(Uint8List.sublistView(bytes, 0, 31999));
    expect(m.alert, isFalse);
    m.add(Uint8List.sublistView(bytes, 31999));
    expect(m.alert, isTrue);
    m.add(pcm(0, 800));
    expect(m.alert, isFalse);
    expect(m.peak, closeTo(-6.0206, .001));
    expect(m.level, -96);
  });
  test('quiet window, new threshold and restart break the streak', () {
    final m = NoiseMeter();
    final high = pcm(-32768, 15200);
    m.add(high);
    m.add(pcm(0, 800));
    m.add(high);
    expect(m.alert, isFalse);
    m.setLimit(-20);
    m.add(high);
    expect(m.alert, isFalse);
    m.add(pcm(-32768, 800));
    expect(m.alert, isTrue);
    m.reset();
    expect(m.peak, isNull);
    expect(m.alert, isFalse);
    m.setLimit(0);
    m.add(pcm(-32768, 16000));
    expect(m.alert, isFalse);
  });
}
