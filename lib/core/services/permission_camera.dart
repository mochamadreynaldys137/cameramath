import 'package:camera_math/core/helper/permission_camera_handler.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionCamera {
  static Future<PermissionManage> requestCameraPermission() async {
    final status = await Permission.camera.request();

    if (status.isGranted) {
      return PermissionManage.granted;
    }

    if (status.isPermanentlyDenied) {
      return PermissionManage.permanentlyDenied;
    }

    final result = await Permission.camera.request();

    if (result.isGranted) {
      return PermissionManage.granted;
    } else if (result.isPermanentlyDenied) {
      return PermissionManage.permanentlyDenied;
    } else {
      return PermissionManage.denied;
    }
  }
}
