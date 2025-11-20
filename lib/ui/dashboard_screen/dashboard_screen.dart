import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:camera_math/core/services/permission_camera.dart';
import 'package:camera_math/core/helper/permission_camera_handler.dart';

class DashboardScreen extends StatefulWidget {
  final Function(ThemeMode)? onThemeChanged;

  const DashboardScreen({super.key, this.onThemeChanged});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Future<void> _handleCamera() async {
    print('Tombol Start ditekan, mencoba meminta izin kamera.');

    final permissionResult = await PermissionCamera.requestCameraPermission();

    switch (permissionResult) {
      case PermissionManage.granted:
        context.go('/camera');
        break;
      case PermissionManage.denied:
        _showSnackBar(
          'Camera permission was denied. The feature is unavailable',
        );
        break;
      case PermissionManage.permanentlyDenied:
        _showPermissionDeniedDialog();
        break;
    }


  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showPermissionDeniedDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Camera Permission Denied'),
        content: Text(
          'Camera permission was denied. The feature is unavailable',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            },
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      body: Center(
        child: AnimatedContainer(
          duration: Duration(microseconds: 500),
          curve: Curves.easeInOut,
          padding: EdgeInsets.all(32),
          decoration: BoxDecoration(color: theme.colorScheme.surface),
          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Icon(
                Icons.cameraswitch_outlined,
                size: 120,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _handleCamera,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 100,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  "Start",
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.surface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
