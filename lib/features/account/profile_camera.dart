import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class ProfileCamera {
  const ProfileCamera();

  Future<PermissionStatus> request() => Permission.camera.request();

  Future<String?> capture() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 800,
      maxHeight: 800,
      requestFullMetadata: false,
    );
    return photo?.path;
  }

  Future<bool> openSettings() => openAppSettings();
}
