import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'attachment.dart';

/// Records 16 kHz mono WAV: larger than AAC, but every platform can both
/// record and play it, including browsers.
class VoiceRecorder {
  final AudioRecorder _recorder = AudioRecorder();
  final Stopwatch _watch = Stopwatch();

  Future<void> start() async {
    if (!await _recorder.hasPermission()) {
      throw Exception('Microphone access was denied');
    }
    final path = kIsWeb
        ? ''
        : '${(await getTemporaryDirectory()).path}/voice_'
              '${DateTime.now().millisecondsSinceEpoch}.wav';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );
    _watch
      ..reset()
      ..start();
  }

  Future<PickedAttachment?> stop() async {
    final path = await _recorder.stop();
    _watch.stop();
    if (path == null) return null;
    return PickedAttachment(
      // In a browser the path is a blob URL, which XFile can read too.
      bytes: await XFile(path).readAsBytes(),
      name: 'voice_${DateTime.now().millisecondsSinceEpoch}.wav',
      type: 'audio',
      contentType: 'audio/wav',
      durationMs: _watch.elapsedMilliseconds,
    );
  }

  Future<void> cancel() => _recorder.cancel();

  Future<void> dispose() => _recorder.dispose();
}
