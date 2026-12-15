import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// A file chosen by the user, read into memory so it can be previewed and
/// uploaded identically on mobile and web.
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  int get sizeInBytes => bytes.lengthInBytes;

  String get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  String get contentType => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'pdf' => 'application/pdf',
    _ => 'image/jpeg',
  };
}

/// Wraps the platform pickers so screens stay testable (override
/// [filePickerServiceProvider] in tests).
class FilePickerService {
  const FilePickerService();

  static const maxImageBytes = 10 * 1024 * 1024;
  static const maxDocumentBytes = 10 * 1024 * 1024;
  static const documentExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  /// Picks listing photos, downscaled to keep uploads reasonable.
  Future<List<PickedFile>> pickImages({int? limit}) async {
    final files = await ImagePicker().pickMultiImage(
      maxWidth: 2400,
      imageQuality: 85,
      limit: limit != null && limit >= 2 ? limit : null,
    );
    return [
      for (final f in files)
        PickedFile(name: f.name, bytes: await f.readAsBytes()),
    ];
  }

  /// Picks one photo (e.g. for a chat), from the camera when [camera] is
  /// true, otherwise the gallery. [frontCamera] opens the selfie camera
  /// where the device supports choosing. Null when the user cancels.
  Future<PickedFile?> pickImage({
    bool camera = false,
    bool frontCamera = false,
    double maxWidth = 2000,
  }) async {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: frontCamera
          ? CameraDevice.front
          : CameraDevice.rear,
      maxWidth: maxWidth,
      imageQuality: 85,
    );
    if (file == null) return null;
    return PickedFile(name: file.name, bytes: await file.readAsBytes());
  }

  /// Picks a single verification document (PDF or image).
  Future<PickedFile?> pickDocument() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: documentExtensions,
    );
    if (file == null) return null;
    return PickedFile(name: file.name, bytes: await file.readAsBytes());
  }
}

final filePickerServiceProvider = Provider<FilePickerService>(
  (ref) => const FilePickerService(),
);
