import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:ojay_and_mae_invitation/ojay_and_mae.dart';
import 'package:ojay_and_mae_invitation/src/music_player.dart';
import 'package:ojay_and_mae_invitation/src/web_interop.dart';

Future<void> _pumpFrames(WidgetTester tester, {int steps = 16, int stepMs = 100}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(Duration(milliseconds: stepMs));
  }
}

Future<void> _centerOnScreen(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await _pumpFrames(tester, steps: 15, stepMs: 100);
}

void main() {
  testWidgets('Cover gate opens invitation and renders hero on mobile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const OjayMaeWeddingApp(recipientName: 'Budi'));
    await tester.pump();

    expect(find.text('Buka Undangan'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);

    await tester.tap(find.text('Buka Undangan'));
    await _pumpFrames(tester, steps: 15, stepMs: 100);

    expect(find.text('Buka Undangan'), findsNothing);
    expect(find.text('Sabtu, 19 Desember 2026'), findsOneWidget);
  });

  testWidgets('Desktop nav chips scroll to offscreen lazy sliver sections', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const OjayMaeWeddingApp(recipientName: 'Siti'));
    await tester.pump();

    await tester.tap(find.text('Buka Undangan'));
    await _pumpFrames(tester, steps: 15, stepMs: 100);

    expect(find.text('Pembuka'), findsOneWidget);
    expect(find.text('Penutup'), findsOneWidget);

    await tester.tap(find.text('RSVP'));
    await _pumpFrames(tester, steps: 20, stepMs: 100);

    expect(find.text('RSVP & Ucapan Doa'), findsOneWidget);
    expect(find.text('Kirim Konfirmasi'), findsOneWidget);

    await tester.tap(find.text('Penutup'));
    await _pumpFrames(tester, steps: 20, stepMs: 100);

    expect(find.text('Terima Kasih'), findsOneWidget);
  });

  testWidgets('RSVP form validation, submission, and empty state work without Firebase', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const OjayMaeWeddingApp(recipientName: 'Rina'));
    await tester.pump();

    await tester.tap(find.text('Buka Undangan'));
    await _pumpFrames(tester, steps: 15, stepMs: 100);

    await tester.tap(find.text('RSVP'));
    await _pumpFrames(tester, steps: 20, stepMs: 100);

    // Starts empty with no dummy RSVPs, no reload button, and no pagination controls
    expect(find.text('Muat Ulang'), findsNothing);
    expect(find.byIcon(Icons.refresh_rounded), findsNothing);
    expect(find.text('Ucapan & Doa (0)'), findsOneWidget);
    expect(find.text('Belum ada ucapan & doa.'), findsOneWidget);
    expect(
      find.text('Belum ada tamu yang menulis ucapan dan doa. Jadilah yang pertama mengirim!'),
      findsOneWidget,
    );
    expect(find.text('Selanjutnya'), findsNothing);

    // Submit with empty message shows validation snackbar
    await _centerOnScreen(tester, find.text('Kirim Konfirmasi'));
    await tester.tap(find.text('Kirim Konfirmasi'));
    await tester.pump();
    expect(find.text('Mohon isi nama dan ucapan doa terlebih dahulu.'), findsOneWidget);

    // Select attendance chip, enter message, and submit
    final uncertainChip = find.text('Masih Ragu').first;
    await _centerOnScreen(tester, uncertainChip);
    await tester.tap(uncertainChip);
    await tester.pump();

    final messageField = find.byType(EditableText).last;
    await tester.enterText(messageField, 'Semoga sakinah mawaddah warahmah!');
    await tester.pump();

    await _centerOnScreen(tester, find.text('Kirim Konfirmasi'));
    await tester.tap(find.text('Kirim Konfirmasi'));
    await _pumpFrames(tester, steps: 10, stepMs: 60);

    expect(find.text('Ucapan & Doa (1)'), findsOneWidget);
    expect(find.text('Belum ada ucapan & doa.'), findsNothing);
    expect(
      find.text('Belum ada tamu yang menulis ucapan dan doa. Jadilah yang pertama mengirim!'),
      findsNothing,
    );
    expect(find.text('Semoga sakinah mawaddah warahmah!'), findsOneWidget);
    expect(find.text('Undangan: Rina'), findsOneWidget);
    expect(find.text('Masih Ragu'), findsNWidgets(2));
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+ detik yang lalu$')), findsOneWidget);
  });

  testWidgets('RSVP multi-submission syncs attendance and updates pagination cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const OjayMaeWeddingApp(recipientName: 'Rina'));
    await tester.pump();

    await tester.tap(find.text('Buka Undangan'));
    await _pumpFrames(tester, steps: 15, stepMs: 100);

    await tester.tap(find.text('RSVP'));
    await _pumpFrames(tester, steps: 20, stepMs: 100);

    Future<void> submitEntry(String attendanceLabel, String text) async {
      final chip = find.text(attendanceLabel).first;
      await _centerOnScreen(tester, chip);
      await tester.tap(chip);
      await tester.pump();

      final messageField = find.byType(EditableText).last;
      await tester.enterText(messageField, text);
      await tester.pump();

      await _centerOnScreen(tester, find.text('Kirim Konfirmasi'));
      await tester.tap(find.text('Kirim Konfirmasi'));
      await _pumpFrames(tester, steps: 10, stepMs: 60);
    }

    await submitEntry('Masih Ragu', 'Ucapan pertama dari Rina');
    expect(find.text('Terima kasih! Konfirmasi kehadiran & doa berhasil dikirim.'), findsOneWidget);
    expect(find.text('Ucapan pertama dari Rina'), findsOneWidget);
    // 1 chip + 1st Rina entry = 2 'Masih Ragu' widgets
    expect(find.text('Masih Ragu'), findsNWidgets(2));

    // Second submission from same recipient changes attendance to 'Tidak Hadir'
    await submitEntry('Tidak Hadir', 'Ucapan kedua dari Rina');
    expect(find.text('Ucapan kedua dari Rina'), findsOneWidget);
    // 1st Rina entry synced to 'Tidak Hadir'; 'Masih Ragu' remains only on the form chip
    expect(find.text('Masih Ragu'), findsOneWidget);
    expect(find.text('Tidak Hadir'), findsNWidgets(3));

    // Add 4 more entries (total 6 items -> 2 pages of 5 + 1)
    await submitEntry('Hadir', 'Ucapan ketiga dari Rina');
    await submitEntry('Hadir', 'Ucapan keempat dari Rina');
    await submitEntry('Hadir', 'Ucapan kelima dari Rina');
    await submitEntry('Hadir', 'Ucapan keenam dari Rina');

    await _centerOnScreen(tester, find.text('Hal 1 / 2'));
    expect(find.text('Hal 1 / 2'), findsOneWidget);

    await _centerOnScreen(tester, find.text('Selanjutnya'));
    await tester.tap(find.text('Selanjutnya'));
    await tester.pump();
    await _centerOnScreen(tester, find.text('Hal 2 / 2', skipOffstage: false));
    expect(find.text('Hal 2 / 2'), findsOneWidget);
    expect(find.text('Ucapan pertama dari Rina'), findsOneWidget);

    await _centerOnScreen(tester, find.text('Sebelumnya'));
    await tester.tap(find.text('Sebelumnya'));
    await tester.pump();
    await _centerOnScreen(tester, find.text('Hal 1 / 2', skipOffstage: false));
    expect(find.text('Hal 1 / 2'), findsOneWidget);
  });

  testWidgets(
    'Cover morphs smoothly into bottom-right rotating DVD player with pause, play, and replay',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const OjayMaeWeddingApp(recipientName: 'Siti'));
      await tester.pump();

      expect(find.text('Buka Undangan'), findsOneWidget);
      await tester.tap(find.text('Buka Undangan'));

      // Pump intermediate morph frames to verify smooth progression without layout errors.
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 100));

      // Morph completes: cover button gone, DVD controls docked at bottom-right.
      expect(find.text('Buka Undangan'), findsNothing);
      final pauseFinder = find.byIcon(Icons.pause_rounded);
      expect(pauseFinder, findsOneWidget);
      // Replay button must NOT appear while music is playing or paused.
      expect(find.byIcon(Icons.replay_rounded), findsNothing);

      final pausePos = tester.getCenter(pauseFinder);
      expect(pausePos.dx, greaterThan(390 * 0.5));
      expect(pausePos.dy, greaterThan(844 * 0.85));

      // Verify DVD disc is actively rotating while music plays.
      double currentDiscAngle() {
        final discTransforms = tester.widgetList<Transform>(
          find.byWidgetPredicate(
            (w) => w is Transform && w.alignment == Alignment.center && w.child is Stack,
          ),
        );
        final matrix = discTransforms.last.transform;
        return math.atan2(matrix.entry(1, 0), matrix.entry(0, 0));
      }

      List<double> currentSheenAngles() {
        final sheenTransforms = tester.widgetList<Transform>(
          find.descendant(
            of: find.byType(CoverMusicPlayerOverlay),
            matching: find.byWidgetPredicate(
              (w) => w is Transform && w.alignment == Alignment.center && w.child is DecoratedBox,
            ),
          ),
        );
        return [
          for (final t in sheenTransforms)
            math.atan2(t.transform.entry(1, 0), t.transform.entry(0, 0)),
        ];
      }

      double angularDelta(double to, double from) =>
          math.atan2(math.sin(to - from), math.cos(to - from));

      final angleStart = currentDiscAngle();
      final sheenStart = currentSheenAngles();
      expect(sheenStart, hasLength(2));
      await tester.pump(const Duration(milliseconds: 400));
      final anglePlaying = currentDiscAngle();
      final sheenPlaying = currentSheenAngles();
      expect((anglePlaying - angleStart).abs(), greaterThan(0.05));
      expect(angularDelta(sheenPlaying[0], sheenStart[0]), greaterThan(0.4));
      expect(angularDelta(sheenPlaying[1], sheenStart[1]), lessThan(-0.2));

      // Pause music: icon switches to play (still no replay) and rotation freezes.
      await tester.tap(pauseFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.byIcon(Icons.replay_rounded), findsNothing);

      final anglePaused1 = currentDiscAngle();
      final sheenPaused1 = currentSheenAngles();
      await tester.pump(const Duration(milliseconds: 400));
      final anglePaused2 = currentDiscAngle();
      final sheenPaused2 = currentSheenAngles();
      expect((anglePaused2 - anglePaused1).abs(), lessThan(0.0001));
      expect(angularDelta(sheenPaused2[0], sheenPaused1[0]).abs(), lessThan(0.0001));
      expect(angularDelta(sheenPaused2[1], sheenPaused1[1]).abs(), lessThan(0.0001));

      // Play music: icon switches back to pause and rotation resumes smoothly.
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      expect(find.byIcon(Icons.replay_rounded), findsNothing);

      final angleResumed1 = currentDiscAngle();
      await tester.pump(const Duration(milliseconds: 400));
      final angleResumed2 = currentDiscAngle();
      expect((angleResumed2 - angleResumed1).abs(), greaterThan(0.05));

      // When music completes: Replay replaces Pause/Play and rotation stops.
      final overlay = tester.widget<CoverMusicPlayerOverlay>(find.byType(CoverMusicPlayerOverlay));
      overlay.musicController.debugCompleteTrack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(find.byIcon(Icons.replay_rounded), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsNothing);
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);

      final angleEnded1 = currentDiscAngle();
      await tester.pump(const Duration(milliseconds: 400));
      final angleEnded2 = currentDiscAngle();
      expect((angleEnded2 - angleEnded1).abs(), lessThan(0.0001));

      // Tapping Replay restarts playback and switches button back to Pause.
      await tester.tap(find.byIcon(Icons.replay_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      expect(find.byIcon(Icons.replay_rounded), findsNothing);
    },
  );

  test('Audio stops cleanly on track completion without auto-looping and replays cleanly', () {
    var endedCalled = false;
    final engine = WebAudioEngine(
      assetPath: InvitationMusicController.defaultMusicAsset,
      onEnded: () => endedCalled = true,
    );

    engine.play();
    expect(engine.isPlaying, isTrue);

    // Track finishes naturally: should NOT auto-loop.
    engine.debugCompleteTrack();
    expect(endedCalled, isTrue);
    expect(engine.isPlaying, isFalse);
    expect(engine.progress, 1.0);

    // Pressing play after ended restarts from 0.
    engine.play();
    expect(engine.isPlaying, isTrue);
    expect(engine.progress, 0.0);

    // Replay resets to 0 and keeps playing.
    engine.debugCompleteTrack();
    expect(engine.isPlaying, isFalse);
    engine.replay();
    expect(engine.isPlaying, isTrue);
    expect(engine.progress, 0.0);

    engine.dispose();
  });

  testWidgets('Handles initial route with query parameters without route error', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.defaultRouteNameTestValue = '/?to=Faiq';
    addTearDown(() {
      tester.platformDispatcher.clearDefaultRouteNameTestValue();
      tester.view.reset();
    });

    await tester.pumpWidget(const OjayMaeWeddingApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(InvitationScreen), findsOneWidget);
    expect(find.text('Faiq'), findsOneWidget);

    final route = ModalRoute.of(tester.element(find.byType(InvitationScreen)));
    expect(route?.settings.name, '/?to=Faiq');
  });

  testWidgets('Handles initial route with slashes in query and custom path as single route', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.defaultRouteNameTestValue = '/undangan?to=Bapak/Ibu';
    addTearDown(() {
      tester.platformDispatcher.clearDefaultRouteNameTestValue();
      tester.view.reset();
    });

    await tester.pumpWidget(const OjayMaeWeddingApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(InvitationScreen), findsOneWidget);
    expect(find.text('Bapak/Ibu'), findsOneWidget);

    final route = ModalRoute.of(tester.element(find.byType(InvitationScreen)));
    expect(route?.settings.name, '/undangan?to=Bapak/Ibu');
  });

  testWidgets('Ignores non-to invitation params and falls back to Tamu Undangan', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.defaultRouteNameTestValue = '/?kepada=Budi';
    addTearDown(() {
      tester.platformDispatcher.clearDefaultRouteNameTestValue();
      tester.view.reset();
    });

    await tester.pumpWidget(const OjayMaeWeddingApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(InvitationScreen), findsOneWidget);
    expect(find.text('Budi'), findsNothing);
    expect(find.text('Tamu Undangan'), findsOneWidget);
  });

  test('resolveRecipientName only uses to param across query, fragment query, and malformed percent encoding', () {
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?to=Faiq')), 'Faiq');
    expect(
      OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/#/?to=Siti%20Aminah')),
      'Siti Aminah',
    );
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?to=Who?')), 'Who?');
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?to=100%')), '100%');
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?kepada=Budi')), '');
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?guest=Budi')), '');
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?nama=Budi')), '');
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?name=Budi')), '');
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/?penerima=Budi')), '');
    expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse('/#/?kepada=Siti%20Aminah')), '');
  });

  test('formatRsvpTimestamp formats <= 24h relatively and > 24h as date-time', () {
    final now = DateTime(2026, 11, 15, 11, 30, 0);

    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(now.add(const Duration(seconds: 5)), now: now),
      '1 detik yang lalu',
    );
    expect(OjayMaeWeddingApp.formatRsvpTimestamp(now, now: now), '1 detik yang lalu');
    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(now.subtract(const Duration(seconds: 45)), now: now),
      '45 detik yang lalu',
    );
    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(now.subtract(const Duration(minutes: 1)), now: now),
      '1 menit yang lalu',
    );
    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(now.subtract(const Duration(minutes: 59)), now: now),
      '59 menit yang lalu',
    );
    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(now.subtract(const Duration(hours: 1)), now: now),
      '1 jam yang lalu',
    );
    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(now.subtract(const Duration(hours: 24)), now: now),
      '24 jam yang lalu',
    );
    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(
        now.subtract(const Duration(hours: 24, seconds: 1)),
        now: now,
      ),
      '14 Nov 2026, 11:29',
    );
    expect(
      OjayMaeWeddingApp.formatRsvpTimestamp(now.subtract(const Duration(days: 2)), now: now),
      '13 Nov 2026, 11:30',
    );
  });

  testWidgets('Google Maps buttons in event section trigger respective locations', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const OjayMaeWeddingApp(recipientName: 'Budi'));
    await tester.pump();

    await tester.tap(find.text('Buka Undangan'));
    await _pumpFrames(tester, steps: 15, stepMs: 100);

    await tester.scrollUntilVisible(
      find.text('TEMPAT PARKIR MOBIL'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -40));
    await _pumpFrames(tester, steps: 20, stepMs: 100);

    final mapsButtons = find.text('Google Maps');
    expect(mapsButtons, findsNWidgets(2));

    await _centerOnScreen(tester, mapsButtons.at(0));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -20));
    await _pumpFrames(tester, steps: 20, stepMs: 100);
    await tester.tap(mapsButtons.at(0));
    await tester.pump();
    expect(find.text('Membuka lokasi: Kediaman Mempelai Wanita'), findsOneWidget);

    await _centerOnScreen(tester, mapsButtons.at(1));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -20));
    await _pumpFrames(tester, steps: 20, stepMs: 100);
    await tester.tap(mapsButtons.at(1));
    await _pumpFrames(tester, steps: 5, stepMs: 100);
    expect(find.text('Membuka lokasi: Tempat Parkir Mobil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
