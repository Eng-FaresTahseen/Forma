import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/coach_models.dart';

/// More > AI key. Optional: use your own Google Gemini key instead of the
/// shared one. With your own key the app's daily limit no longer applies to
/// you (Google's limits on your key do), and you can remove it at any time.
///
/// The screen never touches the network itself: [onLoad], [onSave] and
/// [onRemove] do the work and throw [ApiException] with a readable message.
class AiKeyScreen extends StatefulWidget {
  final Future<AiKeyStatus> Function() onLoad;
  final Future<AiKeyStatus> Function(String key) onSave;
  final Future<AiKeyStatus> Function() onRemove;
  final VoidCallback? onBack;

  const AiKeyScreen({
    super.key,
    required this.onLoad,
    required this.onSave,
    required this.onRemove,
    this.onBack,
  });

  @override
  State<AiKeyScreen> createState() => _AiKeyScreenState();
}

class _AiKeyScreenState extends State<AiKeyScreen> {
  static const _studioUrl = 'aistudio.google.com/apikey';

  final _key = TextEditingController();
  AiKeyStatus? _status;
  bool _loading = true;
  bool _busy = false;
  String? _loadError;
  String? _fieldError;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final s = await widget.onLoad();
      if (!mounted) return;
      setState(() {
        _status = s;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = e.message;
        });
      }
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      setState(() {
        _key.text = text;
        _fieldError = null;
      });
    }
  }

  Future<void> _save() async {
    final text = _key.text.trim();
    if (text.isEmpty) {
      setState(() => _fieldError = 'Paste your Gemini key first'.tr);
      return;
    }
    setState(() {
      _busy = true;
      _fieldError = null;
      _notice = null;
    });
    try {
      final s = await widget.onSave(text);
      if (!mounted) return;
      _key.clear(); // the key is not kept on screen after saving
      setState(() {
        _status = s;
        _busy = false;
        _notice = 'Your key is saved. The app\'s daily limit no longer applies to you.'.tr;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _fieldError = e.message;
        });
      }
    }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remove your key?'.tr),
        content: Text(
          'Shafeq and meal estimates will use the shared key again, with '
          'the daily limit. Your key is deleted from our server.'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Remove'.tr),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _fieldError = null;
      _notice = null;
    });
    try {
      final s = await widget.onRemove();
      if (!mounted) return;
      setState(() {
        _status = s;
        _busy = false;
        _notice = 'Your key was removed. You are using the shared key again.'.tr;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _fieldError = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    return FormaScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Row(
            children: [
              FormaSquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: widget.onBack ?? () => Navigator.maybePop(context),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'AI key'.tr,
                    style: formaText(
                      20,
                      FontWeight.w800,
                      AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 20),

          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_loadError != null) ...[
            FormaErrorBanner(_loadError!),
            const SizedBox(height: 14),
            FormaSecondaryButton(label: 'Try again', onTap: _load),
          ] else if (s != null) ...[
            if (_notice != null) ...[
              _Notice(_notice!),
              const SizedBox(height: 14),
            ],

            FormaPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.hasOwnKey
                        ? l10n('You are using your own key (ends in ${s.hint.replaceAll('.', '')})', 'أنت تستخدم مفتاحك الخاص (ينتهي بـ ${s.hint.replaceAll('.', '')})')
                        : 'You are using the shared key'.tr,
                    style: formaText(
                      17,
                      FontWeight.w800,
                      AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.hasOwnKey
                        ? 'The app\'s daily AI limit does not apply to you. '
                              'Google\'s own limits on your key do. If Google says '
                              'your key is out of quota, Shafeq tells you how '
                              'long to wait.'.tr
                        : 'Everyone on the shared key has a daily AI allowance. '
                              'If you want no daily limit from the app, add your own '
                              'free Gemini key. It is optional.'.tr,
                    style: formaText(
                      14,
                      FontWeight.w400,
                      AppColors.textMuted,
                      h: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (!s.enabled)
              const FormaErrorBanner(
                'Using your own key is not available on this server.',
              )
            else ...[
              const FormaSectionLabel('How to get a key'),
              const SizedBox(height: 10),
              FormaPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Open Google AI Studio in a browser.\n'
                      '2. Sign in with a Google account and create an API key.\n'
                      '3. Copy it and paste it below.'.tr,
                      style: formaText(
                        14,
                        FontWeight.w400,
                        AppColors.textPrimary,
                        h: 1.45,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: 'https://$_studioUrl'),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Link copied'.tr)),
                        );
                      },
                      child: Row(
                        children: [
                          const Icon(
                            Icons.copy_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _studioUrl,
                            style: formaText(
                              14,
                              FontWeight.w800,
                              AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              FormaSectionLabel(
                s.hasOwnKey ? 'Replace your key' : 'Add your key',
              ),
              const SizedBox(height: 10),
              FormaPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FormaTextField(
                      label: 'GEMINI API KEY',
                      hint: 'Paste your key',
                      controller: _key,
                      obscureText: true,
                      errorText: _fieldError,
                      enabled: !_busy,
                      onChanged: (_) => setState(() => _fieldError = null),
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FormaSecondaryButton(
                            label: 'Paste',
                            onTap: _busy ? null : _paste,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FormaPrimaryButton(
                            label: s.hasOwnKey ? 'Replace key' : 'Save key',
                            loading: _busy,
                            onTap: _busy ? null : _save,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your key is sent securely to our server, checked with '
                      'Google and stored encrypted. It is never shown again '
                      'and never kept on this phone.'.tr,
                      style: formaText(
                        12,
                        FontWeight.w400,
                        AppColors.textMuted,
                        h: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (s.hasOwnKey) ...[
                const SizedBox(height: 18),
                FormaSecondaryButton(
                  label: 'Remove my key',
                  onTap: _busy ? null : _remove,
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final String message;
  const _Notice(this.message);

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.primaryGlow,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.primaryBorder),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.primary,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: formaText(14, FontWeight.w600, AppColors.textPrimary),
          ),
        ),
      ],
    ),
  );
}
