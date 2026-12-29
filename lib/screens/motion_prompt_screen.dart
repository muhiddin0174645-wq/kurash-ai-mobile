import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kurash_models.dart';
import '../services/api_client.dart';
import '../services/project_store.dart';
import '../theme/app_theme.dart';

class MotionPromptScreen extends StatefulWidget {
  const MotionPromptScreen({
    super.key,
    this.eventId,
    this.initialSpec,
  });

  final String? eventId;
  final Map<String, dynamic>? initialSpec;

  @override
  State<MotionPromptScreen> createState() => _MotionPromptScreenState();
}

class _MotionPromptScreenState extends State<MotionPromptScreen> {
  final _promptCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();

  String _aspectRatio = '9:16';
  String _colorPreset = 'natural';
  bool _slowMo = false;
  bool _replay = false;
  bool _shake = false;
  bool _flash = false;
  String? _sfx;
  bool _parsing = false;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    final spec = widget.initialSpec;
    if (spec != null) {
      _aspectRatio = spec['aspect_ratio']?.toString() ?? '9:16';
      _colorPreset = spec['color_preset']?.toString() ?? 'natural';
      final slowMo = spec['slow_mo'];
      if (slowMo is Map) _slowMo = slowMo['enabled'] == true;
      final replay = spec['replay'];
      if (replay is Map) _replay = replay['enabled'] == true;
      final shake = spec['camera_shake'];
      if (shake is Map) _shake = shake['enabled'] == true;
      final flash = spec['flash_on_impact'];
      if (flash is Map) _flash = flash['enabled'] == true;
      final audio = spec['audio'];
      if (audio is Map) _sfx = audio['impact_sfx']?.toString();
      final overlay = spec['overlay'];
      if (overlay is Map && overlay['title_text'] != null) {
        _titleCtrl.text = overlay['title_text'].toString();
      }
    }
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildCurrentSpec() {
    return MotionPresetBuilder.buildSpec(
      aspectRatio: _aspectRatio,
      colorPreset: _colorPreset,
      slowMoEnabled: _slowMo,
      replayEnabled: _replay,
      cameraShakeEnabled: _shake,
      flashEnabled: _flash,
      impactSfx: _sfx,
      titleText: _titleCtrl.text,
    );
  }

  Future<void> _parseWithServerOrLocal() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) {
      setState(() => _infoMessage = 'Avval prompt yozing (masalan: 9:16 reels, slow-mo, doira zarba).');
      return;
    }

    setState(() {
      _parsing = true;
      _infoMessage = 'Prompt tahlil qilinmoqda...';
    });

    final store = context.read<ProjectStore>();
    try {
      final res = await store.api.parseMotionPrompt(
        prompt: prompt,
        videoId: store.video?.remoteVideoId,
        eventId: widget.eventId,
      );
      if (!mounted) return;
      final spec = res['spec'];
      if (spec is Map<String, dynamic>) {
        Navigator.of(context).pop(spec);
        return;
      }
      setState(() {
        _parsing = false;
        _infoMessage = 'Server kutilmagan format qaytardi. Quyidagi qo‘lda sozlashdan foydalaning.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      _applyQuickLocalKeywords(prompt);
      setState(() {
        _parsing = false;
        _infoMessage = 'Server javob bermadi (${e.message}). Kalit so‘zlar lokal qo‘llandi.';
      });
    }
  }

  void _applyQuickLocalKeywords(String raw) {
    final p = raw.toLowerCase();
    setState(() {
      if (p.contains('16:9')) {
        _aspectRatio = '16:9';
      } else if (p.contains('1:1')) {
        _aspectRatio = '1:1';
      } else if (p.contains('9:16') || p.contains('reels') || p.contains('tiktok')) {
        _aspectRatio = '9:16';
      }
      if (p.contains('dramatik') || p.contains('dramatic')) {
        _colorPreset = 'dramatic_dark';
      } else if (p.contains('oltin') || p.contains('gold')) {
        _colorPreset = 'warm_gold';
      }
      if (p.contains('slow') || p.contains('sekin')) _slowMo = true;
      if (p.contains('replay') || p.contains('takror')) _replay = true;
      if (p.contains('shake') || p.contains('silkin')) _shake = true;
      if (p.contains('flash') || p.contains('chaqn')) _flash = true;
      if (p.contains('doira')) _sfx = 'drum_uzbek';
      if (p.contains('bass')) _sfx = 'bass_hit';
      if (p.contains('whoosh')) _sfx = 'whoosh';
      if (p.contains('boom')) _sfx = 'boom';
    });
  }

  @override
  Widget build(BuildContext context) {
    const colorChoices = <(String, String)>[
      ('natural', 'Tabiiy'),
      ('dramatic_dark', 'Dramatik'),
      ('warm_gold', 'Oltin'),
    ];
    const sfxChoices = <(String?, String)>[
      (null, 'Yo‘q'),
      ('drum_uzbek', 'Doira'),
      ('bass_hit', 'Bass'),
      ('boom', 'Boom'),
      ('whoosh', 'Whoosh'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Motion Prompt uslubi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.navyCard,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'O‘zbek yoki ingliz tilida effekt yozing',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _promptCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'Masalan: 9:16 reels, 0.5x slow-mo, dramatik rang, doira zarba, takror',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _parsing ? null : _parseWithServerOrLocal,
                    icon: const Icon(Icons.auto_fix_high_rounded),
                    label: Text(_parsing ? 'Tahlil qilinmoqda...' : 'Promptni serverda tahlil qilish'),
                  ),
                ],
              ),
            ),
          ),
          if (_infoMessage != null) ...[
            const SizedBox(height: 10),
            Text(_infoMessage!, style: const TextStyle(color: AppColors.warning, fontSize: 12)),
          ],
          const SizedBox(height: 16),
          const Text('Format (Aspect ratio)', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['9:16', '1:1', '16:9'].map((ratio) {
              return ChoiceChip(
                label: Text(ratio),
                selected: _aspectRatio == ratio,
                onSelected: (_) => setState(() => _aspectRatio = ratio),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const Text('Rang uslubi', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: colorChoices.map((item) {
              return ChoiceChip(
                label: Text(item.$2),
                selected: _colorPreset == item.$1,
                onSelected: (_) => setState(() => _colorPreset = item.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Card(
            color: AppColors.navyCard,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('0.5x Slow-mo (zarba nuqtasi)'),
                  value: _slowMo,
                  onChanged: (v) => setState(() => _slowMo = v),
                ),
                SwitchListTile(
                  title: const Text('Takror (Replay 1x)'),
                  value: _replay,
                  onChanged: (v) => setState(() => _replay = v),
                ),
                SwitchListTile(
                  title: const Text('Kamera silkinishi'),
                  value: _shake,
                  onChanged: (v) => setState(() => _shake = v),
                ),
                SwitchListTile(
                  title: const Text('Oltin chaqnash (Flash)'),
                  value: _flash,
                  onChanged: (v) => setState(() => _flash = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text('Zarba ovoz effekti (SFX)', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: sfxChoices.map((item) {
              return ChoiceChip(
                label: Text(item.$2),
                selected: _sfx == item.$1,
                onSelected: (_) => setState(() => _sfx = item.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Video ustidagi sarlavha (ixtiyoriy)',
              hintText: 'Masalan: Final brasoki — @olimp_sari',
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(_buildCurrentSpec()),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Uslubni qo‘llash'),
          ),
        ],
      ),
    );
  }
}
