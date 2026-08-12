import 'package:flutter/foundation.dart';

import '../data/plan_templates.dart';
import '../models/plan_template.dart';
import '../models/reading_plan.dart';
import '../services/bible_version_repository.dart';
import '../services/plan_repository.dart';
import '../services/plan_scheduler.dart';

class AppController extends ChangeNotifier {
  AppController({
    required this.repository,
    required this.versionRepository,
  });

  final PlanRepository repository;
  final BibleVersionRepository versionRepository;
  final List<PlanTemplate> templates = buildPlanTemplates();
  final PlanScheduler _scheduler = PlanScheduler();

  List<ReadingPlan> _plans = <ReadingPlan>[];
  Set<BibleTranslation> _installedTranslations = <BibleTranslation>{};
  int _selectedDestination = 0;
  PlanTemplate? _templateToCreate;
  ReadingPlan? _planToEdit;

  List<ReadingPlan> get plans => List.unmodifiable(_plans);
  Set<BibleTranslation> get installedTranslations =>
      Set.unmodifiable(_installedTranslations);
  int get selectedDestination => _selectedDestination;
  PlanTemplate? get templateToCreate => _templateToCreate;
  ReadingPlan? get planToEdit => _planToEdit;

  Future<void> load() async {
    _plans = await repository.loadPlans();
    _installedTranslations = await versionRepository.loadInstalled();
    notifyListeners();
  }

  void selectDestination(int index) {
    _selectedDestination = index;
    notifyListeners();
  }

  void beginTemplate(PlanTemplate template) {
    _templateToCreate = template;
    _planToEdit = null;
    _selectedDestination = 2;
    notifyListeners();
  }

  void beginCustomPlan() {
    _templateToCreate = null;
    _planToEdit = null;
    _selectedDestination = 2;
    notifyListeners();
  }

  void beginEditPlan(ReadingPlan plan) {
    _templateToCreate = null;
    _planToEdit = plan;
    _selectedDestination = 2;
    notifyListeners();
  }

  void clearCreateSelection() {
    _templateToCreate = null;
    _planToEdit = null;
  }

  Future<void> savePlan(ReadingPlan plan) async {
    _plans = <ReadingPlan>[plan, ..._plans.where((item) => item.id != plan.id)];
    await repository.savePlans(_plans);
    _selectedDestination = 0;
    clearCreateSelection();
    notifyListeners();
  }

  Future<void> toggleReading(String planId, int assignmentIndex) async {
    final planIndex = _plans.indexWhere((plan) => plan.id == planId);
    if (planIndex == -1) return;

    final plan = _plans[planIndex];
    final assignments = List<ScheduledReading>.from(plan.assignments);
    final current = assignments[assignmentIndex];
    assignments[assignmentIndex] =
        current.copyWith(completed: !current.completed);
    _plans[planIndex] = plan.copyWith(assignments: assignments);
    await repository.savePlans(_plans);
    notifyListeners();
  }

  Future<void> setReadingTranslation(
    String planId,
    int assignmentIndex,
    BibleTranslation translation,
  ) async {
    final planIndex = _plans.indexWhere((plan) => plan.id == planId);
    if (planIndex == -1) return;

    final plan = _plans[planIndex];
    final assignments = List<ScheduledReading>.from(plan.assignments);
    assignments[assignmentIndex] = assignments[assignmentIndex].copyWith(
      translationOverride: translation,
    );
    _plans[planIndex] = plan.copyWith(assignments: assignments);
    await repository.savePlans(_plans);
    notifyListeners();
  }

  Future<void> installTranslation(BibleTranslation translation) async {
    await versionRepository.install(translation);
    _installedTranslations = <BibleTranslation>{
      ..._installedTranslations,
      translation,
    };
    await versionRepository.saveInstalled(_installedTranslations);
    notifyListeners();
  }

  bool isTranslationInstalled(BibleTranslation translation) =>
      _installedTranslations.contains(translation);

  Future<void> catchUpPlan(String planId, {DateTime? fromDate}) async {
    final index = _plans.indexWhere((plan) => plan.id == planId);
    if (index == -1) return;

    final plan = _plans[index];
    final assignments = _scheduler.redistributeRemaining(
      plan: plan,
      fromDate: fromDate ?? DateTime.now(),
    );
    _plans[index] = plan.copyWith(assignments: assignments);
    await repository.savePlans(_plans);
    notifyListeners();
  }

  Future<void> deletePlan(String planId) async {
    _plans = _plans.where((plan) => plan.id != planId).toList();
    await repository.savePlans(_plans);
    notifyListeners();
  }
}
