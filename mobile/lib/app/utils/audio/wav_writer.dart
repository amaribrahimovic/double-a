import 'dart:typed_data';

/// Wraps raw little-endian PCM16 samples in a canonical 44-byte WAV header so
/// the accumulated recording can be written to disk and later uploaded.
class WavWriter {
  const WavWriter._();

  static Uint8List fromPcm16(
    Uint8List pcm, {
    int sampleRate = 16000,
    int channels = 1,
  }) {
    const bitsPerSample = 16;
    final byteRate = sampleRate * channels * bitsPerSample ~/ 8;
    final blockAlign = channels * bitsPerSample ~/ 8;
    final dataSize = pcm.length;
    final out = BytesBuilder();

    void writeString(String s) => out.add(s.codeUnits);
    void writeU32(int v) {
      final b = ByteData(4)..setUint32(0, v, Endian.little);
      out.add(b.buffer.asUint8List());
    }

    void writeU16(int v) {
      final b = ByteData(2)..setUint16(0, v, Endian.little);
      out.add(b.buffer.asUint8List());
    }

    writeString('RIFF');
    writeU32(36 + dataSize);
    writeString('WAVE');
    writeString('fmt ');
    writeU32(16); // PCM chunk size
    writeU16(1); // audio format = PCM
    writeU16(channels);
    writeU32(sampleRate);
    writeU32(byteRate);
    writeU16(blockAlign);
    writeU16(bitsPerSample);
    writeString('data');
    writeU32(dataSize);
    out.add(pcm);

    return out.toBytes();
  }
}
