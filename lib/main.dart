import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/xiaozhu_app.dart';
import 'features/plan/weekly_plan_state.dart';
import 'shared/storage/local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }

  final String? queryFixture = kIsWeb
      ? Uri.base.queryParameters['fixture']
      : null;
  final bool hasExplicitFixture =
      queryFixture != null && queryFixture.trim().isNotEmpty;
  final SharedPreferences preferences = await SharedPreferences.getInstance();

  runApp(
    XiaozhuFitnessApp(
      storage: SharedPreferencesStorage(preferences),
      fixtureId: queryFixture,
      usePersistedState: !hasExplicitFixture,
      nowProvider: hasExplicitFixture ? defaultFixtureNow : DateTime.now,
    ),
  );
}
