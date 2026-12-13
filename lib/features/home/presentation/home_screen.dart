import 'package:ascendfit/features/nutrition/presentation/nutrition_screen.dart';
import 'package:ascendfit/features/profile/presentation/profile_screen.dart';
import 'package:ascendfit/features/progress/presentation/progress_screen.dart';
import 'package:ascendfit/features/today/presentation/today_screen.dart';
import 'package:ascendfit/features/workout/presentation/workout_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.initialTabIndex = 4});

  final int initialTabIndex;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late int _currentTabIndex = widget.initialTabIndex;

  void _selectTab(int index) {
    if (index == _currentTabIndex) return;
    setState(() => _currentTabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_currentTabIndex) {
      0 => TodayScreen(
          currentTabIndex: 0,
          onTabSelected: _selectTab,
          onStartWorkout: () => _selectTab(1),
          onAddMealTap: () => _selectTab(2),
          onLogWeightTap: () => _selectTab(3),
        ),
      1 => WorkoutScreen(
          currentTabIndex: 1,
          onTabSelected: _selectTab,
        ),
      2 => NutritionScreen(
          currentTabIndex: 2,
          onTabSelected: _selectTab,
        ),
      3 => ProgressScreen(
          currentTabIndex: 3,
          onTabSelected: _selectTab,
        ),
      _ => ProfileScreen(
          currentTabIndex: 4,
          onTabSelected: _selectTab,
        ),
    };
  }
}
