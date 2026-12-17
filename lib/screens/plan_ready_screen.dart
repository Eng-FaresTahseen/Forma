import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class PlanMacro {
  final String label;
  final int grams;
  final double fill; // 0..1 bar fill as shown in the design
  const PlanMacro(this.label, this.grams, this.fill);
}

/// Design page 7: onboarding step 3 of 3.
class PlanReadyScreen extends StatelessWidget {
  final int calories;
  final List<PlanMacro> macros;
  final String trainingTitle;
  final String trainingSubtitle;
  final VoidCallback? onBack;
  final VoidCallback? onTrainWithFriends;
  final VoidCallback? onGoToDashboard;

  const PlanReadyScreen({
    super.key,
    this.calories = 2420,
    this.macros = const [
      PlanMacro('Protein', 170, 0.78),
      PlanMacro('Carbs', 260, 0.65),
      PlanMacro('Fat', 72, 0.5),
    ],
    this.trainingTitle = '4 days a week, Push / Pull / Legs / Upper',
    this.trainingSubtitle = 'About 55 minutes per session',
    this.onBack,
    this.onTrainWithFriends,
    this.onGoToDashboard,
  });

  String _thousands(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    FormaSquareIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: onBack ?? () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    Text(
                      'Step 3 of 3'.tr,
                      style: formaText(
                        16,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: List.generate(3, (i) {
                    return Expanded(
                      child: Container(
                        height: 6,
                        margin: EdgeInsets.only(left: i == 0 ? 0 : 10),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your plan is ready'.tr,
                    style: formaText(
                      36,
                      FontWeight.w800,
                      AppColors.textPrimary,
                      ls: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Built from your goal and stats. You can adjust it anytime.'.tr,
                    style: formaText(
                      16,
                      FontWeight.w400,
                      AppColors.textMuted,
                      h: 1.35,
                    ),
                  ),
                  const SizedBox(height: 20),

                  FormaPanel(
                    highlighted: true,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DAILY TARGET'.tr,
                          style: formaText(
                            13,
                            FontWeight.w700,
                            AppColors.textMuted,
                            ls: 1.2,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              _thousands(calories),
                              style: formaText(
                                60,
                                FontWeight.w800,
                                AppColors.textPrimary,
                                ls: -1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'kcal'.tr,
                              style: formaText(
                                16,
                                FontWeight.w800,
                                AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < macros.length; i++) ...[
                              if (i > 0) const SizedBox(width: 18),
                              Expanded(child: _MacroColumn(macro: macros[i])),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  FormaPanel(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TRAINING'.tr,
                          style: formaText(
                            13,
                            FontWeight.w700,
                            AppColors.textMuted,
                            ls: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          trainingTitle.tr,
                          style: formaText(
                            20,
                            FontWeight.w800,
                            AppColors.textPrimary,
                            h: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          trainingSubtitle.tr,
                          style: formaText(
                            16,
                            FontWeight.w400,
                            AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  FormaPanel(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Train with friends'.tr,
                                style: formaText(
                                  20,
                                  FontWeight.w800,
                                  AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Join or create a group'.tr,
                                style: formaText(
                                  16,
                                  FontWeight.w400,
                                  AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: AppColors.primary,
                          shape: const StadiumBorder(),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: onTrainWithFriends,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 17,
                              ),
                              child: Text(
                                'Optional'.tr,
                                style: formaText(
                                  16,
                                  FontWeight.w800,
                                  AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: FormaPrimaryButton(
              label: 'Go to dashboard',
              onTap: onGoToDashboard,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroColumn extends StatelessWidget {
  final PlanMacro macro;
  const _MacroColumn({required this.macro});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          macro.label.tr,
          style: formaText(16, FontWeight.w400, AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          l10n('${macro.grams} g', '${macro.grams} جم'),
          style: formaText(19, FontWeight.w800, AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        FormaProgressBar(macro.fill),
      ],
    );
  }
}
