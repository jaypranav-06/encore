// ignore_for_file: invalid_use_of_visible_for_testing_member
// End-to-end check of the Flutter data layer against the REAL Express API.
// 1. cd backend && npm start         (API on http://localhost:3000)
// 2. cd app && flutter test tool/e2e_api_test.dart
import 'package:encore/core/constants.dart';
import 'package:encore/core/exceptions.dart';
import 'package:encore/data/local/app_database.dart';
import 'package:encore/data/local/syncable_dao.dart';
import 'package:encore/data/remote/api_client.dart';
import 'package:encore/data/remote/resource_api.dart';
import 'package:encore/data/repositories/auth_repository.dart';
import 'package:encore/data/repositories/syncable_repository.dart';
import 'package:encore/models/experience.dart';
import 'package:encore/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('register -> offline create -> sync -> edit -> delete against the live API', () async {
    sqfliteFfiInit();
    SharedPreferences.setMockInitialValues({'base_url': 'http://localhost:3000/api'});
    final settings = SettingsService(await SharedPreferences.getInstance());
    final db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    final client = ApiClient(settings);
    final auth = AuthRepository(client: client, settings: settings, database: db);
    final api = ResourceApi<Experience>(client, '/experiences', Experience.fromJson);
    final repo = SyncableRepository<Experience>(
      dao: SyncableDao(db: db.db, table: 'experiences', fromDb: Experience.fromDb, orderBy: 'date DESC'),
      api: api,
    );

    // Bad login is rejected with a clean ApiException.
    await expectLater(auth.login('nobody@encore.lk', 'wrong-pass'), throwsA(isA<ApiException>()));

    final email = 'e2e_${DateTime.now().millisecondsSinceEpoch}@encore.lk';
    final user = await auth.register('E2E Tester', email, 'secret123');
    expect(user.email, email);

    // Local create (works with no network), then sync uploads it.
    final now = DateTime.now().toUtc();
    final e = Experience(
      id: const Uuid().v4(), title: 'E2E Concert', category: EventCategory.concert, venue: 'Test Hall',
      date: now, rating: 4, mood: Mood.happy, spend: 1200, createdAt: now, updatedAt: now,
    );
    await repo.create(e);
    expect(await repo.pendingCount(), 1);
    final report = await repo.sync();
    expect(report.pushed, 1);
    expect(await repo.pendingCount(), 0);
    expect((await api.list()).single.title, 'E2E Concert');

    // Edit -> PUT
    await repo.update(e.copyWith(rating: 5, updatedAt: DateTime.now().toUtc()));
    await repo.sync();
    expect((await api.list()).single.rating, 5);

    // Delete -> DELETE
    await repo.delete(e.id);
    await repo.sync();
    expect(await api.list(), isEmpty);

    // Server unreachable -> NetworkException, change stays queued.
    await settings.setBaseUrl('http://localhost:59999/api');
    await repo.create(e.copyWith(updatedAt: DateTime.now().toUtc()));
    await expectLater(repo.sync(), throwsA(isA<NetworkException>()));
    expect(await repo.pendingCount(), 1);

    await db.db.close();
  });
}
