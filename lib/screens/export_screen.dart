import 'dart:async';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../core/utils/formatters.dart';
import '../services/api_client.dart';
import '../services/project_store.dart';
import '../theme/app_theme.dart';
import 'motion_prompt_screen.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.clipStartSec,
    required this.clipEndSec,
    this.eventId,
    this.eventStartSec,
    this.eventEndSec,
  });

  final double clipStartSec;
  final double clipEndSec;
  final String? eventId;
  final double? eventStartSec;
  final double? eventEndSec;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  Timer? _pollTimer;
  Map<String, dynamic>? _motionSpec;
  bool _running = false;
  double _progress = 0.0;
  String? _status;
  String? _savedPath;
  String? _message;
  List<String> _warnings = const [];

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _openMotionPrompt() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => MotionPromptScreen(
          eventId: widget.eventId,
          initialSpec: _motionSpec,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _motionSpec = result);
    }
  }

  Future<void> _startExport() async {
    final store = context.read<ProjectStore>();
    final remoteVideoId = store.video?.remoteVideoId;
    if (remoteVideoId == null || remoteVideoId.isEmpty) {
      setState(() => _message = 'Avval videoni serverga yuklang.');
      return;
    }

    setState(() {
      _running = true;
      _progress = 0.0;
      _status = 'queued';
      _savedPath = null;
      _warnings = const [];
      _message = 'Eksport vazifasi yuborilmoqda...';
    });

    try {
      final res = await store.api.startExport(
        videoId: remoteVideoId,
        eventId: widget.eventId,
        clipStartSec: widget.clipStartSec,
        clipEndSec: widget.clipEndSec,
        eventStartSec: widget.eventStartSec,
        eventEndSec: widget.eventEndSec,
        motionSpec: _motionSpec,
      );
      final jobId = res['job_id']?.toString();
      if (jobId == null || jobId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _running = false;
          _message = 'Server job_id qaytarmadi.';
        });
        return;
      }
      _pollExport(jobId);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _message = 'Eksport boshlanmadi: ${e.message}';
      });
    }
  }

  void _pollExport(String jobId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!mounted) {
        _pollTimer?.cancel();
        return;
      }
      final store = context.read<ProjectStore>();
      try {
        final data = await store.api.getExportJob(jobId);
        if (!mounted) return;
        final status = data['status']?.toString() ?? 'unknown';
        final progress = (data['progress'] as num?)?.toDouble() ?? 0.0;
        final rawWarnings = data['warnings'];
        final warnings = rawWarnings is List
            ? rawWarnings.map((e) => e.toString()).toList()
            : const <String>[];
        final err = data['error_message']?.toString();

        setState(() {
          _status = status;
          _progress = progress;
          _warnings = warnings;
          _message = err ?? 'Render holati: $status (${Formatters.percent(progress)})';
        });

        if (status == 'completed') {
          _pollTimer?.cancel();
          final dlUrl = data['download_url']?.toString();
          if (dlUrl != null && dlUrl.isNotEmpty) {
            final dir = await getApplicationDocumentsDirectory();
            final shortId = jobId.length >= 8 ? jobId.substring(0, 8) : jobId;
            final savePath = '${dir.path}/kurash_$shortId.mp4';
            await store.api.downloadExportFile(dlUrl, savePath);
            if (!mounted) return;
            setState(() {
              _running = false;
              _savedPath = savePath;
              _message = 'Tayyor MP4 saqlandi!';
            });
          } else {
            setState(() => _running = false);
          }
        } else if (status == 'failed') {
          _pollTimer?.cancel();
          setState(() => _running = false);
        }
      } on ApiException catch (e) {
        _pollTimer?.cancel();
        if (mounted) {
          setState(() {
            _running = false;
            _message = 'Polling xatosi: ${e.message}';
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Eksport (MP4)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.navyCard,
            child: ListTile(
              title: const Text('Klip oralig‘i'),
              subtitle: Text(
                '${Formatters.duration(widget.clipStartSec)} – ${Formatters.duration(widget.clipEndSec)}',
              ),
              trailing: const Icon(Icons.cut_rounded),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            color: AppColors.navyCard,
            child: ListTile(
              title: const Text('Motion Prompt uslubi'),
              subtitle: Text(
                _motionSpec == null
                    ? 'Standart 9:16 tabiiy eksport'
                    : 'Format: ${_motionSpec!['aspect_ratio']} • Rang: ${_motionSpec!['color_preset']}',
              ),
              trailing: const Icon(Icons.auto_fix_high_rounded),
              onTap: _running ? null : _openMotionPrompt,
            ),
          ),
          const SizedBox(height: 16),
          if (_running || _progress > 0) ...[
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 6),
            Text(
              '${_status?.toUpperCase() ?? ''} • ${Formatters.percent(_progress)}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, style: const TextStyle(color: AppColors.textPrimary)),
          ],
          if (_savedPath != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              _savedPath!,
              style: const TextStyle(color: AppColors.turquoiseLight, fontSize: 12),
            ),
          ],
          if (_warnings.isNotEmpty) ...[
            const SizedBox(height: 10),
            ..._warnings.map(
              (w) => Text(
                '• $w',
                style: const TextStyle(color: AppColors.warning, fontSize: 12),
              ),
            ),
          ],
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _running ? null : _startExport,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Render va yuklab olish'),
          ),
        ],
      ),
    );
  }
}
