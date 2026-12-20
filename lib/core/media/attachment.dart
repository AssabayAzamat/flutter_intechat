import 'dart:typed_data';

/// A file chosen or recorded on this device, not yet uploaded. Holds bytes
/// rather than a path so the same code works in a browser.
class PickedAttachment {
  final Uint8List bytes;
  final String name;

  /// 'image', 'video', 'audio' or 'file'.
  final String type;
  final String contentType;
  final int? durationMs;

  const PickedAttachment({
    required this.bytes,
    required this.name,
    required this.type,
    required this.contentType,
    this.durationMs,
  });
}

/// An uploaded file, stored inside a message document.
class Attachment {
  final String type;
  final String url;
  final String fileName;
  final int? durationMs;

  const Attachment({
    required this.type,
    required this.url,
    required this.fileName,
    this.durationMs,
  });

  Map<String, dynamic> toMap() => {
    'type': type,
    'attachmentUrl': url,
    'fileName': fileName,
    if (durationMs != null) 'durationMs': durationMs,
  };

  static Attachment? fromMessage(Map<String, dynamic> data) {
    final url = data['attachmentUrl'] as String?;
    if (url == null || url.isEmpty) return null;
    return Attachment(
      type: data['type'] as String? ?? 'file',
      url: url,
      fileName: data['fileName'] as String? ?? 'Attachment',
      durationMs: data['durationMs'] as int?,
    );
  }
}

/// Text shown in chat lists for the last message.
String messagePreview(String text, String? type) => switch (type) {
  'image' => '📷 Photo',
  'video' => '🎥 Video',
  'audio' => '🎤 Voice message',
  'file' => '📎 File',
  _ => text,
};

String formatDuration(Duration value) {
  final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
  return '${value.inMinutes}:$seconds';
}
