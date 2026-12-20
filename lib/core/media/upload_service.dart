import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import 'attachment.dart';

class UploadService {
  static const maxBytes = 50 * 1024 * 1024;

  /// Uploads into [folder] and returns the message-ready attachment.
  static Future<Attachment> upload(String folder, PickedAttachment file) async {
    if (file.bytes.length >= maxBytes) {
      throw Exception('The file is larger than 50 MB');
    }
    final dot = file.name.lastIndexOf('.');
    final extension = dot < 0 ? '' : file.name.substring(dot);
    final ref = FirebaseStorage.instance.ref(
      '$folder/${const Uuid().v4()}$extension',
    );
    await ref.putData(
      file.bytes,
      SettableMetadata(contentType: file.contentType),
    );
    return Attachment(
      type: file.type,
      url: await ref.getDownloadURL(),
      fileName: file.name,
      durationMs: file.durationMs,
    );
  }
}
