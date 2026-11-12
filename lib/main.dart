import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/workout_complete_screen.dart';
import 'screens/nutrition_screen.dart';
import 'screens/coach_screen.dart';

void main() => runApp(const FormaApp());

class FormaApp extends StatelessWidget {
  const FormaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Forma',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialRoute: '/menu',
      routes: {
        // Temporary dev menu: delete it when your teammates' screens are ready
        // and set initialRoute to the real start page.
        '/menu': (context) => const _DevMenu(),

        '/complete': (context) => WorkoutCompleteScreen(
              // Stand-in: should go to the Home screen once it exists.
              onBackToDashboard: () => Navigator.pushNamed(context, '/nutrition'),
              onShareToGroup: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Share to group (coming soon)')),
                );
              },
            ),

        '/nutrition': (context) => NutritionScreen(
              onSuggestDinner: () => Navigator.pushNamed(context, '/coach'),
            ),

        '/coach': (context) => CoachScreen(
              onNavTap: (i) {
                // tabs: 0 Home, 1 Train, 2 Coach, 3 Groups, 4 Me
                if (i == 0) {
                  // Stand-in: should go to the Home screen once it exists.
                  Navigator.pushNamed(context, '/nutrition');
                } else if (i != 2) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('This page is not built yet')),
                  );
                }
              },
            ),

        // teammates add their routes here:
        // '/login': (_) => const LoginScreen(),
        // '/home': (_) => const HomeScreen(),
      },
    );
  }
}

class _DevMenu extends StatelessWidget {
  const _DevMenu();

  @override
  Widget build(BuildContext context) {
    // Buttons and app bar get their look from AppTheme, no styling here.
    return Scaffold(
      appBar: AppBar(title: const Text('Forma: pages 13 to 15')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/complete'),
              child: const Text('Workout complete'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/nutrition'),
              child: const Text('Nutrition'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/coach'),
              child: const Text('Coach'),
            ),
          ],
        ),
      ),
    );
  }
}
