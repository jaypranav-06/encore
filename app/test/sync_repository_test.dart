// Tests the offline-first repository against a real (in-memory) SQLite
// database and a fake HTTP server that behaves like the Express API.
import 'package:encore/core/constants.dart';
import 'package:encore/core/exceptions.dart';
import 'package:encore/data/local/app_database.dart';
import 'package:encore/data/local/syncable_dao.dart';
import 'package:encore/data/remote/api_client.dart';
import 'package:encore/data/remote/resource_api.dart';
import 'package:encore/data/repositories/syncable_repository.dart';
import 'package:encore/models/experience.dart';
import 'package:encore/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fake_server.dart';

Experience sample(String id, {DateTime? updatedAt, int rating = 4}) {
  final t = updatedAt ?? DateTime.utc(2026, 12, 1, 12);
  return Experience(
    id: id,
    title: 'Concert $id',
    category: EventCategory.concert,
    venue: 'Nelum Pokuna',
    date: DateTime.utc(2026, 11, 30, 19),
    rating: rating,
    mood: Mood.happy,
    spend: 2500,
    createdAt: t,
    updatedAt: t,
  );
}

void main() {
  late FakeServer server;
  late SyncableRepository<Experience> repo;
  late AppDatabase database;

  setUpAll(() => sqfliteFfiInit());

  setUp(() async {
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token', 'base_url': 'http://test/api'});
    final settings = SettingsService(await SharedPreferences.getInstance());
    server = FakeServer();
    database = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    final client = ApiClient(settings, httpClient: MockClient(server.handle));
    repo = SyncableRepository<Experience>(
      dao: SyncableDao(db: database.db, table: 'experiences', fromDb: Experience.fromDb, orderBy: 'date DESC'),
      api: ResourceApi(client, '/experiences', Experience.fromJson),
    );
  });

  tearDown(() => database.db.close());

  test('a record created offline is visible immediately and marked pending', () async {
    server.down = true;
    await repo.create(sample('a'));
    final all = await repo.getAll();
    expect(all.single.syncState, SyncState.pendingCreate);
    expect(await repo.pendingCount(), 1);
    expect(server.calls, isEmpty);
  });

  test('sync while the server is down throws NetworkException and keeps the queue', () async {
    await repo.create(sample('a'));
    server.down = true;
    await expectLater(repo.sync(), throwsA(isA<NetworkException>()));
    expect(await repo.pendingCount(), 1);
  });

  test('back online: pending create is POSTed and becomes synced', () async {
    await repo.create(sample('a'));
    final report = await repo.sync();
    expect(report.pushed, 1);
    expect(server.rows.containsKey('a'), isTrue);
    expect((await repo.getById('a'))!.syncState, SyncState.synced);
    expect(await repo.pendingCount(), 0);
  });

  test('edit before first upload stays a create (single POST, no PUT)', () async {
    await repo.create(sample('a'));
    await repo.update(sample('a', rating: 2));
    expect((await repo.getById('a'))!.syncState, SyncState.pendingCreate);
    await repo.sync();
    expect(server.calls.where((c) => c.startsWith('PUT')), isEmpty);
    expect(server.rows['a']!['rating'], 2);
  });

  test('create then delete while offline never reaches the server', () async {
    await repo.create(sample('a'));
    await repo.delete('a');
    expect(await repo.getById('a'), isNull);
    await repo.sync();
    expect(server.calls.where((c) => !c.startsWith('GET')), isEmpty);
  });

  test('deleting a synced record hides it, then DELETEs on sync', () async {
    await repo.create(sample('a'));
    await repo.sync();
    await repo.delete('a');
    expect(await repo.getAll(), isEmpty);
    expect((await repo.getById('a'))!.syncState, SyncState.pendingDelete);
    await repo.sync();
    expect(server.rows, isEmpty);
    expect(await repo.getById('a'), isNull);
  });

  test('stale local edit loses to a newer server edit (409 -> server copy kept)', () async {
    await repo.create(sample('a'));
    await repo.sync();
    // Another device edits it later on the server.
    server.rows['a'] = {...server.rows['a']!, 'rating': 5, 'updatedAt': '2026-12-20T00:00:00.000Z'};
    await repo.update(sample('a', rating: 1, updatedAt: DateTime.utc(2026, 12, 10)));
    final report = await repo.sync();
    expect(report.conflicts, 1);
    final local = await repo.getById('a');
    expect(local!.rating, 5);
    expect(local.syncState, SyncState.synced);
  });

  test('pull adds server-side records and removes ones deleted elsewhere', () async {
    server.rows['remote'] = sample('remote').toJson();
    await repo.sync();
    expect((await repo.getAll()).map((e) => e.id), ['remote']);
    server.rows.clear();
    await repo.sync();
    expect(await repo.getAll(), isEmpty);
  });

  test('pull never overwrites an unsynced local edit', () async {
    server.rows['a'] = sample('a').toJson();
    await repo.sync();
    server.down = true;
    await repo.update(sample('a', rating: 1, updatedAt: DateTime.utc(2026, 12, 12)));
    server.down = false;
    // Push succeeds first, so server ends with rating 1 and local stays 1.
    await repo.sync();
    expect((await repo.getById('a'))!.rating, 1);
    expect(server.rows['a']!['rating'], 1);
  });
}
