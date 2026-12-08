import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ojay_and_mae_invitation/ojay_and_mae.dart';

void main() {
  group('WhatsAppInvitationHelper unit tests', () {
    test('normalizePhone handles Indonesian local, +62, missing 0, and international numbers', () {
      expect(WhatsAppInvitationHelper.normalizePhone('0812-3456-7890'), '6281234567890');
      expect(WhatsAppInvitationHelper.normalizePhone('+62 812 3456 7890'), '6281234567890');
      expect(WhatsAppInvitationHelper.normalizePhone('8123456789'), '628123456789');
      expect(WhatsAppInvitationHelper.normalizePhone('006581234567'), '6581234567');
      expect(WhatsAppInvitationHelper.normalizePhone('   '), '');
    });

    test('isValidOptionalPhone validates empty and valid/invalid lengths', () {
      expect(WhatsAppInvitationHelper.isValidOptionalPhone(''), isTrue);
      expect(WhatsAppInvitationHelper.isValidOptionalPhone('08123456789'), isTrue);
      expect(WhatsAppInvitationHelper.isValidOptionalPhone('12345'), isFalse);
    });

    test('formatPhoneDisplay formats Indonesian numbers cleanly', () {
      expect(WhatsAppInvitationHelper.formatPhoneDisplay('6281234567890'), '+62 812-3456-7890');
      expect(WhatsAppInvitationHelper.formatPhoneDisplay('6581234567'), '+6581234567');
    });

    test('normalizeBaseUrl strips /dashboard path and trailing slashes', () {
      expect(
        WhatsAppInvitationHelper.normalizeBaseUrl('https://ojay-mae.vercel.app/dashboard/'),
        'https://ojay-mae.vercel.app',
      );
      expect(
        WhatsAppInvitationHelper.normalizeBaseUrl('https://example.com/wedding/dashboard?a=1#frag'),
        'https://example.com/wedding',
      );
      expect(
        WhatsAppInvitationHelper.normalizeBaseUrl('ojay-mae.vercel.app/'),
        'https://ojay-mae.vercel.app',
      );
      expect(
        WhatsAppInvitationHelper.normalizeBaseUrl('http://localhost:8080/dashboard'),
        'http://localhost:8080',
      );
      expect(
        WhatsAppInvitationHelper.normalizeBaseUrl('http://localhost:8080/index.html'),
        'http://localhost:8080',
      );
      expect(
        WhatsAppInvitationHelper.normalizeBaseUrl('http://localhost:8080/kirim'),
        'http://localhost:8080/kirim',
      );
      expect(WhatsAppInvitationHelper.isSupportedImportFilename('tamu.csv'), isTrue);
      expect(WhatsAppInvitationHelper.isSupportedImportFilename('backup.JSON'), isTrue);
      expect(WhatsAppInvitationHelper.isSupportedImportFilename('tamu.xlsx'), isFalse);
      expect(WhatsAppInvitationHelper.isSupportedImportFilename('tamu.txt'), isFalse);
    });

    test(
      'buildInvitationLink safely encodes special chars and round-trips with resolveRecipientName',
      () {
        final link = WhatsAppInvitationHelper.buildInvitationLink(
          baseUrl: 'https://ojay-mae.vercel.app/',
          guestName: 'Budi (Kantor) & Ibu!',
        );
        expect(link, 'https://ojay-mae.vercel.app/?to=Budi%20%28Kantor%29%20%26%20Ibu%21');
        expect(OjayMaeWeddingApp.resolveRecipientName(Uri.parse(link)), 'Budi (Kantor) & Ibu!');
      },
    );

    test('buildWhatsAppUri constructs free wa.me deep link with or without phone number', () {
      final withPhone = WhatsAppInvitationHelper.buildWhatsAppUri(
        normalizedPhone: '081234567890',
        message: 'Halo Budi!',
      );
      expect(withPhone.toString(), 'https://wa.me/6281234567890?text=Halo%20Budi!');

      final withoutPhone = WhatsAppInvitationHelper.buildWhatsAppUri(
        normalizedPhone: '',
        message: 'Halo Rina!',
      );
      expect(withoutPhone.toString(), 'https://wa.me/?text=Halo%20Rina!');
    });

    test(
      'parseBulkGuestText parses CSV only (comma, semicolon, quoted, BOM, headers, swapped cols)',
      () {
        const sample =
            '\uFEFF'
            '''
Nama Tamu,Nomor WhatsApp,Kategori,Status Kirim,Waktu Kirim,Link Undangan,Status RSVP
Budi Santoso, 081234567890, Teman, Terkirim, , https://ojay-mae.vercel.app/?to=Budi, Hadir
"Bapak Ahmad, S.T.", +62 856-9876-5432, Keluarga, Belum Dikirim, , https://ojay-mae.vercel.app/?to=Ahmad, Belum RSVP
Rina Wijaya; ; Tetangga
Hendra Kusuma
''';
        final drafts = WhatsAppInvitationHelper.parseBulkGuestText(sample);
        expect(drafts, hasLength(4));

        expect(drafts[0].name, 'Budi Santoso');
        expect(drafts[0].phone, '6281234567890');
        expect(drafts[0].category, 'Teman');
        expect(drafts[0].note, '');

        expect(drafts[1].name, 'Bapak Ahmad, S.T.');
        expect(drafts[1].phone, '6285698765432');
        expect(drafts[1].category, 'Keluarga');

        expect(drafts[2].name, 'Rina Wijaya');
        expect(drafts[2].phone, '');
        expect(drafts[2].category, 'Tetangga');

        expect(drafts[3].name, 'Hendra Kusuma');
        expect(drafts[3].phone, '');
        expect(drafts[3].category, 'Teman');

        final swapped = WhatsAppInvitationHelper.parseBulkGuestText(
          '081900001111, Andi Pratama, VIP',
        );
        expect(swapped, hasLength(1));
        expect(swapped.first.name, 'Andi Pratama');
        expect(swapped.first.phone, '6281900001111');
        expect(swapped.first.category, 'VIP');
      },
    );

    test('exportBackupJson and parseBackupJson round-trip cleanly', () {
      final guests = [
        GuestInvitation(
          id: 'g1',
          name: 'Faiq',
          phone: '628123456789',
          category: 'Teman',
          note: 'VIP',
          sendStatus: .sent,
          sentCount: 2,
          createdAt: DateTime(2026, 11, 15, 10),
          sentAt: DateTime(2026, 11, 15, 11),
        ),
      ];
      final json = WhatsAppInvitationHelper.exportBackupJson(
        guests: guests,
        baseUrl: 'https://ojay-mae.vercel.app',
        template: 'Halo {nama} {link}',
        activePresetId: 'custom',
      );
      final parsed = WhatsAppInvitationHelper.parseBackupJson(json);
      expect(parsed, isNotNull);
      expect(parsed!.baseUrl, 'https://ojay-mae.vercel.app');
      expect(parsed.template, 'Halo {nama} {link}');
      expect(parsed.guests, hasLength(1));
      expect(parsed.guests.first.name, 'Faiq');
      expect(parsed.guests.first.sendStatus, GuestSendStatus.sent);
      expect(parsed.guests.first.sentCount, 2);

      final csv = WhatsAppInvitationHelper.exportGuestsToCsv(
        guests: guests,
        baseUrl: 'https://ojay-mae.vercel.app',
        rsvpByRecipient: const {
          'faiq': GuestRsvpSnapshot(
            attendanceLabel: 'Hadir',
            senderName: 'Faiq',
            message: 'Selamat!',
          ),
        },
      );
      expect(csv, contains('https://ojay-mae.vercel.app/?to=Faiq'));
      expect(csv, contains('Hadir'));

      final store = GuestDashboardStore(baseUrl: 'https://active-domain.example');
      addTearDown(store.dispose);
      expect(store.importJsonBackup(json), isTrue);
      // Domain link selalu mengikuti domain yang membuka dashboard, bukan domain lama di JSON.
      expect(store.baseUrl, 'https://active-domain.example');
    });

    test('planRsvpSync and RSVP cache codec minimize Firestore reads', () {
      // Unchanged totalCount -> 0 document reads needed (only 1 count() check)
      final unchanged = WhatsAppInvitationHelper.planRsvpSync(
        hasCache: true,
        cachedTotalCount: 42,
        remoteTotalCount: 42,
      );
      expect(unchanged.action, RsvpSyncAction.noChanges);
      expect(unchanged.fetchLimit, 0);

      // Small delta -> fetch only delta + 2 newest docs instead of full collection
      final deltaPlan = WhatsAppInvitationHelper.planRsvpSync(
        hasCache: true,
        cachedTotalCount: 42,
        remoteTotalCount: 44,
      );
      expect(deltaPlan.action, RsvpSyncAction.fetchDelta);
      expect(deltaPlan.fetchLimit, 4);

      // Cold start -> bounded by maxColdStartRsvpDocs (100)
      final coldLarge = WhatsAppInvitationHelper.planRsvpSync(
        hasCache: false,
        cachedTotalCount: 0,
        remoteTotalCount: 350,
      );
      expect(coldLarge.action, RsvpSyncAction.fetchFull);
      expect(coldLarge.fetchLimit, 100);

      // Cache round-trip preserves summary & recipient map
      final checkedAt = DateTime(2026, 11, 15, 21, 45);
      final encoded = WhatsAppInvitationHelper.serializeRsvpCache(
        const RsvpSummarySnapshot(
          totalCount: 15,
          attendingCount: 11,
          notAttendingCount: 2,
          uncertainCount: 2,
          byNormalizedRecipient: {
            'budi santoso': GuestRsvpSnapshot(
              attendanceLabel: 'Hadir',
              senderName: 'Budi Santoso',
              message: '',
            ),
          },
          isLoading: false,
          isConnected: true,
        ),
        checkedAt,
      );
      final restored = WhatsAppInvitationHelper.parseRsvpCache(encoded);
      expect(restored, isNotNull);
      expect(restored!.checkedAt, checkedAt);
      expect(restored.summary.totalCount, 15);
      expect(restored.summary.attendingCount, 11);
      expect(restored.summary.notAttendingCount, 2);
      expect(restored.summary.uncertainCount, 2);
      expect(restored.summary.byNormalizedRecipient['budi santoso']?.attendanceLabel, 'Hadir');
    });

    test('parseVCardContacts parses vCard 2.1/3.0/4.0, iOS item TEL, QP names, and deduplicates phones', () {
      const sampleVcf = '''
BEGIN:VCARD
VERSION:3.0
FN:Budi Santoso
TEL;TYPE=CELL:+62 812-3456-7890
TEL;TYPE=HOME:081234567890
TEL;TYPE=WORK:0856-9876-5432
TEL;TYPE=OTHER:123
END:VCARD
BEGIN:VCARD
VERSION:3.0
N:Permata;Dian;Ayu;Ibu;
item1.TEL;type=CELL;type=VOICE:0813-1111-2222
END:VCARD
BEGIN:VCARD
VERSION:4.0
FN:Rina Wijaya
TEL;VALUE=uri:tel:+62-819-0000-1111
END:VCARD
BEGIN:VCARD
VERSION:2.1
FN;CHARSET=UTF-8;ENCODING=QUOTED-PRINTABLE:=41=68=6D=61=64=20=46=61=
 =75=7A=69
TEL;waid=6287712345678:
END:VCARD
BEGIN:VCARD
VERSION:2.1
FN;CHARSET=UTF-8;ENCODING=QUOTED-PRINTABLE:=44=65=77=69=20=4C=65=
=73=74=61=72=69
TEL;CELL:0878-1234-5678
END:VCARD
''';
      final contacts = WhatsAppInvitationHelper.parseVCardContacts(sampleVcf);
      expect(contacts, hasLength(5));

      expect(contacts[0].name, 'Budi Santoso');
      expect(contacts[0].phones, ['6281234567890', '6285698765432']);

      expect(contacts[1].name, 'Ibu Dian Ayu Permata');
      expect(contacts[1].phones, ['6281311112222']);

      expect(contacts[2].name, 'Rina Wijaya');
      expect(contacts[2].phones, ['6281900001111']);

      expect(contacts[3].name, 'Ahmad Fauzi');
      expect(contacts[3].phones, ['6287712345678']);

      expect(contacts[4].name, 'Dewi Lestari');
      expect(contacts[4].phones, ['6287812345678']);
    });

    test('GuestInvitation customMessage persists in JSON and copyWith clears it', () {
      final guest = GuestInvitation(
        id: 'g-msg-1',
        name: 'Budi Santoso',
        phone: '6281234567890',
        category: 'Teman',
        note: '',
        sendStatus: .pending,
        sentCount: 0,
        customMessage: 'Halo Budi, ini undangan khusus buatmu.',
        createdAt: DateTime(2026, 11, 16, 8),
      );
      expect(guest.hasCustomMessage, isTrue);

      final roundTripped = GuestInvitation.fromJsonObject(guest.toJson());
      expect(roundTripped, isNotNull);
      expect(roundTripped!.customMessage, 'Halo Budi, ini undangan khusus buatmu.');
      expect(roundTripped.hasCustomMessage, isTrue);

      final cleared = roundTripped.copyWith(clearCustomMessage: true);
      expect(cleared.customMessage, isEmpty);
      expect(cleared.hasCustomMessage, isFalse);
    });

    test('extractTemplateFromGuestMessage and isSameAsBuiltInPreset protect couple names', () {
      const baseUrl = 'https://ojay-mae.vercel.app';
      final guestOjay = GuestInvitation(
        id: 'g-ojay',
        name: 'Ojay',
        phone: '6281234567890',
        category: 'Keluarga',
        note: '',
        sendStatus: .pending,
        sentCount: 0,
        createdAt: DateTime(2026, 11, 16, 8),
      );
      final link = WhatsAppInvitationHelper.buildInvitationLink(
        baseUrl: baseUrl,
        guestName: guestOjay.name,
      );

      for (final preset in WhatsAppInvitationHelper.presets) {
        final rendered = WhatsAppInvitationHelper.renderMessage(
          template: preset.body,
          guestName: guestOjay.name,
          invitationLink: link,
          category: guestOjay.category,
        );
        expect(
          WhatsAppInvitationHelper.isSameAsBuiltInPreset(
            message: rendered,
            guest: guestOjay,
            baseUrl: baseUrl,
          ),
          isTrue,
        );
      }

      final customMessage =
          'Halo Ojay, jangan lupa datang ke pernikahan Ojay & Mae di sini: $link';
      final extracted = WhatsAppInvitationHelper.extractTemplateFromGuestMessage(
        message: customMessage,
        guest: guestOjay,
        baseUrl: baseUrl,
      );
      expect(extracted, 'Halo {nama}, jangan lupa datang ke pernikahan Ojay & Mae di sini: {link}');
      expect(
        WhatsAppInvitationHelper.isSameAsBuiltInPreset(
          message: customMessage,
          guest: guestOjay,
          baseUrl: baseUrl,
        ),
        isFalse,
      );
    });

    test('buildGuestDerivedTemplates & GuestDashboardStore surface distinct guest messages as templates', () {
      final store = GuestDashboardStore(baseUrl: 'https://ojay-mae.vercel.app');
      addTearDown(store.dispose);

      final budi = store.addGuest(name: 'Budi Santoso', phone: '081234567890');
      final siti = store.addGuest(name: 'Siti Aminah', phone: '085611112222');
      final andi = store.addGuest(name: 'Andi Wijaya', phone: '087712345678');

      expect(store.availableTemplatePresets, hasLength(3));

      final budiLink = store.buildLinkForGuest(budi);
      final sitiLink = store.buildLinkForGuest(siti);
      final andiLink = store.buildLinkForGuest(andi);

      store.updateGuestMessage(budi.id, 'Assalamualaikum Budi Santoso, linkmu: $budiLink');
      expect(store.guests.firstWhere((g) => g.id == budi.id).hasCustomMessage, isTrue);
      expect(
        store.buildMessageForGuest(store.guests.firstWhere((g) => g.id == budi.id)),
        'Assalamualaikum Budi Santoso, linkmu: $budiLink',
      );
      expect(store.availableTemplatePresets, hasLength(4));
      expect(store.availableTemplatePresets[3].name, 'Pesan: Budi Santoso');
      expect(store.availableTemplatePresets[3].body, 'Assalamualaikum {nama}, linkmu: {link}');

      // Same derived template pattern for another guest is deduplicated cleanly.
      store.updateGuestMessage(siti.id, 'Assalamualaikum Siti Aminah, linkmu: $sitiLink');
      expect(store.availableTemplatePresets, hasLength(4));

      // A different custom message adds another template option via markAsSent too.
      // Newer guests sit first in store.guests, so Andi (newest) and Siti share/order cleanly.
      store.markAsSent(andi.id, sentMessage: 'Hai Andi Wijaya, mampir ya ke $andiLink');
      expect(store.availableTemplatePresets, hasLength(5));
      expect(store.availableTemplatePresets[3].name, 'Pesan: Andi Wijaya');
      expect(store.availableTemplatePresets[3].body, 'Hai {nama}, mampir ya ke {link}');
      expect(store.availableTemplatePresets[4].name, 'Pesan: Siti Aminah');

      // Selecting derived preset applies its placeholder template to other guests.
      store.selectPreset(store.availableTemplatePresets[3]);
      expect(store.activePresetId, store.availableTemplatePresets[3].id);
      expect(
        store.renderActiveTemplateForGuest(budi),
        'Hai Budi Santoso, mampir ya ke $budiLink',
      );

      // Clearing custom messages removes derived presets.
      store.clearGuestCustomMessage(budi.id);
      store.clearGuestCustomMessage(siti.id);
      store.clearGuestCustomMessage(andi.id);
      expect(store.availableTemplatePresets, hasLength(3));
    });
  });

  group('InvitationDashboardScreen widget & routing tests', () {
    testWidgets('Route /dashboard opens cleaned WhatsApp dashboard directly', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.defaultRouteNameTestValue = '/dashboard';
      addTearDown(() {
        tester.platformDispatcher.clearDefaultRouteNameTestValue();
        tester.view.reset();
      });

      await tester.pumpWidget(const OjayMaeWeddingApp());
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(InvitationDashboardScreen), findsOneWidget);
      expect(find.text('Dashboard Undangan WA'), findsOneWidget);
      expect(find.text('100% Gratis • Direct WhatsApp'), findsNothing);
      expect(find.text('Domain Link Undangan'), findsNothing);
      expect(find.text('Lihat Undangan'), findsNothing);
      expect(find.text('Catatan (Opsional)'), findsNothing);
      expect(find.text('Simpan & Kirim'), findsNothing);
    });

    testWidgets('Only /dashboard opens dashboard; legacy routes and query params do not', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.defaultRouteNameTestValue = '/?page=dashboard';
      addTearDown(() {
        tester.platformDispatcher.clearDefaultRouteNameTestValue();
        tester.view.reset();
      });

      await tester.pumpWidget(const OjayMaeWeddingApp());
      await tester.pump();

      expect(find.byType(InvitationDashboardScreen), findsNothing);
      expect(find.byType(InvitationScreen), findsOneWidget);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/dashboard')), isTrue);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/dashboard/')), isTrue);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/admin')), isFalse);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/kirim')), isFalse);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/kirim-undangan')), isFalse);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/?page=dashboard')), isFalse);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/?mode=dashboard')), isFalse);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/?dashboard=1')), isFalse);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/#/dashboard')), isFalse);
      expect(OjayMaeWeddingApp.isDashboardRoute(Uri.parse('/?to=Budi')), isFalse);
    });

    testWidgets(
      'Desktop layout aligns select-all & quick-add, opens add popup without notes/send, and cleans export & cards',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final store = GuestDashboardStore(baseUrl: 'https://ojay-mae.vercel.app');
        addTearDown(store.dispose);

        await tester.pumpWidget(MaterialApp(home: InvitationDashboardScreen(store: store)));
        await tester.pump();

        // No top-left Add Guest card and no status filter buttons
        expect(find.text('Tambah Tamu'), findsNothing);
        expect(find.text('Semua'), findsNothing);
        expect(find.text('Sudah RSVP'), findsNothing);

        final filterWrap = find
            .ancestor(of: find.text('Semua Kategori'), matching: find.byType(Wrap))
            .first;
        expect(find.descendant(of: filterWrap, matching: find.text('Semua')), findsNothing);
        expect(find.descendant(of: filterWrap, matching: find.text('Belum Dikirim')), findsNothing);
        expect(find.descendant(of: filterWrap, matching: find.text('Terkirim')), findsNothing);
        expect(
          find.descendant(of: filterWrap, matching: find.text('Sudah Terkirim')),
          findsNothing,
        );
        expect(find.descendant(of: filterWrap, matching: find.text('Sudah RSVP')), findsNothing);
        expect(find.descendant(of: filterWrap, matching: find.text('Keluarga')), findsOneWidget);

        // All 4 summary stat cards share identical height on desktop
        final desktopStatHeights = [
          for (final label in const ['Total Tamu', 'Belum Dikirim', 'Sudah Terkirim', 'RSVP Masuk'])
            tester
                .getSize(find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first)
                .height,
        ];
        for (final h in desktopStatHeights) {
          expect(h, closeTo(desktopStatHeights.first, 0.01));
        }

        // Add first guest via quick-add popup form (no Catatan, no Simpan & Kirim)
        await tester.tap(find.text('Tambah Tamu Baru'));
        await tester.pumpAndSettle();

        final dialogFinder = find.byType(AlertDialog);
        await tester.enterText(
          find.descendant(
            of: dialogFinder,
            matching: find.widgetWithText(TextField, 'Nama Tamu *'),
          ),
          'Budi Santoso',
        );
        await tester.enterText(
          find.descendant(
            of: dialogFinder,
            matching: find.widgetWithText(TextField, 'Nomor WhatsApp (Opsional)'),
          ),
          '081234567890',
        );
        await tester.pump();

        await tester.tap(find.descendant(of: dialogFinder, matching: find.text('Tambah Daftar')));
        await tester.pumpAndSettle();

        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('+62 812-3456-7890'), findsOneWidget);
        expect(find.text('https://ojay-mae.vercel.app/?to=Budi%20Santoso'), findsOneWidget);
        expect(find.text('Preview'), findsNothing);

        // Verify PopupMenu on card has Edit & Hapus but no Preview Undangan
        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Preview Undangan'), findsNothing);
        expect(find.text('Edit Data Tamu'), findsOneWidget);
        await tester.tap(find.text('Edit Data Tamu'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Data Tamu'), findsOneWidget);
        expect(find.text('Catatan (Opsional)'), findsNothing);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        // Verify "Pilih semua" checkbox is outside the filter card, aligned horizontally with card checkbox,
        // and "Tambah Tamu Baru" button sits horizontally aligned at the right edge.
        final checkBoxes = find.byIcon(Icons.check_box_outline_blank_rounded);
        expect(checkBoxes, findsNWidgets(2));
        final selectAllDx = tester.getTopLeft(checkBoxes.first).dx;
        final itemCheckboxDx = tester.getTopLeft(checkBoxes.at(1)).dx;
        expect(selectAllDx, closeTo(itemCheckboxDx, 0.5));

        final selectAllCenterY = tester.getCenter(find.text('Pilih semua (1)')).dy;
        final quickAddFinder = find.text('Tambah Tamu Baru');
        expect(quickAddFinder, findsOneWidget);
        expect(tester.getCenter(quickAddFinder).dy, closeTo(selectAllCenterY, 2.0));

        // Tap quick add button -> opens popup Tambah Tamu Baru without notes or Simpan & Kirim WA
        await tester.tap(quickAddFinder);
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: find.byType(AlertDialog), matching: find.text('Tambah Tamu Baru')),
          findsOneWidget,
        );
        expect(find.text('Catatan (Opsional)'), findsNothing);
        expect(find.text('Simpan & Kirim WA'), findsNothing);
        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextField, 'Nama Tamu *'),
          ),
          'Tamu Baru',
        );
        await tester.pump();
        await tester.tap(
          find.descendant(of: find.byType(AlertDialog), matching: find.text('Tambah Daftar')),
        );
        await tester.pumpAndSettle();
        expect(store.totalGuests, 2);

        // Verify Export dialog removes Import button & Excel text
        await tester.tap(find.text('Backup / CSV'));
        await tester.pumpAndSettle();
        expect(find.text('Salin Data CSV'), findsOneWidget);
        expect(find.text('Salin Backup JSON'), findsOneWidget);
        expect(find.textContaining('Excel'), findsNothing);
        expect(find.text('Impor CSV / JSON Backup'), findsNothing);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Send first guest via WhatsApp marks guest as Terkirim
        await tester.tap(find.text('Kirim WhatsApp').first);
        await tester.pump();
        expect(store.sentCount, 1);

        // Add 2 more guests via Bulk Import modal (CSV)
        await tester.tap(find.text('Impor Massal'));
        await tester.pumpAndSettle();

        final bulkField = find.byType(TextField).last;
        await tester.enterText(bulkField, 'Siti Aminah, 085611112222\nRina Wijaya');
        await tester.pump();
        expect(find.text('Impor 2 Tamu'), findsOneWidget);

        await tester.tap(find.text('Impor 2 Tamu'));
        await tester.pumpAndSettle();

        expect(store.totalGuests, 4);
        expect(store.pendingCount, 3);

        // Launch Guided Queue for the 3 pending guests
        await tester.tap(find.text('Antrean Kirim (3)'));
        await tester.pumpAndSettle();

        expect(find.text('Antrean Kirim Cepat (Gratis)'), findsOneWidget);
        expect(find.text('Tamu 1 dari 3'), findsOneWidget);

        await tester.tap(find.text('Buka WhatsApp & Lanjut'));
        await tester.pump();
        await tester.tap(find.text('Buka WhatsApp & Lanjut'));
        await tester.pump();
        await tester.tap(find.text('Buka WhatsApp & Lanjut'));
        await tester.pump();
        expect(find.text('Antrean Selesai!'), findsOneWidget);

        await tester.tap(find.text('Selesai'));
        await tester.pumpAndSettle();

        expect(store.sentCount, 4);
        expect(store.pendingCount, 0);
      },
    );

    testWidgets('Mobile layout renders cleanly with tab switching and quick add modal', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final store = GuestDashboardStore(baseUrl: 'https://ojay-mae.vercel.app');
      addTearDown(store.dispose);

      await tester.pumpWidget(MaterialApp(home: InvitationDashboardScreen(store: store)));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Daftar Tamu (0)'), findsOneWidget);
      expect(find.text('Template Pesan'), findsOneWidget);

      // Mobile header action buttons are hidden by default and can expand/collapse via Menu/Tutup.
      expect(find.text('Impor Massal'), findsNothing);
      expect(find.text('Backup / CSV'), findsNothing);
      expect(find.text('Antrean Kirim (0)'), findsNothing);

      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.text('Impor Massal'), findsOneWidget);
      expect(find.text('Backup / CSV'), findsOneWidget);
      expect(find.text('Antrean Kirim (0)'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Impor Massal'), findsNothing);
      expect(find.text('Backup / CSV'), findsNothing);
      expect(find.text('Antrean Kirim (0)'), findsNothing);

      // All 4 summary stat cards also share identical height in mobile 2x2 grid
      final mobileStatHeights = [
        for (final label in const ['Total Tamu', 'Belum Dikirim', 'Sudah Terkirim', 'RSVP Masuk'])
          tester
              .getSize(find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first)
              .height,
      ];
      for (final h in mobileStatHeights) {
        expect(h, closeTo(mobileStatHeights.first, 0.01));
      }

      // Switch to Template Pesan tab and verify preset chips (no Domain Link or Backup & Pindah Perangkat card)
      await tester.tap(find.text('Template Pesan'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Domain Link Undangan'), findsNothing);
      expect(find.text('Backup & Pindah Perangkat'), findsNothing);
      expect(find.text('Kelola'), findsNothing);
      expect(find.text('Template Pesan WhatsApp'), findsOneWidget);
      expect(find.text('Santai & Sahabat'), findsOneWidget);

      await tester.tap(find.text('Santai & Sahabat'));
      await tester.pump();
      expect(store.activePresetId, 'santai_teman');

      // Switch back to guests tab and tap Tambah Tamu Baru
      await tester.tap(find.text('Daftar Tamu (0)'));
      await tester.pump();
      await tester.tap(find.text('Tambah Tamu Baru'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byType(BottomSheet), matching: find.text('Tambah Tamu Baru')),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Catatan (Opsional)'), findsNothing);
      expect(find.text('Simpan & Kirim WA'), findsNothing);
      await tester.enterText(find.widgetWithText(TextField, 'Nama Tamu *'), 'Dian Permata');
      await tester.pump();
      await tester.tap(find.text('Tambah Daftar'));
      await tester.pumpAndSettle();

      expect(store.totalGuests, 1);
      await tester.scrollUntilVisible(
        find.text('Dian Permata'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dian Permata'), findsOneWidget);
      expect(find.text('Pilih Kontak WA'), findsOneWidget);

      // Verify "Pilih semua -- Tambah Tamu Baru" row stays pinned at the top when scrolling down.
      store.importDrafts([
        for (var i = 1; i <= 12; i++)
          ParsedGuestDraft(
            name: 'Tamu Scroll $i',
            phone: '',
            category: 'Teman',
            note: '',
            isPhoneValid: true,
          ),
      ]);
      await tester.pump();

      final listScrollable = find.byType(Scrollable).first;
      final scrollableTop = tester.getTopLeft(listScrollable).dy;
      await tester.drag(listScrollable, const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(find.text('Total Tamu'), findsNothing);
      final selectAllFinder = find.text('Pilih semua (13)');
      final quickAddPinnedFinder = find.text('Tambah Tamu Baru');
      expect(selectAllFinder, findsOneWidget);
      expect(quickAddPinnedFinder, findsOneWidget);

      final pinnedSelectY = tester.getTopLeft(selectAllFinder).dy;
      final pinnedAddY = tester.getTopLeft(quickAddPinnedFinder).dy;
      expect(pinnedSelectY, greaterThanOrEqualTo(scrollableTop));
      expect(pinnedSelectY, lessThanOrEqualTo(scrollableTop + 28));
      expect(pinnedAddY, greaterThanOrEqualTo(scrollableTop));
      expect(pinnedAddY, lessThanOrEqualTo(scrollableTop + 24));

      // Tapping pinned "Pilih semua (13)" while scrolled selects all visible guests cleanly.
      await tester.tap(selectAllFinder);
      await tester.pump();
      expect(store.selectedIds, hasLength(13));
      expect(find.text('Kirim Terpilih (13)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Route / still opens InvitationScreen cleanly', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const OjayMaeWeddingApp(recipientName: 'Budi'));
      await tester.pump();

      expect(find.byType(InvitationScreen), findsOneWidget);
      expect(find.text('Buka Undangan'), findsOneWidget);
    });

    testWidgets(
      'Guest form displays optional WA info, picks single & multi-number contacts, and handles unsupported fallback (.vcf)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final store = GuestDashboardStore(baseUrl: 'https://ojay-mae.vercel.app');
        addTearDown(store.dispose);

        var pickScenario = 0;
        Future<ContactPickResult> mockPickContact() async {
          return switch (pickScenario) {
            0 => const ContactPickResult(
              status: .picked,
              contacts: [
                ContactCandidate(name: 'Budi Kontak', phones: ['6281234567890']),
              ],
            ),
            1 => const ContactPickResult(
              status: .picked,
              contacts: [
                ContactCandidate(
                  name: 'Multi Nomor',
                  phones: ['6281111111111', '6282222222222'],
                ),
              ],
            ),
            _ => const ContactPickResult(status: .unsupported),
          };
        }

        Future<ContactPickResult> mockPickVcfFile() async {
          return const ContactPickResult(
            status: .picked,
            contacts: [
              ContactCandidate(name: 'Siti vCard', phones: ['6285612345678']),
              ContactCandidate(name: 'Andi vCard', phones: ['6287712345678']),
            ],
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            home: InvitationDashboardScreen(
              store: store,
              onPickContact: mockPickContact,
              onPickContactFile: mockPickVcfFile,
            ),
          ),
        );
        await tester.pump();

        // 1. Open Tambah Tamu Baru -> info optional number & Pilih dari Kontak are visible.
        await tester.tap(find.text('Tambah Tamu Baru'));
        await tester.pumpAndSettle();

        expect(find.text('Pilih dari Kontak'), findsOneWidget);
        expect(
          find.textContaining('Nomor WA tidak wajib diisi'),
          findsOneWidget,
        );
        expect(
          find.textContaining('memilih kontak dari WhatsApp'),
          findsOneWidget,
        );

        // Pick single-phone contact when name is empty -> fills both name and phone.
        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();

        final nameField = find.widgetWithText(TextField, 'Nama Tamu *');
        final phoneField = find.widgetWithText(TextField, 'Nomor WhatsApp (Opsional)');
        expect(tester.widget<TextField>(nameField).controller?.text, 'Budi Kontak');
        expect(tester.widget<TextField>(phoneField).controller?.text, '+62 812-3456-7890');

        // Pick multi-phone contact when name is already filled -> preserves name, opens phone chooser.
        pickScenario = 1;
        await tester.enterText(nameField, 'Bapak Budi & Ibu');
        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();

        expect(find.text('Pilih Nomor untuk Multi Nomor'), findsOneWidget);
        await tester.tap(find.text('+62 822-2222-2222'));
        await tester.pumpAndSettle();

        expect(tester.widget<TextField>(nameField).controller?.text, 'Bapak Budi & Ibu');
        expect(tester.widget<TextField>(phoneField).controller?.text, '+62 822-2222-2222');

        await tester.tap(find.text('Tambah Daftar'));
        await tester.pumpAndSettle();
        expect(store.guests.first.name, 'Bapak Budi & Ibu');
        expect(store.guests.first.phone, '6282222222222');

        // 2. Unsupported browser fallback -> opens guidance dialog & picks from .vcf contact list.
        pickScenario = 2;
        await tester.tap(find.text('Tambah Tamu Baru'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Akses daftar kontak langsung'), findsOneWidget);
        expect(find.text('Pilih File Kontak (.vcf)'), findsOneWidget);

        await tester.tap(find.text('Pilih File Kontak (.vcf)'));
        await tester.pumpAndSettle();

        expect(find.text('Pilih Kontak (2)'), findsOneWidget);
        await tester.tap(find.text('Siti vCard'));
        await tester.pumpAndSettle();

        expect(
          tester.widget<TextField>(find.widgetWithText(TextField, 'Nama Tamu *')).controller?.text,
          'Siti vCard',
        );
        expect(
          tester
              .widget<TextField>(find.widgetWithText(TextField, 'Nomor WhatsApp (Opsional)'))
              .controller
              ?.text,
          '+62 856-1234-5678',
        );

        await tester.tap(find.text('Tambah Daftar'));
        await tester.pumpAndSettle();
        expect(store.totalGuests, 2);

        // 3. Adding guest without WA number works and shows 'Pilih Kontak WA'.
        await tester.tap(find.text('Tambah Tamu Baru'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Nama Tamu *'),
          'Tamu Tanpa WA',
        );
        await tester.tap(find.text('Tambah Daftar'));
        await tester.pumpAndSettle();

        expect(store.totalGuests, 3);
        expect(
          store.guests.where((guest) => guest.name == 'Tamu Tanpa WA').single.hasPhone,
          isFalse,
        );
        expect(find.text('Pilih Kontak WA'), findsOneWidget);

        // 4. Edit Data Tamu also displays 'Pilih dari Kontak' & optional WA info.
        final firstMenuButton = find.byIcon(Icons.more_vert_rounded).first;
        await tester.ensureVisible(firstMenuButton);
        await tester.tap(firstMenuButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Data Tamu'));
        await tester.pumpAndSettle();

        expect(find.text('Pilih dari Kontak'), findsOneWidget);
        expect(find.textContaining('Nomor WA tidak wajib diisi'), findsOneWidget);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Picking contact twice updates both name and phone unless user typed custom name, and .failed shows fallback sheet',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final store = GuestDashboardStore(baseUrl: 'https://ojay-mae.vercel.app');
        addTearDown(store.dispose);

        var pickScenario = 0;
        Future<ContactPickResult> mockPickContact() async {
          return switch (pickScenario) {
            0 => const ContactPickResult(
              status: .picked,
              contacts: [
                ContactCandidate(name: 'Budi Pertama', phones: ['6281111111111']),
              ],
            ),
            1 => const ContactPickResult(
              status: .picked,
              contacts: [
                ContactCandidate(name: 'Andi Kedua', phones: ['6282222222222']),
              ],
            ),
            2 => const ContactPickResult(
              status: .picked,
              contacts: [
                ContactCandidate(
                  name: 'Multi Ketiga',
                  phones: ['6283333333333', '6284444444444'],
                ),
              ],
            ),
            _ => const ContactPickResult(status: .failed),
          };
        }

        await tester.pumpWidget(
          MaterialApp(
            home: InvitationDashboardScreen(
              store: store,
              onPickContact: mockPickContact,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Tambah Tamu Baru'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);

        final nameField = find.widgetWithText(TextField, 'Nama Tamu *');
        final phoneField = find.widgetWithText(TextField, 'Nomor WhatsApp (Opsional)');

        // Pick 1 -> fills name & phone.
        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(nameField).controller?.text, 'Budi Pertama');
        expect(tester.widget<TextField>(phoneField).controller?.text, '+62 811-1111-1111');

        // Pick 2 inside the SAME popup -> updates BOTH name and phone.
        pickScenario = 1;
        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(nameField).controller?.text, 'Andi Kedua');
        expect(tester.widget<TextField>(phoneField).controller?.text, '+62 822-2222-2222');

        // Pick 3 (multi-phone) inside the SAME popup -> updates BOTH name and chosen phone.
        pickScenario = 2;
        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();
        expect(find.text('Pilih Nomor untuk Multi Ketiga'), findsOneWidget);
        await tester.tap(find.text('+62 844-4444-4444'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(nameField).controller?.text, 'Multi Ketiga');
        expect(tester.widget<TextField>(phoneField).controller?.text, '+62 844-4444-4444');

        // Manual edit to name IS preserved when picking another contact afterwards.
        await tester.enterText(nameField, 'Keluarga Budi Khusus');
        pickScenario = 0;
        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(nameField).controller?.text, 'Keluarga Budi Khusus');
        expect(tester.widget<TextField>(phoneField).controller?.text, '+62 811-1111-1111');

        // Contact picker runtime failure (e.g. Opera Android) opens fallback BottomSheet with .vcf option.
        pickScenario = 3;
        await tester.tap(find.text('Pilih dari Kontak'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsWidgets);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.textContaining('Opera'), findsOneWidget);
        expect(find.text('Pilih File Kontak (.vcf)'), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tambah Daftar'));
        await tester.pumpAndSettle();
        expect(store.totalGuests, 1);
        expect(store.guests.single.name, 'Keluarga Budi Khusus');
        expect(store.guests.single.phone, '6281111111111');
      },
    );

    testWidgets(
      'Mobile uses BottomSheet for all popups, 3-dot Lihat Isi Pesan edits guest message, and derives Template Pesan item',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final store = GuestDashboardStore(baseUrl: 'https://ojay-mae.vercel.app');
        addTearDown(store.dispose);
        final citra = store.addGuest(name: 'Citra Lestari', phone: '081234567890');

        await tester.pumpWidget(MaterialApp(home: InvitationDashboardScreen(store: store)));
        await tester.pump();

        // Verify mobile header action popups all open in BottomSheet, not AlertDialog.
        await tester.tap(find.text('Menu'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Backup / CSV'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Tutup')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Impor Massal'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Antrean Kirim (1)'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Tutup')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Open 3-dot menu -> Lihat Isi Pesan -> opens BottomSheet.
        final menuBtn = find.byIcon(Icons.more_vert_rounded).first;
        await tester.ensureVisible(menuBtn);
        await tester.tap(menuBtn);
        await tester.pumpAndSettle();
        expect(find.text('Lihat Isi Pesan'), findsOneWidget);

        await tester.tap(find.text('Lihat Isi Pesan'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.descendant(of: find.byType(BottomSheet), matching: find.text('Isi Pesan Undangan')),
          findsOneWidget,
        );
        expect(find.text('Reset Template'), findsNothing);
        expect(tester.takeException(), isNull);

        // Edit guest message and save.
        final citraLink = store.buildLinkForGuest(citra);
        final msgField = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        );
        await tester.enterText(
          msgField,
          'Halo Citra Lestari, yuk sempatkan hadir via $citraLink ya!',
        );
        await tester.pump();
        await tester.tap(find.text('Simpan Pesan'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(store.guests.single.hasCustomMessage, isTrue);
        expect(find.text('Pesan Khusus'), findsOneWidget);

        // Template Pesan tab now includes derived item 'Pesan: Citra Lestari'.
        await tester.tap(find.text('Template Pesan'));
        await tester.pumpAndSettle();
        expect(find.text('Pesan: Citra Lestari'), findsOneWidget);

        await tester.tap(find.text('Pesan: Citra Lestari'));
        await tester.pump();
        expect(store.templateText, 'Halo {nama}, yuk sempatkan hadir via {link} ya!');
        expect(tester.takeException(), isNull);

        // Switch back to guests tab and Reset Template -> removes badge and derived item.
        await tester.tap(find.text('Daftar Tamu (1)'));
        await tester.pumpAndSettle();
        final menuBtnAgain = find.byIcon(Icons.more_vert_rounded).first;
        await tester.ensureVisible(menuBtnAgain);
        await tester.tap(menuBtnAgain);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Isi Pesan'));
        await tester.pumpAndSettle();

        expect(find.text('Reset Template'), findsOneWidget);
        await tester.tap(find.text('Reset Template'));
        await tester.pumpAndSettle();

        expect(store.guests.single.hasCustomMessage, isFalse);
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Tutup')));
        await tester.pumpAndSettle();
        expect(find.text('Pesan Khusus'), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Template Pesan'));
        await tester.pumpAndSettle();
        expect(find.text('Pesan: Citra Lestari'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Desktop viewport keeps AlertDialog for Lihat Isi Pesan popup', (tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final store = GuestDashboardStore(baseUrl: 'https://ojay-mae.vercel.app');
      addTearDown(store.dispose);
      store.addGuest(name: 'Dimas Pratama', phone: '081234567890');

      await tester.pumpWidget(MaterialApp(home: InvitationDashboardScreen(store: store)));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Isi Pesan'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.descendant(of: find.byType(AlertDialog), matching: find.text('Isi Pesan Undangan')),
        findsOneWidget,
      );

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
