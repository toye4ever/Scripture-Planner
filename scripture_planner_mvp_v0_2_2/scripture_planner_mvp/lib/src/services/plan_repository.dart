import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/reading_plan.dart';

class PlanRepository {
  static const _plansKey = 'scripture_planner.plans.v1';
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<List<ReadingPlan>> loadPlans() async {
    final raw = await _preferences.getString(_plansKey);
    if (raw == null || raw.isEmpty) {
      return <ReadingPlan>[];
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => ReadingPlan.fromJson(item as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return <ReadingPlan>[];
    }
  }

  Future<void> savePlans(List<ReadingPlan> plans) async {
    final raw = jsonEncode(plans.map((plan) => plan.toJson()).toList());
    await _preferences.setString(_plansKey, raw);
  }
}
