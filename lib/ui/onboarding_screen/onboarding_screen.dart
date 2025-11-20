import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:camera_math/core/theme_default/theme_local.dart';

class OnboardingScreen extends StatefulWidget {
  final Function(ThemeMode)? onThemeChanged;
  const OnboardingScreen({super.key, this.onThemeChanged});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  ThemeMode _currentMode = ThemeMode.system;
  double _sliderValue = 0.0;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final mode = await ThemeLocal.getThemeMode();
    setState(() {
      _currentMode = mode;
      _sliderValue = (mode == ThemeMode.dark) ? 1.0 : 0.0;
    });
  }

  Future<void> _toggleTheme(double value) async {
    setState(() {
      _sliderValue = value;
      _currentMode = value >= 0.5 ? ThemeMode.dark : ThemeMode.light;
    });
    await ThemeLocal.saveThemeMode(_currentMode);
    widget.onThemeChanged?.call(_currentMode);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = _currentMode == ThemeMode.dark;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: theme.colorScheme.primary,
                  size: 120,
                ),
                const SizedBox(height: 16),
                Text(
                  isDark ? "Dark Mode Active 🌙" : "Light Mode Aktif ☀️",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.inversePrimary,
                  ),
                ),
                const SizedBox(height: 16),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 14.0),
                    overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 24.0),
                  ),
                  child: Slider(
                    value: _sliderValue,
                    min: 0,
                    max: 1,
                    divisions: 1,
                    onChanged: (value) => _toggleTheme(value),
                    activeColor: theme.colorScheme.primary,
                    inactiveColor: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isDark
                      ? "Swipe Left to Light Mode"
                      : "Swipe Right to Dark Mode",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    await ThemeLocal.setOnboardingDone(true);
                    if (context.mounted) {
                      context.go('/dashboard');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    isDark ? " Next" : "Next",
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.surface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            
              ],
            ),
          ),
        ),
      ),
    );
  }
}