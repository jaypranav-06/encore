import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/local/app_database.dart';
import 'data/local/syncable_dao.dart';
import 'data/remote/api_client.dart';
import 'data/remote/resource_api.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/syncable_repository.dart';
import 'models/experience.dart';
import 'models/plan.dart';
import 'services/connectivity_service.dart';
import 'services/settings_service.dart';
import 'services/sync_service.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/experience_view_model.dart';
import 'viewmodels/plan_view_model.dart';

/// Composition root: builds the object graph once (data -> services ->
/// view-models) and hands it to the widget tree through Provider.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsService(prefs);
  final database = await AppDatabase.open();
  final client = ApiClient(settings);

  final experienceRepo = SyncableRepository<Experience>(
    dao: SyncableDao(db: database.db, table: 'experiences', fromDb: Experience.fromDb, orderBy: 'date DESC'),
    api: ResourceApi(client, '/experiences', Experience.fromJson),
  );
  final planRepo = SyncableRepository<Plan>(
    dao: SyncableDao(db: database.db, table: 'plans', fromDb: Plan.fromDb, orderBy: 'event_date ASC'),
    api: ResourceApi(client, '/plans', Plan.fromJson),
  );
  final authRepo = AuthRepository(client: client, settings: settings, database: database);

  final connectivity = ConnectivityService();
  await connectivity.init();
  final sync = SyncService(
    connectivity: connectivity,
    settings: settings,
    experiences: experienceRepo,
    plans: planRepo,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: settings),
        ChangeNotifierProvider.value(value: connectivity),
        ChangeNotifierProvider.value(value: sync),
        ChangeNotifierProvider(create: (_) => AuthViewModel(repository: authRepo, sync: sync)),
        ChangeNotifierProvider(create: (_) => ExperienceViewModel(repository: experienceRepo, sync: sync)),
        ChangeNotifierProvider(create: (_) => PlanViewModel(repository: planRepo, sync: sync)),
      ],
      child: const EncoreApp(),
    ),
  );
}
