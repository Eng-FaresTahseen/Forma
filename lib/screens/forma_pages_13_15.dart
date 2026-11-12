import 'dart:math' as math;
import 'package:flutter/material.dart';

class _C {
  static const bg = Color(0xFF0B0C0E);
  static const lime = Color(0xFFBEF84F);
  static const cardAlt = Color(0xFF1E2023);
  static const border = Color(0x1FFFFFFF);
  static const limeBorder = Color(0x59BEF84F);
  static const text = Color(0xFFF5F5F5);
  static const muted = Color(0xFF9A9EA3);
  static const onLime = Color(0xFF0B0C0E);
  static const track = Color(0x1FFFFFFF);
}

TextStyle _t(double size, FontWeight w, Color c, {double? ls, double? h}) =>
    TextStyle(fontSize: size, fontWeight: w, color: c, letterSpacing: ls, height: h);

class _FormaScaffold extends StatelessWidget {
  final Widget body;
  final Widget? bottom;
  const _FormaScaffold({required this.body, this.bottom});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.9, -1.0),
            radius: 1.3,
            colors: [Color(0xFF2A3318), _C.bg],
            stops: [0.0, 0.7],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(child: body),
              ?bottom,
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final bool highlighted;
  final double radius;
  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.highlighted = false,
  }) : radius = 24;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: highlighted ? _C.limeBorder : _C.border),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highlighted
              ? const [Color(0xFF2B3416), Color(0xFF14170F)]
              : const [Color(0xFF1C1E21), Color(0xFF131416)],
        ),
      ),
      child: child,
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _SquareIconButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF222529),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: _C.text, size: 20),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _PrimaryButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: Color(0x40BEF84F), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: Material(
        color: _C.lime,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: SizedBox(
            height: 58,
            width: double.infinity,
            child: Center(child: Text(label, style: _t(17, FontWeight.w800, _C.onLime))),
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _SecondaryButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1B1D20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _C.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: Center(child: Text(label, style: _t(15, FontWeight.w700, _C.text))),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar(this.value);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 6,
        backgroundColor: _C.track,
        valueColor: const AlwaysStoppedAnimation(_C.lime),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;
  const _BottomNav({required this.currentIndex, this.onTap});

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.fitness_center, 'Train'),
    (Icons.chat_bubble_outline, 'Coach'),
    (Icons.group_outlined, 'Groups'),
    (Icons.person_outline, 'Me'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF17191C),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _C.border),
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final selected = i == currentIndex;
          final color = selected ? _C.lime : _C.muted;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onTap?.call(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_items[i].$1, color: color, size: 26),
                    const SizedBox(height: 4),
                    Text(
                      _items[i].$2,
                      style: _t(12, selected ? FontWeight.w800 : FontWeight.w600, color),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class WorkoutCompleteScreen extends StatelessWidget {
  final String userName;
  final String workoutName;
  final String time;
  final String volume;
  final String sets;
  final String newPrs;
  final String crewMessage;
  final VoidCallback? onShareToGroup;
  final VoidCallback? onBackToDashboard;

  const WorkoutCompleteScreen({
    super.key,
    this.userName = 'Alex',
    this.workoutName = 'Push Day',
    this.time = '52:10',
    this.volume = '6,840 kg',
    this.sets = '18',
    this.newPrs = '1',
    this.crewMessage = '+120 pts, you are now 1st',
    this.onShareToGroup,
    this.onBackToDashboard,
  });

  @override
  Widget build(BuildContext context) {
    return _FormaScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
        child: Column(
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                color: _C.lime,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x66BEF84F), blurRadius: 50, spreadRadius: 6),
                ],
              ),
              child: const Icon(Icons.check_rounded, size: 56, color: _C.onLime),
            ),
            const SizedBox(height: 28),
            Text('Workout complete', style: _t(32, FontWeight.w800, _C.text, ls: -0.5)),
            const SizedBox(height: 6),
            Text(
              '$workoutName finished. Nice work, $userName.',
              textAlign: TextAlign.center,
              style: _t(16, FontWeight.w400, _C.muted),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: _StatCard(label: 'TIME', value: time)),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(label: 'VOLUME', value: volume)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _StatCard(label: 'SETS', value: sets)),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(label: 'NEW PR', value: newPrs)),
              ],
            ),
            const SizedBox(height: 12),
            _Panel(
              highlighted: true,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('GYM CREW', style: _t(12, FontWeight.w700, _C.muted, ls: 1.2)),
                  const SizedBox(height: 4),
                  Text(crewMessage, style: _t(17, FontWeight.w700, _C.text)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SecondaryButton(label: 'Share to group', onTap: onShareToGroup),
            const SizedBox(height: 14),
            _PrimaryButton(label: 'Back to dashboard', onTap: onBackToDashboard),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _t(12, FontWeight.w700, _C.muted, ls: 1.2)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: _t(30, FontWeight.w800, _C.lime)),
          ),
        ],
      ),
    );
  }
}

class MealEntry {
  final String name;
  final String items;
  final int kcal;
  const MealEntry(this.name, this.items, this.kcal);
}

class MacroEntry {
  final String label;
  final double current;
  final double target;
  const MacroEntry(this.label, this.current, this.target);
}

class NutritionScreen extends StatefulWidget {
  final int calorieGoal;
  final List<MealEntry> meals;
  final List<MacroEntry> macros;
  final double waterLiters;
  final double waterGoalLiters;
  final VoidCallback? onBack;
  final ValueChanged<MealEntry>? onAddMeal;
  final VoidCallback? onSuggestDinner;

  const NutritionScreen({
    super.key,
    this.calorieGoal = 2200,
    this.meals = const [
      MealEntry('Breakfast', 'Oats, eggs, banana', 520),
      MealEntry('Lunch', 'Chicken, rice, salad', 640),
      MealEntry('Dinner', 'Nothing logged yet', 0),
      MealEntry('Snacks', 'Shake, yogurt, nuts', 480),
    ],
    this.macros = const [
      MacroEntry('Protein', 112, 150),
      MacroEntry('Carbs', 170, 240),
      MacroEntry('Fat', 48, 70),
    ],
    this.waterLiters = 1.5,
    this.waterGoalLiters = 3,
    this.onBack,
    this.onAddMeal,
    this.onSuggestDinner,
  });

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  static const double _glass = 0.25;
  late double _water = widget.waterLiters;

  int get _eaten => widget.meals.fold(0, (sum, m) => sum + m.kcal);
  int get _left => math.max(0, widget.calorieGoal - _eaten);

  String _fmt(double v) {
    var s = v.toStringAsFixed(2);
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
    return s;
  }

  void _addGlass() {
    setState(() => _water = math.min(widget.waterGoalLiters, _water + _glass));
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.calorieGoal == 0 ? 0.0 : _eaten / widget.calorieGoal;

    return _FormaScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              _SquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: widget.onBack ?? () => Navigator.maybePop(context),
              ),
              Expanded(
                child: Center(
                  child: Text('Nutrition', style: _t(20, FontWeight.w800, _C.text)),
                ),
              ),
              SizedBox(
                width: 48,
                child: Text('Today',
                    textAlign: TextAlign.right, style: _t(14, FontWeight.w500, _C.muted)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _Panel(
            highlighted: true,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                SizedBox(
                  width: 128,
                  height: 128,
                  child: CustomPaint(
                    painter: _RingPainter(progress: progress),
                    child: Center(
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: const BoxDecoration(
                          color: Color(0xFF141619),
                          shape: BoxShape.circle,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('$_left', style: _t(30, FontWeight.w800, _C.lime)),
                            Text('left', style: _t(14, FontWeight.w500, _C.muted)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      for (final m in widget.macros) ...[
                        _MacroRow(macro: m),
                        if (m != widget.macros.last) const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          for (final meal in widget.meals) ...[
            _Panel(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(meal.name, style: _t(20, FontWeight.w800, _C.text)),
                        const SizedBox(height: 2),
                        Text(meal.items, style: _t(14, FontWeight.w400, _C.muted)),
                      ],
                    ),
                  ),
                  Text('${meal.kcal} kcal', style: _t(16, FontWeight.w800, _C.text)),
                  const SizedBox(width: 12),
                  _AddButton(onTap: () {
                    if (widget.onAddMeal != null) {
                      widget.onAddMeal!(meal);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Add food to ${meal.name} (coming soon)')),
                      );
                    }
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          _Panel(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Water', style: _t(20, FontWeight.w800, _C.text)),
                      const SizedBox(height: 2),
                      Text('${_fmt(_water)} of ${_fmt(widget.waterGoalLiters)} L',
                          style: _t(14, FontWeight.w400, _C.muted)),
                    ],
                  ),
                ),
                Material(
                  color: _C.lime,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: _addGlass,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Text('Add glass', style: _t(15, FontWeight.w800, _C.onLime)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: widget.onSuggestDinner,
              child: _Panel(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI COACH',
                              style: _t(12, FontWeight.w700, _C.muted, ls: 1.2)),
                          const SizedBox(height: 4),
                          Text('Suggest a high-protein dinner',
                              style: _t(17, FontWeight.w800, _C.text)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: _C.text, size: 28),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  final MacroEntry macro;
  const _MacroRow({required this.macro});

  @override
  Widget build(BuildContext context) {
    final cur = macro.current.round();
    final tgt = macro.target.round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(macro.label, style: _t(14, FontWeight.w500, _C.muted)),
        const SizedBox(height: 2),
        Text('$cur / $tgt g', style: _t(18, FontWeight.w800, _C.text)),
        const SizedBox(height: 6),
        _ProgressBar(macro.target == 0 ? 0 : macro.current / macro.target),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _AddButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _C.lime,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.add_rounded, color: _C.onLime, size: 26),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = _C.track;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = _C.lime;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}

class ChatMessage {
  final String text;
  final bool isUser;
  const ChatMessage(this.text, {required this.isUser});
}

class CoachScreen extends StatefulWidget {
  final Future<String> Function(String message)? onAskCoach;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const CoachScreen({
    super.key,
    this.onAskCoach,
    this.onNavTap,
    this.navIndex = 2,
  });

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _waiting = false;

  final List<ChatMessage> _messages = [
    const ChatMessage(
        'Hi Alex! You hit every session last week. Ready to raise your bench weight today?',
        isUser: false),
    const ChatMessage('The bench is taken. What can I do instead?', isUser: true),
    const ChatMessage(
        'Great options for chest: Dumbbell Press, Machine Chest Press or Push-ups. '
        'Dumbbell Press is the closest. Try 3 x 10.',
        isUser: false),
    const ChatMessage('How much protein do I need today?', isUser: true),
    const ChatMessage(
        'Your target is 150 g and you are at 112 g. One chicken meal or a shake closes the gap.',
        isUser: false),
  ];

  static const _quickPrompts = ['Plan my week', 'Suggest a meal', 'Check my form'];

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _waiting) return;

    setState(() {
      _messages.add(ChatMessage(text, isUser: true));
      _controller.clear();
      _waiting = true;
    });
    _scrollToBottom();

    String reply;
    try {
      reply = widget.onAskCoach != null
          ? await widget.onAskCoach!(text)
          : await Future.delayed(
              const Duration(milliseconds: 700),
              () => 'Got it! (Placeholder reply. Connect the AI backend to get real answers.)',
            );
    } catch (_) {
      reply = 'Sorry, I could not reach the coach. Please try again.';
    }

    if (!mounted) return;
    setState(() {
      _messages.add(ChatMessage(reply, isUser: false));
      _waiting = false;
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final maxBubble = MediaQuery.of(context).size.width * 0.75;

    return _FormaScaffold(
      bottom: keyboardOpen
          ? null
          : _BottomNav(currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(color: _C.lime, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('AI', style: _t(17, FontWeight.w800, _C.onLime)),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Forma Coach', style: _t(20, FontWeight.w800, _C.text)),
                    Text('Online', style: _t(14, FontWeight.w400, _C.muted)),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              itemCount: _messages.length + (_waiting ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == _messages.length) {
                  return const _Bubble(text: 'Typing...', isUser: false, maxWidth: 200);
                }
                final m = _messages[i];
                return _Bubble(text: m.text, isUser: m.isUser, maxWidth: maxBubble);
              },
            ),
          ),

          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _quickPrompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => ActionChip(
                label: Text(_quickPrompts[i], style: _t(14, FontWeight.w700, _C.text)),
                backgroundColor: const Color(0xFF1B1D20),
                side: const BorderSide(color: _C.border),
                shape: const StadiumBorder(),
                onPressed: () => _send(_quickPrompts[i]),
              ),
            ),
          ),
          const SizedBox(height: 8),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 6, 6, 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1B1D20),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: _C.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: _t(16, FontWeight.w500, _C.text),
                      cursorColor: _C.lime,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask your coach...',
                        hintStyle: _t(16, FontWeight.w400, _C.muted),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  Material(
                    color: _C.lime,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _send,
                      child: const SizedBox(
                        width: 52,
                        height: 52,
                        child: Icon(Icons.chevron_right_rounded, color: _C.onLime, size: 30),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final double maxWidth;
  const _Bubble({required this.text, required this.isUser, required this.maxWidth});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isUser ? _C.lime : _C.cardAlt,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          text,
          style: _t(16, isUser ? FontWeight.w700 : FontWeight.w400,
              isUser ? _C.onLime : _C.text,
              h: 1.35),
        ),
      ),
    );
  }
}