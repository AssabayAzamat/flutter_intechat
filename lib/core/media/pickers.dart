import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

import 'attachment.dart';

/// image_picker has no camera on desktop.
bool get hasCamera =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

Future<PickedAttachment> fromXFile(XFile file, String type) async {
  final bytes = await file.readAsBytes();
  return PickedAttachment(
    bytes: bytes,
    name: file.name,
    type: type,
    contentType:
        file.mimeType ??
        lookupMimeType(file.name, headerBytes: bytes.take(16).toList()) ??
        'application/octet-stream',
  );
}

Future<PickedAttachment?> pickImage(
  ImageSource source, {
  double? maxSide,
}) async {
  final file = await ImagePicker().pickImage(
    source: source,
    imageQuality: 80,
    maxWidth: maxSide,
    maxHeight: maxSide,
  );
  return file == null ? null : fromXFile(file, 'image');
}

Future<PickedAttachment?> _pickVideo() async {
  final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
  return file == null ? null : fromXFile(file, 'video');
}

Future<PickedAttachment?> _pickFile() async {
  final result = await FilePicker.platform.pickFiles(withData: true);
  final file = result?.files.single;
  final bytes = file?.bytes;
  if (file == null || bytes == null) return null;
  return PickedAttachment(
    bytes: bytes,
    name: file.name,
    type: 'file',
    contentType: lookupMimeType(file.name) ?? 'application/octet-stream',
  );
}

typedef _Pick = Future<PickedAttachment?> Function();

/// Bottom sheet with every attachment source available on this platform.
Future<PickedAttachment?> showAttachmentSheet(BuildContext context) async {
  final choice = await showModalBottomSheet<_Pick>(
    context: context,
    builder: (context) {
      Widget option(IconData icon, String label, _Pick pick) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: () => Navigator.pop(context, pick),
      );

      return SafeArea(
        child: Wrap(
          children: [
            option(
              Icons.photo_library,
              'Gallery',
              () => pickImage(ImageSource.gallery),
            ),
            if (hasCamera)
              option(
                Icons.camera_alt,
                'Camera',
                () => pickImage(ImageSource.camera),
              ),
            option(Icons.videocam, 'Video', _pickVideo),
            option(Icons.insert_drive_file, 'File', _pickFile),
          ],
        ),
      );
    },
  );
  return choice?.call();
}
