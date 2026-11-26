import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> chooseBackgroundPhoto() async {
  final image = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1920,
    maxHeight: 1920,
    imageQuality: 90,
    requestFullMetadata: false,
  );
  return image == null ? null : persistBackgroundPhoto(image);
}

// Android may restart the activity while its photo picker is open.
Future<String?> recoverBackgroundPhoto() async {
  if (!Platform.isAndroid) return null;
  final response = await ImagePicker().retrieveLostData();
  if (response.isEmpty) return null;
  final exception = response.exception;
  if (exception != null) throw exception;
  final files = response.files;
  return files == null || files.isEmpty
      ? null
      : persistBackgroundPhoto(files.first);
}

Future<String> persistBackgroundPhoto(XFile image) async {
  const maxFileBytes = 25 * 1024 * 1024;
  if (await image.length() > maxFileBytes) {
    throw const FormatException('Photo exceeds 25 MiB');
  }
  final bytes = await image.readAsBytes();
  if (bytes.length > maxFileBytes) {
    throw const FormatException('Photo exceeds 25 MiB');
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? decoded;
  late final List<int> resized;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    codec = await descriptor.instantiateCodec(
      targetWidth: descriptor.width >= descriptor.height
          ? math.min(descriptor.width, 1920)
          : null,
      targetHeight: descriptor.height > descriptor.width
          ? math.min(descriptor.height, 1920)
          : null,
    );
    decoded = (await codec.getNextFrame()).image;
    final png = await decoded.toByteData(format: ui.ImageByteFormat.png);
    if (png == null) throw const FormatException('Could not decode photo');
    resized = png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } finally {
    decoded?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
  final documents = await getApplicationDocumentsDirectory();
  final folder = await Directory('${documents.path}/backgrounds')
      .create(recursive: true);
  final photoFolder = await folder.createTemp('photo-');
  final file = File('${photoFolder.path}/background.png');
  try {
    await file.writeAsBytes(resized, flush: true);
    return file.path;
  } catch (_) {
    await photoFolder.delete(recursive: true);
    rethrow;
  }
}
