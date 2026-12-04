import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;

class BackendProcessService {
  Process? _process;
  int _port = 8000;
  bool _managedByApp = false;

  String get baseUrl => 'http://127.0.0.1:$_port';
  bool get isManagedByApp => _managedByApp;

  Future<bool> ensureBackendRunning({int preferredPort = 8000}) async {
    _port = preferredPort;
    if (await _checkHealth()) {
      _managedByApp = false;
      return true;
    }

    _port = await _findAvailablePort(preferredPort);

    if (Platform.isWindows) {
      final exeDir = File(Platform.resolvedExecutable).parent.path;
      final bundledBackend = File('$exeDir\\backend.exe');
      if (bundledBackend.existsSync()) {
        _process = await Process.start(
          bundledBackend.path,
          ['--host', '127.0.0.1', '--port', '$_port'],
          workingDirectory: exeDir,
        );
        _managedByApp = true;
        return await _waitForHealth();
      }
    }

    final backendDir = _resolveBackendDirectory();
    if (backendDir == null) {
      return false;
    }

    final pythonBin = Platform.isWindows
        ? '${backendDir.path}\\.venv\\Scripts\\python.exe'
        : '${backendDir.path}/.venv/bin/python';
    final executable = File(pythonBin).existsSync()
        ? pythonBin
        : (Platform.isWindows ? 'python' : 'python3');

    _process = await Process.start(
      executable,
      [
        '-m',
        'uvicorn',
        'app.main:app',
        '--host',
        '127.0.0.1',
        '--port',
        '$_port',
      ],
      workingDirectory: backendDir.path,
    );
    _managedByApp = true;

    return await _waitForHealth();
  }

  Future<bool> _waitForHealth() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (await _checkHealth()) {
        return true;
      }
    }
    return false;
  }

  Future<bool> _checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<int> _findAvailablePort(int startPort) async {
    for (var port = startPort; port < startPort + 20; port++) {
      try {
        final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
        await server.close();
        return port;
      } catch (_) {
        continue;
      }
    }
    return startPort;
  }

  Directory? _resolveBackendDirectory() {
    final current = Directory.current;
    final candidates = [
      Directory('${current.path}/backend'),
      Directory('${current.parent.path}/backend'),
    ];
    for (final dir in candidates) {
      if (dir.existsSync() && File('${dir.path}/app/main.py').existsSync()) {
        return dir;
      }
    }
    return null;
  }

  Future<void> stop() async {
    if (_managedByApp && _process != null) {
      _process!.kill(ProcessSignal.sigterm);
      _process = null;
      _managedByApp = false;
    }
  }
}
