import 'package:drift/drift.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../data/local/app_database.dart';
import '../utils/formatters.dart';

/// Takes a photo with the phone's camera (the back one); null when the crew
/// member cancels. Tests give their own.
typedef PhotoTaker = Future<Uint8List?> Function();

Future<Uint8List?> takePhoto() async {
  final x = await ImagePicker().pickImage(
    source: ImageSource.camera,
    preferredCameraDevice: CameraDevice.rear,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 70,
  );
  if (x == null) return null;
  return shrinkPhoto(await x.readAsBytes());
}

/// The largest photo the app keeps and sends (master prompt: <= 200 KB).
const maxPhotoBytes = 200 * 1024;

/// A JPEG of at most [maxPhotoBytes]: the picture made smaller and its
/// quality lower, step by step, until it fits. A meter or a bill stays
/// readable at 1280 px.
Uint8List shrinkPhoto(Uint8List bytes, {int maxBytes = maxPhotoBytes}) {
  final isJpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
  if (isJpeg && bytes.length <= maxBytes) return bytes;
  final im = img.decodeImage(bytes);
  if (im == null) throw const FormatException('Not a picture.');
  var side = im.width > im.height ? im.width : im.height;
  if (side > 1280) side = 1280;
  var quality = 75;
  while (true) {
    final r = im.width >= im.height ? img.copyResize(im, width: side) : img.copyResize(im, height: side);
    final out = Uint8List.fromList(img.encodeJpg(r, quality: quality));
    if (out.length <= maxBytes || side <= 320) return out;
    if (quality > 45) {
      quality -= 10;
    } else {
      side = (side * 0.8).round();
      quality = 70;
    }
  }
}

/// Photos waiting on the phone for their upload (the Photos table).
class PhotoStore {
  final AppDatabase db;
  PhotoStore(this.db);

  /// Keeps a photo of a kind (odometer, bill, checklist, event); returns its id.
  Future<String> save(String kind, Uint8List bytes) async {
    final id = newClientUuid();
    await db.into(db.photos).insert(PhotosCompanion.insert(id: id, kind: kind, bytes: Value(bytes), createdAt: DateTime.now()));
    return id;
  }

  Future<Uint8List?> bytes(String id) async =>
      (await (db.select(db.photos)..where((p) => p.id.equals(id))).getSingleOrNull())?.bytes;

  /// A photo taken and then not used (retaken, the form left).
  Future<void> forget(String id) => (db.delete(db.photos)..where((p) => p.id.equals(id) & p.url.isNull())).go();
}
