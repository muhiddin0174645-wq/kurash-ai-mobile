import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/utils/formatters.dart';
import '../models/kurash_models.dart';
import '../services/api_client.dart';
import '../services/project_store.dart';
import '../theme/app_theme.dart';
import 'export_screen.dart';
import 'server_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();
  final _manualStartCtrl = TextEditingController(text: '0');
  final _manualEndCtrl = TextEditingController(text: '15');

  Timer? _analysisTimer;
  bool _uploading = false;
  double _uploadProgress = 0.0;
  bool _analyzing = false;
  double _analysisProgress = 0.0;
  String? _bannerMsg;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProjectStore>().pingServer();
    });
  }

  @override
  void dispose() {
    _analysisTimer?.cancel();
    _manualStartCtrl.dispose();
    _manualEndCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    int? sizeBytes;
    try {
      sizeBytes = await File(picked.path).length();
    } catch (_) {
      sizeBytes = null;
    }
    if (!mounted) return;
    context.read<ProjectStore>().setLocalVideo(
          localPath: picked.path,
          fileName: picked.name,
          sizeBytes: sizeBytes,
        );
    setState(() {
      _uploadProgress = 0.0;
      _analysisProgress = 0.0;
      _bannerMsg = 'Video tanlandi. Endi serverga yuklang.';
    });
  }

  Future<void> _uploadVideo() async {
    final store = context.read<ProjectStore>();
    final video = store.video;
    if (video == null) {
      setState(() => _bannerMsg = 'Avval galereyadan kurash videosini tanlang.');
      return;
    }

    setState(() {
      _uploading = true;
      _uploadProgress = 0.0;
      _bannerMsg = 'Video serverga yuklanmoqda...';
    });

    try {
      final res = await store.api.uploadVideo(
        filePath: video.localPath,
        fileName: video.fileName,
        onSendProgress: (sent, total) {
          if (!mounted || total <= 0) return;
          setState(() => _uploadProgress = sent / total);
        },
      );
      if (!mounted) return;
      final vid = res['video_id']?.toString();
      if (vid == null || vid.isEmpty) {
        setState(() {
          _uploading = false;
          _bannerMsg = 'Server video_id qaytarmadi.';
        });
        return;
      }
      store.setRemoteVideoId(vid);
      setState(() {
        _uploading = false;
        _uploadProgress = 1.0;
        _bannerMsg = 'Yuklandi (ID: $vid). AI tahlil yoki to‘g‘ridan-to‘g‘ri eksportni boshlang.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _bannerMsg = 'Yuklash xatosi: ${e.message}';
      });
    }
  }

  Future<void> _startAnalysis() async {
    final store = context.read<ProjectStore>();
    final remoteId = store.video?.remoteVideoId;
    if (remoteId == null || remoteId.isEmpty) {
      setState(() => _bannerMsg = 'Avval videoni serverga yuklang.');
      return;
    }

    setState(() {
      _analyzing = true;
      _analysisProgress = 0.0;
      _bannerMsg = 'AI tahlil boshlanmoqda...';
    });

    try {
      final res = await store.api.startAnalysis(remoteId);
      final jobId = res['job_id']?.toString();
      if (jobId == null || jobId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _analyzing = false;
          _bannerMsg = 'Server job_id qaytarmadi.';
        });
        return;
      }
      _pollAnalysis(jobId);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _bannerMsg = 'Tahlil boshlanmadi: ${e.message}';
      });
    }
  }

  void _pollAnalysis(String jobId) {
    _analysisTimer?.cancel();
    _analysisTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!mounted) {
        _analysisTimer?.cancel();
        return;
      }
      final store = context.read<ProjectStore>();
      try {
        final data = await store.api.getAnalysisJob(jobId);
        if (!mounted) return;
        final status = data['status']?.toString() ?? 'unknown';
        final progress = (data['progress'] as num?)?.toDouble() ?? 0.0;
        final statusMsg = data['status_message']?.toString();

        setState(() {
          _analysisProgress = progress;
          _bannerMsg = statusMsg ?? 'AI tahlil: $status (${Formatters.percent(progress)})';
        });

        if (status == 'completed') {
          _analysisTimer?.cancel();
          final rawEvents = data['events'];
          final parsed = <ThrowEvent>[];
          if (rawEvents is List) {
            for (final item in rawEvents) {
              if (item is Map<String, dynamic>) {
                parsed.add(ThrowEvent.fromJson(item));
              } else if (item is Map) {
                parsed.add(ThrowEvent.fromJson(Map<String, dynamic>.from(item)));
              }
            }
          }
          store.setAnalysisResult(
            newEvents: parsed,
            isExperimental: data['is_experimental'] == true,
            statusMessage: statusMsg,
          );
          setState(() {
            _analyzing = false;
            _bannerMsg = '${parsed.length} ta epizod topildi.';
          });
        } else if (status == 'failed') {
          _analysisTimer?.cancel();
          setState(() {
            _analyzing = false;
            _bannerMsg = data['error_message']?.toString() ?? 'AI tahlil muvaffaqiyatsiz tugadi.';
          });
        }
      } on ApiException catch (e) {
        _analysisTimer?.cancel();
        if (mounted) {
          setState(() {
            _analyzing = false;
            _bannerMsg = 'Tahlil polling xatosi: ${e.message}';
          });
        }
      }
    });
  }

  void _openManualExport() {
    final s = double.tryParse(_manualStartCtrl.text.trim()) ?? 0.0;
    final e = double.tryParse(_manualEndCtrl.text.trim()) ?? 15.0;
    if (e <= s) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tugash soniyasi boshlanishdan katta bo‘lishi kerak.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExportScreen(clipStartSec: s, clipEndSec: e),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ProjectStore>();
    final video = store.video;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kurash AI'),
        actions: [
          IconButton(
            tooltip: 'Serverni tekshirish',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => store.pingServer(),
          ),
          IconButton(
            tooltip: 'Online server sozlamalari',
            icon: Icon(
              store.serverOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
              color: store.serverOnline ? AppColors.turquoiseLight : AppColors.warning,
            ),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ServerSettingsScreen()),
              );
              if (mounted) store.pingServer();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.navyCard,
            child: ListTile(
              leading: Icon(
                store.serverOnline ? Icons.public_rounded : Icons.dns_rounded,
                color: store.serverOnline ? AppColors.turquoiseLight : AppColors.warning,
              ),
              title: Text(
                store.serverOnline ? 'Server ulangan' : 'Server ulanmagan',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${store.api.currentBaseUrl}\n${store.serverStatusLabel}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ServerSettingsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.navyCard,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '1. Kurash videosini tanlash va yuklash',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  if (video != null) ...[
                    Text(
                      video.fileName,
                      style: const TextStyle(color: AppColors.turquoiseLight),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Hajm: ${Formatters.fileSize(video.sizeBytes)}'
                      '${video.remoteVideoId != null ? ' • Server ID: ${video.remoteVideoId}' : ''}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_uploading) ...[
                    LinearProgressIndicator(value: _uploadProgress > 0 ? _uploadProgress : null),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _uploading ? null : _pickVideo,
                          icon: const Icon(Icons.video_library_rounded),
                          label: const Text('Tanlash'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: (_uploading || video == null) ? null : _uploadVideo,
                          icon: const Icon(Icons.cloud_upload_rounded),
                          label: const Text('Yuklash'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.navyCard,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '2. AI tashlash tahlili',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  if (_analyzing) ...[
                    LinearProgressIndicator(value: _analysisProgress > 0 ? _analysisProgress : null),
                    const SizedBox(height: 8),
                  ],
                  ElevatedButton.icon(
                    onPressed: (_analyzing || video?.remoteVideoId == null) ? null : _startAnalysis,
                    icon: const Icon(Icons.psychology_rounded),
                    label: Text(_analyzing ? 'Tahlil qilinmoqda...' : 'Tashlashlarni aniqlash'),
                  ),
                  if (store.events.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    if (store.isExperimentalAnalysis)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Eslatma: Eksperimental AI rejimi faol.',
                          style: TextStyle(color: AppColors.warning, fontSize: 12),
                        ),
                      ),
                    ...store.events.map((ev) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppColors.navySurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ListTile(
                          title: Text(Formatters.throwCategoryUz(ev.category)),
                          subtitle: Text(
                            '${Formatters.duration(ev.clipStartSec)} – ${Formatters.duration(ev.clipEndSec)} • Ishonch: ${Formatters.percent(ev.confidence)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          trailing: const Icon(Icons.movie_creation_rounded, color: AppColors.turquoiseLight),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ExportScreen(
                                clipStartSec: ev.clipStartSec,
                                clipEndSec: ev.clipEndSec,
                                eventId: ev.id,
                                eventStartSec: ev.startSec,
                                eventEndSec: ev.endSec,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.navyCard,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '3. Qo‘lda klip eksport (sekundlarda)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualStartCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Boshlanish (s)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _manualEndCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Tugash (s)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _openManualExport,
                    icon: const Icon(Icons.cut_rounded),
                    label: const Text('Motion Prompt va Eksportga o‘tish'),
                  ),
                ],
              ),
            ),
          ),
          if (_bannerMsg != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.navySurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                _bannerMsg!,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
