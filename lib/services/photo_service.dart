import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// 카메라 촬영 / 갤러리 선택 후 앱 전용 폴더에 사진을 보관
class PhotoService {
  final ImagePicker _picker = ImagePicker();

  Future<Directory> _photoDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/photos');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<String?> takePhoto() => _pick(ImageSource.camera);

  Future<String?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<String?> _pick(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
    );
    if (file == null) return null;
    return _store(file);
  }

  /// 촬영 도중 Android가 앱을 종료한 경우 결과 복구
  Future<String?> recoverLostPhoto() async {
    final LostDataResponse response = await _picker.retrieveLostData();
    if (response.isEmpty || response.file == null) return null;
    return _store(response.file!);
  }

  Future<String> _store(XFile file) async {
    final dir = await _photoDir();
    final ext = file.path.contains('.') ? file.path.split('.').last : 'jpg';
    final target =
        '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.$ext';
    await File(file.path).copy(target);
    return target;
  }

  Future<void> deletePhotos(Iterable<String> paths) async {
    for (final p in paths) {
      try {
        final f = File(p);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }
}
