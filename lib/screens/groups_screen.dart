import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class CrewEntry {
  final int rank;
  final String initials;
  final String name;
  final int points;
  final bool isYou;
  const CrewEntry(this.rank, this.initials, this.name, this.points,
      {this.isYou = false});
}

String _fmt(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// Design page: Groups tab (Gym Crew leaderboard).
class GroupsScreen extends StatefulWidget {
  final List<String> ranges;
  final List<CrewEntry> podium; // display order: left, middle, right
  final List<CrewEntry> others; // rank 4 and below
  final String challengeTitle;
  final int challengeDone;
  final int challengeGoal;
  final VoidCallback? onInvite;
  final VoidCallback? onStartGroupWorkout;
  final ValueChanged<String>? onRangeChanged;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const GroupsScreen({
    super.key,
    this.ranges = const ['This week', 'Month', 'All time'],
    this.podium = const [
      CrewEntry(3, 'SA', 'Sara', 1090),
      CrewEntry(2, 'FA', 'You', 1180, isYou: true),
      CrewEntry(1, 'OM', 'Omar', 1420),
    ],
    this.others = const [
      CrewEntry(4, 'KH', 'Khaled', 860),
      CrewEntry(5, 'MA', 'Mariam', 790),
    ],
    this.challengeTitle = '5 workouts in 7 days',
    this.challengeDone = 4,
    this.challengeGoal = 5,
    this.onInvite,
    this.onStartGroupWorkout,
    this.onRangeChanged,
    this.onNavTap,
    this.navIndex = 3,
  });

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  int _range = 0;

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(
          currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Text('Gym Crew',
                    style: formaText(34, FontWeight.w800, AppColors.textPrimary,
                        ls: -0.5)),
              ),
              _InviteButton(onTap: widget.onInvite),
            ],
          ),
          const SizedBox(height: 16),

          // Range tabs
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < widget.ranges.length; i++)
                _RangePill(
                  label: widget.ranges[i],
                  selected: i == _range,
                  onTap: () {
                    setState(() => _range = i);
                    widget.onRangeChanged?.call(widget.ranges[i]);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Podium
          _Podium(entries: widget.podium),
          const SizedBox(height: 12),

          // Rank 4, 5, ...
          for (final e in widget.others) ...[
            _RankRow(entry: e),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),

          // Weekly challenge
          FormaPanel(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('WEEKLY CHALLENGE',
                          style: formaText(13, FontWeight.w700,
                              AppColors.textMuted, ls: 1.2)),
                      const SizedBox(height: 6),
                      Text(widget.challengeTitle,
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                    ],
                  ),
                ),
                Text('${widget.challengeDone}/${widget.challengeGoal}',
                    style: formaText(34, FontWeight.w800, AppColors.primary)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          FormaPrimaryButton(
              label: 'Start a group workout',
              onTap: widget.onStartGroupWorkout),
          const SizedBox(height: 8),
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child:
              Text('Invite', style: formaText(16, FontWeight.w800, AppColors.onPrimary)),
        ),
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _RangePill(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          child: Text(label,
              style: formaText(
                  15,
                  FontWeight.w800,
                  selected ? AppColors.onPrimary : AppColors.textPrimary)),
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  final List<CrewEntry> entries;
  const _Podium({required this.entries});

  static const _heights = [130.0, 200.0, 165.0];

  @override
  Widget build(BuildContext context) {
    // ClipRRect cuts the bars at the panel's rounded bottom corners.
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: FormaPanel(
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < entries.length; i++)
              Expanded(
                child: _PodiumSlot(
                  entry: entries[i],
                  barHeight: i < _heights.length ? _heights[i] : 120,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  final CrewEntry entry;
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
          child: Text(entry.initials,
              style: formaText(you ? 20 : 16, FontWeight.w800,
                  you ? AppColors.onPrimary : AppColors.textPrimary)),
        ),
        const SizedBox(height: 8),
        Text(entry.name,
            style: formaText(
                you ? 20 : 17, FontWeight.w700, AppColors.textPrimary)),
        Text(_fmt(entry.points),
            style: formaText(14, FontWeight.w400, AppColors.textMuted)),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: Container(
            height: barHeight,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: you ? null : AppColors.surfaceHigh,
              gradient: you
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.primary, AppColors.highlightTop],
                    )
                  : null,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
            ),
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  final CrewEntry entry;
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
            child: Text('${entry.rank}', style: formaText(18, FontWeight.w700, fg)),
          ),
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: you ? AppColors.onPrimary : AppColors.surfaceHigh,
              shape: BoxShape.circle,
            ),
            child: Text(entry.initials,
                style: formaText(13, FontWeight.w800,
                    you ? AppColors.primary : AppColors.textPrimary)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(entry.name, style: formaText(18, FontWeight.w700, fg)),
          ),
          Text('${_fmt(entry.points)} pts',
              style: formaText(18, FontWeight.w800, fg)),
        ],
      ),
    );
  }
}
