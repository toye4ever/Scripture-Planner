import 'package:flutter/material.dart';

import 'controllers/app_controller.dart';
import 'screens/create_plan_screen.dart';
import 'screens/home_screen.dart';
import 'screens/plans_screen.dart';
import 'screens/settings_screen.dart';

class ScripturePlannerApp extends StatelessWidget {
  const ScripturePlannerApp({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scripture Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315C4C)),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          alignLabelWithHint: true,
        ),
        cardTheme: const CardThemeData(
          clipBehavior: Clip.antiAlias,
          margin: EdgeInsets.zero,
        ),
      ),
      home: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => AppShell(controller: controller),
      ),
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({required this.controller, super.key});

  final AppController controller;

  static const _destinations = <NavigationDestination>[
    NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
    NavigationDestination(icon: Icon(Icons.library_books_outlined), selectedIcon: Icon(Icons.library_books), label: 'Plans'),
    NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle), label: 'Create'),
    NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(controller: controller),
      PlansScreen(controller: controller),
      CreatePlanScreen(
        key: ValueKey(controller.planToEdit?.id ?? controller.templateToCreate?.id ?? 'custom'),
        controller: controller,
        template: controller.templateToCreate,
        planToEdit: controller.planToEdit,
      ),
      SettingsScreen(controller: controller),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        if (wide) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: controller.selectedDestination,
                  onDestinationSelected: controller.selectDestination,
                  labelType: NavigationRailLabelType.all,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: CircleAvatar(child: Icon(Icons.auto_stories)),
                  ),
                  destinations: _destinations
                      .map(
                        (item) => NavigationRailDestination(
                          icon: item.icon,
                          selectedIcon: item.selectedIcon,
                          label: Text(item.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: pages[controller.selectedDestination]),
              ],
            ),
          );
        }

        return Scaffold(
          body: pages[controller.selectedDestination],
          bottomNavigationBar: NavigationBar(
            selectedIndex: controller.selectedDestination,
            onDestinationSelected: controller.selectDestination,
            destinations: _destinations,
          ),
        );
      },
    );
  }
}
