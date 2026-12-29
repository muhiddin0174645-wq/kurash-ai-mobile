import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/server_config_store.dart';
import '../services/api_client.dart';
import '../services/project_store.dart';
import '../theme/app_theme.dart';

class ServerSettingsScreen extends StatefulWidget {
  const ServerSettingsScreen({super.key});

  @override
  State<ServerSettingsScreen> createState() => _ServerSettingsScreenState();
}

class _ServerSettingsScreenState extends State<ServerSettingsScreen> {
  final _store = ServerConfigStore();
  final _urlCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();

  bool _loading = true;
  bool _busy = false;
  bool _hideKey = true;
  String? _statusMsg;
  bool _statusOk = false;

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    final cfg = await _store.load();
    if (!mounted) return;
    _urlCtrl.text = cfg.baseUrl;
    _keyCtrl.text = cfg.apiKey;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final err = ServerConfigStore.validateUrl(_urlCtrl.text);
    if (err != null) {
      setState(() {
        _statusOk = false;
        _statusMsg = err;
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMsg = 'Server tekshirilmoqda...';
    });

    final probe = ApiClient(
      baseUrl: _urlCtrl.text,
      apiKey: _keyCtrl.text,
    );

    try {
      final res = await probe.checkServerReady();
      if (!mounted) return;
      final checks = res['checks'];
      final db = checks is Map ? (checks['database']?.toString() ?? 'ok') : 'ok';
      final aiMode = res['ai_mode']?.toString() ?? 'noma’lum';
      final motionMode = res['motion_mode']?.toString() ?? 'noma’lum';
      final ok = res['status'] == 'ready' || res['status'] == 'ok';
      setState(() {
        _busy = false;
        _statusOk = ok;
        _statusMsg =
            'Ulandi! Status: ${res['status']} • DB: $db • AI: $aiMode • Motion: $motionMode';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusOk = false;
        _statusMsg = 'Ulanib bo‘lmadi: ${e.message}';
      });
    }
  }

  Future<void> _save() async {
    final err = ServerConfigStore.validateUrl(_urlCtrl.text);
    if (err != null) {
      setState(() {
        _statusOk = false;
        _statusMsg = err;
      });
      return;
    }

    setState(() => _busy = true);
    try {
      final saved = await _store.save(
        baseUrl: _urlCtrl.text,
        apiKey: _keyCtrl.text,
      );
      if (!mounted) return;
      context.read<ProjectStore>().setServerConnection(
            baseUrl: saved.baseUrl,
            apiKey: saved.apiKey,
            isOnline: _statusOk ? true : null,
            statusLabel: _statusOk ? 'Online' : 'Saqlangan',
          );
      setState(() {
        _busy = false;
        _statusOk = true;
        _statusMsg = 'Online server sozlamalari saqlandi.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusOk = false;
        _statusMsg = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Online server sozlamalari')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: AppColors.navyCard,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _urlCtrl,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Server URL (HTTPS)',
                            hintText: 'https://api.your-domain.uz',
                            prefixIcon: Icon(Icons.public_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _keyCtrl,
                          obscureText: _hideKey,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: 'API Key',
                            prefixIcon: const Icon(Icons.vpn_key_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _hideKey
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                              ),
                              onPressed: () =>
                                  setState(() => _hideKey = !_hideKey),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (_statusMsg != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.navyCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _statusOk
                            ? AppColors.turquoiseLight
                            : AppColors.warning,
                      ),
                    ),
                    child: Text(
                      _statusMsg!,
                      style: TextStyle(
                        color: _statusOk
                            ? AppColors.turquoiseLight
                            : AppColors.warning,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _testConnection,
                  icon: const Icon(Icons.wifi_tethering_rounded),
                  label: const Text('Ulanishni tekshirish'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _save,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Saqlash va ulash'),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Maslahat: Cloudflare Tunnel manzili qayta ishga tushganda '
                  'o‘zgarsa, APK ni qayta yig‘ish shart emas — yangi URL ni shu '
                  'yerga yozib Saqlash tugmasini bosing.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
    );
  }
}
