import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/group_models.dart';
import '../models/user_model.dart';
import '../state/groups_controller.dart';
import '../state/load_status.dart';

String _fmt(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// Gym Crew: a private group of friends with a points leaderboard.
///
/// A crew is joined with a secret code the owner shares (not with someone's
/// public id). Everything comes from [controller] (/api/groups/*).
class GroupsScreen extends StatelessWidget {
  final GroupsController controller;
  final VoidCallback? onBack;

  const GroupsScreen({super.key, required this.controller, this.onBack});

  Future<void> _run(BuildContext context, Future<void> Function() job) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await job();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _create(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _InputSheet(
      title: 'Create a crew'.tr,
      subtitle: 'Pick a name. You get a code to share with friends.'.tr,
      label: 'CREW NAME'.tr,
      hint: 'e.g. Iron Squad'.tr,
      button: 'Create crew'.tr,
      capitalization: TextCapitalization.words,
      validate: (v) => v.trim().length < 2 ? 'Enter a crew name'.tr : null,
      onSubmit: controller.create,
    ),
  );

  void _join(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _InputSheet(
      title: 'Join a crew'.tr,
      subtitle: 'Enter the code your friend shared.'.tr,
      label: 'CREW CODE'.tr,
      hint: 'e.g. K7Q2-9XMA'.tr,
      button: 'Join crew'.tr,
      capitalization: TextCapitalization.characters,
      validate: (v) => v.trim().length < 4 ? 'Enter the crew code'.tr : null,
      onSubmit: controller.join,
    ),
  );

  void _invite(BuildContext context, Crew crew) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _InviteSheet(crew: crew),
  );

  Future<void> _leave(BuildContext context, Crew crew) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n('Leave ${crew.name}?', 'مغادرة ${crew.name}؟')),
        content: Text('You will disappear from its leaderboard.'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Stay'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Leave'.tr),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await _run(context, controller.leave);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final crew = controller.selected;
    final board = controller.board;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Row(
          children: [
            FormaSquareIconButton(
              icon: Icons.arrow_back_ios_new_rounded,
              onTap: onBack ?? () => Navigator.maybePop(context),
            ),
            Expanded(
              child: Center(
                child: Text(
                  'Gym Crew'.tr,
                  style: formaText(20, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
            ),
            if (crew != null)
              FormaSquareIconButton(
                icon: Icons.logout_rounded,
                onTap: () => _leave(context, crew),
              )
            else
              const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 16),
        if (crew != null) ...[
          FormaPageTitle(
            crew.name,
            subtitle:
                l10n('${crew.memberCount} ${crew.memberCount == 1 ? 'member' : 'members'}', '${crew.memberCount} ${crew.memberCount == 1 ? 'عضو' : 'أعضاء'}'),
          ),
          const SizedBox(height: 16),
        ],
        if (controller.status == LoadStatus.loading && crew == null)
          const Padding(
            padding: EdgeInsets.only(top: 80),
            child: FormaLoading(label: 'Loading your crew'),
          )
        else if (controller.status == LoadStatus.error && crew == null)
          FormaRetryBanner(
            message: controller.error ?? 'Could not load your crew.',
            onRetry: controller.load,
          )
        else if (crew == null)
          _EmptyState(
            onCreate: () => _create(context),
            onJoin: () => _join(context),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final r in GroupsController.ranges)
                      FormaPill(
                        dense: true,
                        label: r,
                        selected: r == controller.range,
                        onTap: () => controller.setRange(r),
                      ),
                  ],
                ),
              ),
              _InviteButton(onTap: () => _invite(context, crew)),
            ],
          ),
          const SizedBox(height: 16),
          if (board == null || board.entries.isEmpty)
            FormaPanel(
              child: Text(
                'No points yet. Finish a workout to get on the board.'.tr,
                style: TextStyle(color: AppColors.textMuted, fontSize: 16),
              ),
            )
          else ...[
            _Podium(entries: board.entries.take(3).toList()),
            const SizedBox(height: 12),
            for (final e in board.entries.skip(3)) ...[
              _RankRow(entry: e),
              const SizedBox(height: 10),
            ],
          ],
          if (board?.challenge != null) ...[
            const SizedBox(height: 6),
            FormaPanel(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FormaSectionLabel('WEEKLY CHALLENGE'),
                        const SizedBox(height: 6),
                        Text(
                          board!.challenge!.title,
                          style: formaText(
                            20,
                            FontWeight.w800,
                            AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${board.challenge!.done}/${board.challenge!.goal}',
                    style: formaText(34, FontWeight.w800, AppColors.primary),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          FormaSecondaryButton(
            label: 'Join or create another crew',
            onTap: () => _join(context),
          ),
        ],
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onJoin;
  const _EmptyState({required this.onCreate, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      highlighted: true,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.groups_rounded, color: AppColors.primary, size: 40),
          const SizedBox(height: 12),
          Text(
            'You are not in a crew yet'.tr,
            style: formaText(22, FontWeight.w800, AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Create a crew and share its code, or join a friend with theirs. Every finished workout earns points.'.tr,
            style: formaText(15, FontWeight.w400, AppColors.textMuted, h: 1.4),
          ),
          const SizedBox(height: 18),
          FormaPrimaryButton(label: 'Create a crew', onTap: onCreate),
          const SizedBox(height: 12),
          FormaSecondaryButton(label: 'Join with a code', onTap: onJoin),
        ],
      ),
    );
  }
}

class _InviteButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _InviteButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Text(
            'Invite'.tr,
            style: formaText(15, FontWeight.w800, AppColors.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  /// Sorted by rank (1st first). Shown as 2nd | 1st | 3rd.
  final List<LeaderboardEntry> entries;
  const _Podium({required this.entries});

  @override
  Widget build(BuildContext context) {
    LeaderboardEntry? at(int i) => i < entries.length ? entries[i] : null;
    final slots = <(LeaderboardEntry?, double)>[
      (at(1), 165), // 2nd
      (at(0), 200), // 1st
      (at(2), 130), // 3rd
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: FormaPanel(
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final s in slots)
              Expanded(
                child: s.$1 == null
                    ? const SizedBox.shrink()
                    : _PodiumSlot(entry: s.$1!, barHeight: s.$2),
              ),
          ],
        ),
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  final LeaderboardEntry entry;
  final double barHeight;
  const _PodiumSlot({required this.entry, required this.barHeight});

  @override
  Widget build(BuildContext context) {
    final you = entry.isYou;
    final size = you ? 60.0 : 48.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: you ? AppColors.primary : AppColors.surfaceHigh,
            shape: BoxShape.circle,
          ),
          child: Text(
            initialsFor(entry.name),
            style: formaText(
              you ? 20 : 16,
              FontWeight.w800,
              you ? AppColors.onPrimary : AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            you ? 'You'.tr : entry.name,
            style: formaText(
              you ? 20 : 17,
              FontWeight.w700,
              AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          _fmt(entry.points),
          style: formaText(14, FontWeight.w400, AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          height: barHeight,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            color: you ? null : AppColors.surfaceHigh,
            gradient: you
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.primary, AppColors.highlightTop],
                  )
                : null,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Text(
            '${entry.rank}',
            style: formaText(
              22,
              FontWeight.w800,
              you ? AppColors.onPrimary : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  final LeaderboardEntry entry;
  const _RankRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final you = entry.isYou;
    final fg = you ? AppColors.onPrimary : AppColors.textPrimary;
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: you ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: you ? null : Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '${entry.rank}',
              style: formaText(18, FontWeight.w700, fg),
            ),
          ),
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: you ? AppColors.onPrimary : AppColors.surfaceHigh,
              shape: BoxShape.circle,
            ),
            child: Text(
              initialsFor(entry.name),
              style: formaText(
                13,
                FontWeight.w800,
                you ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              you ? 'You'.tr : entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: formaText(18, FontWeight.w700, fg),
            ),
          ),
          Text(
            l10n('${_fmt(entry.points)} pts', '${_fmt(entry.points)} نقطة'),
            style: formaText(18, FontWeight.w800, fg),
          ),
        ],
      ),
    );
  }
}

class _SheetFrame extends StatelessWidget {
  final List<Widget> children;
  const _SheetFrame({required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.track,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// One text field + button. Used for "Create crew" and "Join crew". Stays
/// open and shows the server's message if the request fails.
class _InputSheet extends StatefulWidget {
  final String title, subtitle, label, hint, button;
  final TextCapitalization capitalization;
  final String? Function(String) validate;
  final Future<void> Function(String) onSubmit;
  const _InputSheet({
    required this.title,
    required this.subtitle,
    required this.label,
    required this.hint,
    required this.button,
    required this.capitalization,
    required this.validate,
    required this.onSubmit,
  });

  @override
  State<_InputSheet> createState() => _InputSheetState();
}

class _InputSheetState extends State<_InputSheet> {
  final _c = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final err = widget.validate(_c.text);
    if (err != null) return setState(() => _error = err);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_c.text);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      children: [
        Text(
          widget.title,
          style: formaText(24, FontWeight.w800, AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          widget.subtitle,
          style: formaText(15, FontWeight.w400, AppColors.textMuted),
        ),
        const SizedBox(height: 18),
        FormaSectionLabel(widget.label),
        const SizedBox(height: 8),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: _c,
            autofocus: true,
            textCapitalization: widget.capitalization,
            maxLength: 40,
            onSubmitted: (_) => _submit(),
            style: formaText(16, FontWeight.w500, AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: formaText(16, FontWeight.w400, AppColors.textMuted),
              counterText: '',
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          FormaErrorBanner(_error!),
        ],
        const SizedBox(height: 20),
        FormaPrimaryButton(
          label: widget.button,
          loading: _busy,
          onTap: _busy ? null : _submit,
        ),
      ],
    );
  }
}

/// Shows the crew's join code to share.
class _InviteSheet extends StatelessWidget {
  final Crew crew;
  const _InviteSheet({required this.crew});

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      children: [
        Text(
          l10n('Invite to ${crew.name}', 'ادعُ إلى ${crew.name}'),
          style: formaText(24, FontWeight.w800, AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          'Friends enter this code in Gym Crew > Join with a code.'.tr,
          style: formaText(15, FontWeight.w400, AppColors.textMuted),
        ),
        const SizedBox(height: 18),
        FormaPanel(
          highlighted: true,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    crew.joinCode,
                    style: formaText(
                      30,
                      FontWeight.w800,
                      AppColors.primary,
                      ls: 3,
                    ),
                  ),
                ),
              ),
              FormaSquareIconButton(
                icon: Icons.copy_rounded,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: crew.joinCode));
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Code copied'.tr)));
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
