import 'package:ascendfit/core/widgets/app_bottom_nav.dart';
import 'package:ascendfit/features/nutrition/presentation/nutrition_screen.dart';
import 'package:ascendfit/features/profile/presentation/profile_screen.dart';
import 'package:ascendfit/features/progress/presentation/progress_screen.dart';
import 'package:ascendfit/features/today/presentation/today_screen.dart';
import 'package:ascendfit/features/workout/presentation/workout_screen.dart';
import 'package:material_ui/material_ui.dart';

/// App shell: one Scaffold, one bottom navigation and five tabs.
/// IndexedStack keeps every tab alive, so switching tabs does not lose state.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _currentTabIndex = widget.initialTabIndex;

  void _selectTab(int index) {
    if (index == _currentTabIndex) return;
    setState(() => _currentTabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          TodayScreen(
            onStartWorkout: () => _selectTab(1),
            onAddMealTap: () => _selectTab(2),
            onLogWeightTap: () => _selectTab(3),
          ),
          const WorkoutScreen(),
          const NutritionScreen(),
          const ProgressScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _currentTabIndex,
        onSelect: _selectTab,
      ),
    );
  }
}
