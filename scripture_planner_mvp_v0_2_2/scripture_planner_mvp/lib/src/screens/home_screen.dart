import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/app_controller.dart';
import '../models/reading_plan.dart';
import '../widgets/page_header.dart';
import '../widgets/plan_progress_card.dart';
import '../widgets/responsive_content.dart';
import 'plan_details_screen.dart';
import 'reader_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayItem = _findTodayReading(today);

    return ResponsiveContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PageHeader(
            title: 'Scripture Planner',
            subtitle: 'Build a Bible plan around the passages, days, and times that fit your life.',
            action: FilledButton.icon(
              onPressed: controller.beginCustomPlan,
              icon: const Icon(Icons.add),
              label: const Text('New plan'),
            ),
          ),
          const SizedBox(height: 28),
          if (todayItem != null)
            _TodayReadingCard(
              plan: todayItem.plan,
              reading: todayItem.reading,
              assignmentIndex: todayItem.assignmentIndex,
              controller: controller,
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: <Widget>[
                    const CircleAvatar(radius: 28, child: Icon(Icons.wb_sunny_outlined)),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('No reading scheduled today', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 6),
                          const Text('Create a plan or use today as a rest and reflection day.'),
                        ],
                      ),
                    ),
                    TextButton(onPressed: controller.beginCustomPlan, child: const Text('Create plan')),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 30),
          Text('Your plans', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 14),
          if (controller.plans.isEmpty)
            const Text('Your saved plans will appear here.')
          else
            ...controller.plans.take(4).map(
                  (plan) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: PlanProgressCard(
                      plan: plan,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlanDetailsScreen(controller: controller, planId: plan.id),
                        ),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  _TodayReading? _findTodayReading(DateTime today) {
    for (final plan in controller.plans) {
      for (var index = 0; index < plan.assignments.length; index++) {
        final reading = plan.assignments[index];
        if (DateUtils.isSameDay(reading.date, today) && !reading.completed) {
          return _TodayReading(plan: plan, reading: reading, assignmentIndex: index);
        }
      }
    }
    return null;
  }
}

class _TodayReadingCard extends StatelessWidget {
  const _TodayReadingCard({
    required this.plan,
    required this.reading,
    required this.assignmentIndex,
    required this.controller,
  });

  final ReadingPlan plan;
  final ScheduledReading reading;
  final int assignmentIndex;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final references = reading.references.map((reference) => reference.display).join(', ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(DateFormat('EEEE, MMMM d').format(reading.date), style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Text(plan.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(references, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReaderScreen(
                        controller: controller,
                        planId: plan.id,
                        assignmentIndex: assignmentIndex,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Read or listen'),
                ),
                OutlinedButton.icon(
                  onPressed: () => controller.toggleReading(plan.id, assignmentIndex),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Mark complete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayReading {
  const _TodayReading({required this.plan, required this.reading, required this.assignmentIndex});

  final ReadingPlan plan;
  final ScheduledReading reading;
  final int assignmentIndex;
}
