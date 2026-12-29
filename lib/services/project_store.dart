import 'package:flutter/foundation.dart';

import '../core/config/server_config_store.dart';
import '../models/kurash_models.dart';
import 'api_client.dart';

class ProjectStore extends ChangeNotifier {
  ProjectStore({required this.api});

  final ApiClient api;

  LocalVideoInfo? video;
  List<ThrowEvent> events = const [];
  bool serverOnline = false;
  String serverStatusLabel = 'Tekshirilmagan';
  bool isExperimentalAnalysis = false;
  String? analysisStatusMessage;

  Future<void> loadSavedServerConfig() async {
    final cfg = await ServerConfigStore().load();
    api.updateConnection(baseUrl: cfg.baseUrl, apiKey: cfg.apiKey);
    notifyListeners();
  }

  void setServerConnection({
    required String baseUrl,
    required String apiKey,
    bool? isOnline,
    String? statusLabel,
  }) {
    api.updateConnection(baseUrl: baseUrl, apiKey: apiKey);
    if (isOnline != null) serverOnline = isOnline;
    if (statusLabel != null) serverStatusLabel = statusLabel;
    notifyListeners();
  }

  Future<bool> pingServer() async {
    try {
      final res = await api.checkServerReady();
      final status = res['status']?.toString() ?? 'ok';
      serverOnline = status == 'ready' || status == 'ok';
      final aiMode = res['ai_mode']?.toString() ?? '';
      serverStatusLabel = serverOnline
          ? (aiMode.isNotEmpty ? 'Online ($aiMode)' : 'Online')
          : 'Server cheklangan ($status)';
      notifyListeners();
      return serverOnline;
    } on ApiException catch (e) {
      serverOnline = false;
      serverStatusLabel = e.message;
      notifyListeners();
      return false;
    }
  }

  void setLocalVideo({
    required String localPath,
    required String fileName,
    int? sizeBytes,
  }) {
    video = LocalVideoInfo(
      localPath: localPath,
      fileName: fileName,
      sizeBytes: sizeBytes,
    );
    events = const [];
    analysisStatusMessage = null;
    notifyListeners();
  }

  void setRemoteVideoId(String videoId) {
    if (video == null) return;
    video = video!.copyWith(remoteVideoId: videoId);
    notifyListeners();
  }

  void setAnalysisResult({
    required List<ThrowEvent> newEvents,
    required bool isExperimental,
    String? statusMessage,
  }) {
    events = newEvents;
    isExperimentalAnalysis = isExperimental;
    analysisStatusMessage = statusMessage;
    notifyListeners();
  }
}
