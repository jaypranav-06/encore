// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders every main screen of the real app to PNG for the report.
// Uses the real view-models, SQLite (FFI, in-memory) and a fake API seeded
// with demo data.  Run:  flutter test tool/screenshots_test.dart
// Output: build/screenshots/*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:encore/core/constants.dart';
import 'package:encore/core/theme.dart';
import 'package:encore/data/local/app_database.dart';
import 'package:encore/data/local/syncable_dao.dart';
import 'package:encore/data/remote/api_client.dart';
import 'package:encore/data/remote/resource_api.dart';
import 'package:encore/data/repositories/auth_repository.dart';
import 'package:encore/data/repositories/syncable_repository.dart';
import 'package:encore/models/experience.dart';
import 'package:encore/models/plan.dart';
import 'package:encore/services/connectivity_service.dart';
import 'package:encore/services/settings_service.dart';
import 'package:encore/services/sync_service.dart';
import 'package:encore/viewmodels/auth_view_model.dart';
import 'package:encore/viewmodels/experience_view_model.dart';
import 'package:encore/viewmodels/plan_view_model.dart';
import 'package:encore/views/auth/login_screen.dart';
import 'package:encore/views/auth/register_screen.dart';
import 'package:encore/views/home_shell.dart';
import 'package:encore/views/journal/experience_detail_screen.dart';
import 'package:encore/views/journal/experience_form_screen.dart';
import 'package:encore/views/plans/plan_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../test/support/fake_server.dart';

const outDir = 'build/screenshots';
final boundaryKey = GlobalKey();

/// The bottom-navigation label (the tab's app-bar title has the same text).
Finder navTab(String name) => find.descendant(of: find.byType(NavigationBar), matching: find.text(name));

Future<void> loadFonts() async {
  Future<ByteData> bytes(String path) async => ByteData.view((await File(path).readAsBytes()).buffer);
  // Real fonts so text is readable (flutter_test uses a box font by default).
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
  final material = '$root/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Light', 'Regular', 'Medium', 'Bold', 'Black']) {
    roboto.addFont(bytes('$material/Roboto-$w.ttf'));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(bytes('$material/MaterialIcons-Regular.otf'))).load();
  final emoji = ['/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf', 'C:/Windows/Fonts/seguiemj.ttf']
      .firstWhere((f) => File(f).existsSync(), orElse: () => '');
  if (emoji.isNotEmpty) await (FontLoader('NotoColorEmoji')..addFont(bytes(emoji))).load();
}

ThemeData withEmoji(ThemeData t) => t.copyWith(
      textTheme: t.textTheme.apply(fontFamily: 'Roboto', fontFamilyFallback: ['NotoColorEmoji']),
      filledButtonTheme: FilledButtonThemeData(
        style: t.filledButtonTheme.style!.copyWith(
          textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
      appBarTheme: t.appBarTheme.copyWith(
        titleTextStyle: t.appBarTheme.titleTextStyle?.copyWith(fontFamily: 'Roboto'),
      ),
    );

class Harness {
  late FakeServer server;
  late AppDatabase db;
  late SettingsService settings;
  late ConnectivityService connectivity;
  late SyncService sync;
  late AuthViewModel auth;
  late ExperienceViewModel exp;
  late PlanViewModel plans;

  Future<void> setUp({bool loggedIn = true}) async {
    SharedPreferences.setMockInitialValues({
      if (loggedIn) 'auth_token': 'demo',
      if (loggedIn) 'auth_user': '{"id":"u1","name":"Kavindi Perera","email":"kavindi@encore.lk"}',
      'base_url': 'http://10.0.2.2:3000/api',
    });
    settings = SettingsService(await SharedPreferences.getInstance());
    server = FakeServer();
    _seed(server);
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    final client = ApiClient(settings, httpClient: MockClient(server.handle));
    final expRepo = SyncableRepository<Experience>(
      dao: SyncableDao(db: db.db, table: 'experiences', fromDb: Experience.fromDb, orderBy: 'date DESC'),
      api: ResourceApi(client, '/experiences', Experience.fromJson),
    );
    final planRepo = SyncableRepository<Plan>(
      dao: SyncableDao(db: db.db, table: 'plans', fromDb: Plan.fromDb, orderBy: 'event_date ASC'),
      api: ResourceApi(client, '/plans', Plan.fromJson),
    );
    connectivity = ConnectivityService();
    sync = SyncService(connectivity: connectivity, settings: settings, experiences: expRepo, plans: planRepo);
    auth = AuthViewModel(repository: AuthRepository(client: client, settings: settings, database: db), sync: sync);
    exp = ExperienceViewModel(repository: expRepo, sync: sync);
    plans = PlanViewModel(repository: planRepo, sync: sync);
    if (loggedIn) await sync.sync();
    await exp.load();
    await plans.load();
    sync.stop();
    await sync.refreshPending();
  }

  Widget app(Widget home, {bool dark = false}) => MultiProvider(
        providers: [
          Provider.value(value: settings),
          ChangeNotifierProvider.value(value: connectivity),
          ChangeNotifierProvider.value(value: sync),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: exp),
          ChangeNotifierProvider.value(value: plans),
        ],
        child: RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: withEmoji(EncoreTheme.light()),
            darkTheme: withEmoji(EncoreTheme.dark()),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: home,
          ),
        ),
      );
}

void _seed(FakeServer s) {
  final now = DateTime.now();
  var i = 0;
  String id() => '00000000-0000-4000-8000-${(++i).toString().padLeft(12, '0')}';
  void e(String title, EventCategory c, String venue, int daysAgo, int rating, Mood m, double spend, String who, String notes) {
    final d = DateTime(now.year, now.month, now.day, 19, 30).subtract(Duration(days: daysAgo)).toUtc();
    s.tables['experiences']![id()] = Experience(
      id: '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
      title: title, category: c, venue: venue, date: d, rating: rating, mood: m,
      spend: spend, companions: who, notes: notes, createdAt: d, updatedAt: d,
    ).toJson();
  }

  void p(String title, EventCategory c, String venue, int daysAhead, double budget, TicketStatus t, String notes) {
    final d = DateTime(now.year, now.month, now.day, 18).add(Duration(days: daysAhead)).toUtc();
    final n = now.toUtc();
    s.tables['plans']![id()] = Plan(
      id: '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
      title: title, category: c, venue: venue, eventDate: d, budget: budget, ticketStatus: t,
      notes: notes, createdAt: n, updatedAt: n,
    ).toJson();
  }

  e('Symphony Under the Stars', EventCategory.concert, 'Viharamahadevi Park, Colombo', 3, 5, Mood.ecstatic, 4500, 'Kasun, Dilini',
      'The string section during the finale was unreal. Arrive early for a spot near the front.');
  e('Dune: Part Three (IMAX)', EventCategory.movie, 'Scope Cinemas, Colombo', 9, 4, Mood.happy, 2200, 'Dilini', 'Sound design shook the seats.');
  e('SL vs England ODI', EventCategory.sports, 'R. Premadasa Stadium', 24, 4, Mood.happy, 3000, 'Office crew', 'Close finish under lights.');
  e('Kala Pola Art Fair', EventCategory.exhibition, 'Green Path, Colombo 7', 38, 3, Mood.chill, 6500, '', 'Bought a small painting.');
  e('Stand-up Saturday', EventCategory.comedy, 'Barefoot Garden Cafe', 55, 2, Mood.meh, 1500, 'Ravi', '');
  e('Galle Music Festival', EventCategory.festival, 'Galle Fort', 70, 5, Mood.ecstatic, 12000, 'Family', 'Best weekend of the year.');
  e('Wasthi Live', EventCategory.concert, 'Nelum Pokuna Theatre', 96, 4, Mood.happy, 5000, 'Sajini', '');
  e('The Lion King (Musical)', EventCategory.theatre, 'Lotus Tower Theatre', 120, 5, Mood.ecstatic, 8000, 'Family', '');
  e('Colombo Indie Night', EventCategory.concert, 'Musicmatters', 140, 3, Mood.chill, 2500, '', '');
  p('Colombo Jazz Festival', EventCategory.concert, 'Colombo Racecourse', 2, 8000, TicketStatus.booked, 'Gates open 4pm');
  p('Hamlet - Workshop Players', EventCategory.theatre, 'Lionel Wendt Theatre', 11, 2500, TicketStatus.wishlist, '');
  p('LPL Final', EventCategory.sports, 'R. Premadasa Stadium', 26, 3500, TicketStatus.wishlist, 'Tickets release next week');
  p('Avurudu Food & Music Fair', EventCategory.festival, 'BMICH', 41, 4000, TicketStatus.booked, '');
}

Future<void> shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$outDir/$name.png').writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    await loadFonts();
    Directory(outDir).createSync(recursive: true);
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
  }

  testWidgets('auth screens', (tester) async {
    debugDisableShadows = false;
    phone(tester);
    final h = Harness();
    await tester.runAsync(() => h.setUp(loggedIn: false));
    await tester.pumpWidget(h.app(const LoginScreen()));
    await shot(tester, '01_login');
    await tester.tap(find.byKey(const Key('login_submit')));
    await shot(tester, '02_login_validation');
    await tester.pumpWidget(h.app(const RegisterScreen()));
    await shot(tester, '03_register');
    debugDisableShadows = true;
    await tester.runAsync(() => h.db.db.close());
  });

  testWidgets('main screens', (tester) async {
    debugDisableShadows = false;
    phone(tester);
    final h = Harness();
    await tester.runAsync(() => h.setUp());

    await tester.pumpWidget(h.app(const HomeShell()));
    await shot(tester, '04_journal_home');

    await tester.tap(navTab('Journal'));
    await shot(tester, '05_journal');
    await tester.enterText(find.byKey(const Key('journal_search')), 'colombo');
    await tester.tap(find.byKey(const Key('category_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concert').last);
    await tester.pumpAndSettle();
    await shot(tester, '06_journal_search_filter');
    h.exp.setQuery('');
    h.exp.setCategory(null);

    await tester.tap(navTab('Plans'));
    await shot(tester, '07_plans');
    await tester.tap(find.text('Hamlet - Workshop Players'));
    await shot(tester, '08_plan_actions');
    await tester.tapAt(const Offset(20, 40));
    await tester.pumpAndSettle();

    await tester.tap(navTab('Insights'));
    await shot(tester, '09_insights');

    await tester.tap(navTab('Profile'));
    await shot(tester, '10_profile');

    final first = h.exp.items.first;
    await tester.pumpWidget(h.app(ExperienceDetailScreen(experienceId: first.id)));
    await shot(tester, '11_detail');

    await tester.pumpWidget(h.app(ExperienceFormScreen(key: UniqueKey())));
    await shot(tester, '12_form_empty');
    await tester.tap(find.byKey(const Key('form_save')));
    await shot(tester, '13_form_validation');

    await tester.pumpWidget(h.app(ExperienceFormScreen(key: UniqueKey(), existing: first)));
    await shot(tester, '14_form_edit');

    await tester.pumpWidget(h.app(const PlanFormScreen()));
    await shot(tester, '15_plan_form');

    // TC13: "Mark as attended" opens the experience form pre-filled from the plan.
    final plan = h.plans.all.first;
    await tester.pumpWidget(h.app(ExperienceFormScreen(key: UniqueKey(), fromPlan: plan)));
    await tester.pumpAndSettle();
    expect(find.text('How was it?'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, plan.title), findsOneWidget);
    expect(find.widgetWithText(TextFormField, plan.venue), findsOneWidget);
    expect(find.widgetWithText(TextFormField, plan.budget.toStringAsFixed(0)), findsOneWidget);
    await shot(tester, '19_mark_attended_form');

    // Offline: simulate no network and make a local change.
    h.connectivity.setSimulateOffline(true);
    await tester.runAsync(() async {
      await h.exp.add(
        title: 'Open-air cinema night',
        category: EventCategory.movie,
        venue: 'Arcade Independence Square',
        date: DateTime.now(),
        rating: 4,
        mood: Mood.chill,
        spend: 1800,
      );
      await h.sync.refreshPending();
    });
    await tester.pumpWidget(h.app(HomeShell(key: UniqueKey())));
    await tester.tap(navTab('Journal'));
    await shot(tester, '16_offline_journal');
    await tester.tap(navTab('Profile'));
    await shot(tester, '17_offline_profile');

    // Back online: the reconnect triggers a sync that uploads the pending change.
    await tester.runAsync(() async {
      h.connectivity.setSimulateOffline(false);
      await h.sync.sync();
    });
    await tester.pumpWidget(h.app(HomeShell(key: UniqueKey()), dark: true));
    await shot(tester, '18_journal_dark');

    await tester.pumpWidget(const SizedBox());
    debugDisableShadows = true;
    await tester.runAsync(() async {
      h.exp.dispose();
      h.plans.dispose();
      h.sync.stop();
      await h.db.db.close();
    });
  });
}
