import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// Shown while the app checks the saved login. If the server could not be
/// reached it shows [error] with a retry (the user is NOT logged out).
class SplashScreen extends StatelessWidget {
  final String? error;
  final VoidCallback? onRetry;
  const SplashScreen({super.key, this.error, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      ribbons: 1,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FormaLogo(size: 64),
              const SizedBox(height: 14),
              Text(
                'FORMA',
                style: formaText(
                  32,
                  FontWeight.w800,
                  AppColors.primary,
                  ls: 1.6,
                ),
              ),
              const SizedBox(height: 32),
              if (error == null)
                const FormaLoading()
              else ...[
                Text(
                  error!,
                  textAlign: TextAlign.center,
                  style: formaText(
                    16,
                    FontWeight.w400,
                    AppColors.textMuted,
                    h: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                FormaPrimaryButton(label: 'Try again', onTap: onRetry),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
