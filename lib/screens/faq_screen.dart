import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../models/faq_data.dart';

/// Help & FAQ: searchable questions and answers, grouped by topic. Shows the
/// FAQ that ships with the app at once (works offline), then replaces it with
/// the server's current FAQ when [loader] succeeds. Ends with a way to reach
/// support.
class FaqScreen extends StatefulWidget {
  final VoidCallback? onBack;

  /// Opens Contact support. Null hides the "still need help" shortcuts.
  final VoidCallback? onContactSupport;

  /// Opens Plans and usage (used by the "Plans" answers). Optional.
  final VoidCallback? onOpenPlans;

  /// Loads the server's FAQ (GET /api/faq). Null = only the bundled FAQ.
  final Future<List<FaqItem>> Function()? loader;
  const FaqScreen({
    super.key,
    this.onBack,
    this.onContactSupport,
    this.onOpenPlans,
    this.loader,
  });

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final _search = TextEditingController();
  List<FaqItem> _all = kFaqItems;

  @override
  void initState() {
    super.initState();
    _loadFromServer();
  }

  /// A failure or an empty answer keeps the bundled FAQ: help must always work.
  Future<void> _loadFromServer() async {
    final load = widget.loader;
    if (load == null) return;
    try {
      final fresh = await load();
      if (mounted && fresh.isNotEmpty) setState(() => _all = fresh);
    } catch (_) {}
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<FaqItem> get _matches {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return [
      for (final i in _all)
        if (i.question.toLowerCase().contains(q) ||
            i.answer.toLowerCase().contains(q) ||
            i.category.toLowerCase().contains(q))
          i,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = _matches;
    final categories = <String>[];
    for (final i in items) {
      if (!categories.contains(i.category)) categories.add(i.category);
    }

    return FormaScaffold(
      body: Column(
        children: [
          FormaSubHeader(title: 'Help & FAQ'.tr, onBack: widget.onBack),
          Expanded(
            child: FormaMaxWidth(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  FormaTextField(
                    label: 'SEARCH',
                    hint: 'Search help topics',
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 20),
                  if (items.isEmpty)
                    SizedBox(
                      height: 320,
                      child: FormaEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching answers'.tr,
                        message: widget.onContactSupport == null
                            ? 'Try different words.'.tr
                            : 'Try different words, or ask our team.'.tr,
                        actionLabel: widget.onContactSupport == null
                            ? null
                            : 'Contact support'.tr,
                        onAction: widget.onContactSupport,
                      ),
                    )
                  else
                    for (final c in categories) ...[
                      FormaSectionLabel(c),
                      const SizedBox(height: 10),
                      for (final i in items.where((x) => x.category == c)) ...[
                        _FaqTile(
                          key: ValueKey(i.question),
                          item: i,
                          startOpen: _search.text.trim().isNotEmpty,
                        ),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 12),
                    ],
                  if (widget.onContactSupport != null && items.isNotEmpty)
                    FormaMenuTile(
                      icon: Icons.support_agent_rounded,
                      title: 'Still need help?',
                      subtitle: 'Contact support',
                      onTap: widget.onContactSupport,
                    ),
                  if (widget.onOpenPlans != null) ...[
                    const SizedBox(height: 12),
                    FormaMenuTile(
                      icon: Icons.workspace_premium_rounded,
                      title: 'Plans and usage',
                      subtitle: 'Compare plans, see your AI allowance',
                      onTap: widget.onOpenPlans,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatefulWidget {
  final FaqItem item;
  final bool startOpen;
  const _FaqTile({super.key, required this.item, this.startOpen = false});

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  late bool _open = widget.startOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => setState(() => _open = !_open),
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.item.question,
                      style: formaText(
                        16,
                        FontWeight.w800,
                        AppColors.textPrimary,
                        h: 1.3,
                      ),
                    ),
                  ),
                  Icon(
                    _open
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              if (_open) ...[
                const SizedBox(height: 10),
                Text(
                  widget.item.answer,
                  style: formaText(
                    15,
                    FontWeight.w400,
                    AppColors.textMuted,
                    h: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
