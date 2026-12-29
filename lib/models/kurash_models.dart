class LocalVideoInfo {
  const LocalVideoInfo({
    required this.localPath,
    required this.fileName,
    this.sizeBytes,
    this.remoteVideoId,
  });

  final String localPath;
  final String fileName;
  final int? sizeBytes;
  final String? remoteVideoId;

  LocalVideoInfo copyWith({String? remoteVideoId}) {
    return LocalVideoInfo(
      localPath: localPath,
      fileName: fileName,
      sizeBytes: sizeBytes,
      remoteVideoId: remoteVideoId ?? this.remoteVideoId,
    );
  }
}

class ThrowEvent {
  const ThrowEvent({
    required this.id,
    required this.startSec,
    required this.endSec,
    required this.clipStartSec,
    required this.clipEndSec,
    required this.category,
    required this.confidence,
    this.isSuccessful = true,
    this.reviewStatus = 'pending_review',
  });

  final String id;
  final double startSec;
  final double endSec;
  final double clipStartSec;
  final double clipEndSec;
  final String category;
  final double confidence;
  final bool isSuccessful;
  final String reviewStatus;

  factory ThrowEvent.fromJson(Map<String, dynamic> json) {
    final s = (json['start_sec'] as num?)?.toDouble() ?? 0.0;
    final e = (json['end_sec'] as num?)?.toDouble() ?? (s + 2.0);
    return ThrowEvent(
      id: json['id']?.toString() ?? 'evt',
      startSec: s,
      endSec: e,
      clipStartSec: (json['clip_start_sec'] as num?)?.toDouble() ??
          ((s - 3.0) < 0 ? 0.0 : (s - 3.0)),
      clipEndSec: (json['clip_end_sec'] as num?)?.toDouble() ?? (e + 3.0),
      category: json['category']?.toString() ?? 'throw',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      isSuccessful: json['is_successful'] != false,
      reviewStatus: json['review_status']?.toString() ?? 'pending_review',
    );
  }
}

class MotionPresetBuilder {
  static Map<String, dynamic> buildSpec({
    String aspectRatio = '9:16',
    String colorPreset = 'natural',
    bool slowMoEnabled = false,
    double slowMoSpeed = 0.5,
    bool replayEnabled = false,
    bool cameraShakeEnabled = false,
    bool flashEnabled = false,
    String? impactSfx,
    String titleText = '',
  }) {
    return {
      'aspect_ratio': aspectRatio,
      'color_preset': colorPreset,
      'playback_speed': 1.0,
      'transition_in': 'fade',
      'transition_out': 'fade',
      'trim_adjust': {
        'pre_roll_delta_sec': 0.0,
        'post_roll_delta_sec': 0.0,
      },
      'slow_mo': {
        'enabled': slowMoEnabled,
        'speed': slowMoSpeed,
        'lead_sec': 0.4,
        'tail_sec': 0.5,
      },
      'replay': {
        'enabled': replayEnabled,
        'count': replayEnabled ? 1 : 0,
        'speed': 0.5,
      },
      'camera_shake': {
        'enabled': cameraShakeEnabled,
        'intensity': 0.55,
        'duration_sec': 0.25,
      },
      'flash_on_impact': {
        'enabled': flashEnabled,
        'color': 'gold',
        'duration_sec': 0.14,
      },
      'audio': {
        'keep_original': true,
        'impact_sfx': impactSfx,
        'impact_sfx_volume': 0.8,
      },
      'overlay': {
        'title_text': titleText.trim().isEmpty ? null : titleText.trim(),
      },
    };
  }
}
