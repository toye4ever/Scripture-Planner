import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app.dart';
import 'src/controllers/app_controller.dart';
import 'src/services/bible_version_repository.dart';
import 'src/services/plan_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  if (supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
    );
  }

  final controller = AppController(
    repository: PlanRepository(),
    versionRepository: BibleVersionRepository(),
  );
  await controller.load();

  runApp(ScripturePlannerApp(controller: controller));
}
