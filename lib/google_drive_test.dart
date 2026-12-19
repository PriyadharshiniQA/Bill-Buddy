
import 'package:billbuddy/GoogleDriveBackups/google_drive_auth_service.dart';
import 'package:flutter/material.dart';


void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GoogleDriveTestApp());
}

class GoogleDriveTestApp extends StatelessWidget {
  const GoogleDriveTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GoogleDriveTestPage(),
    );
  }
}

class GoogleDriveTestPage extends StatefulWidget {
  const GoogleDriveTestPage({super.key});

  @override
  State<GoogleDriveTestPage> createState() =>
      _GoogleDriveTestPageState();
}

class _GoogleDriveTestPageState
    extends State<GoogleDriveTestPage> {
  final GoogleDriveAuthService _authService =
      GoogleDriveAuthService();

  bool _isLoading = false;
  String _message = 'Google Drive is not connected.';

  Future<void> _connectGoogleDrive() async {
    setState(() {
      _isLoading = true;
      _message = 'Opening Google login...';
    });

    try {
      final success =
          await _authService.signInWithGoogle();

      if (!mounted) return;

      setState(() {
        _message = success
            ? 'Google Drive connected successfully!'
            : 'Google Drive connection failed.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _message = 'Login failed:\n$e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _checkConnection() async {
    try {
      final connected = await _authService.isSignedIn();

      if (!mounted) return;

      setState(() {
        _message = connected
            ? 'Google account is connected.'
            : 'Google account is not connected.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _message = 'Connection check failed:\n$e';
      });
    }
  }

  @override
  void dispose() {
    _authService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Google Drive Backup Test'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_outlined,
                size: 70,
                color: Colors.indigo,
              ),
              const SizedBox(height: 20),
              Text(
                _message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 25),
              ElevatedButton(
                onPressed:
                    _isLoading ? null : _connectGoogleDrive,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Connect Google Drive'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed:
                    _isLoading ? null : _checkConnection,
                child: const Text('Check Connection'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
