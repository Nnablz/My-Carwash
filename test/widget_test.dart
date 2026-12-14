import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:protein/di/providers.dart';
import 'package:protein/main.dart';
import 'package:protein/services/export_service.dart';
import 'package:protein/services/qris_service.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:zxing2/qrcode.dart';

Directory _createTempExportDir() {
  final baseTmp = Directory(r'd:\code\Protein\build\.tmp');
  if (!baseTmp.existsSync()) {
    baseTmp.createSync(recursive: true);
  }
  final dir = baseTmp.createTempSync('widget_export_');
  addTearDown(() {
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  });
  return dir;
}

Future<void> _pumpApp(
  WidgetTester tester, {
  bool showInitialTutorial = false,
  QrImagePicker? qrisPicker,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final exportDir = _createTempExportDir();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isFirebaseReadyProvider.overrideWithValue(false),
        showInitialTutorialProvider.overrideWithValue(showInitialTutorial),
        if (qrisPicker != null)
          qrisImagePickerProvider.overrideWithValue(qrisPicker),
        exportServiceProvider.overrideWithValue(
          CsvExportService(directoryResolver: () async => exportDir.path),
        ),
      ],
      child: const ClearWashApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Uint8List _encodeTestQrPng(String payload) {
  final qrCode = Encoder.encode(payload, ErrorCorrectionLevel.m);
  final matrix = qrCode.matrix!;
  const moduleSize = 6;
  const quiet = 4;
  final size = (matrix.width + quiet * 2) * moduleSize;
  final canvas = img.Image(width: size, height: size);
  img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
  for (var my = 0; my < matrix.height; my++) {
    for (var mx = 0; mx < matrix.width; mx++) {
      if (matrix.get(mx, my) == 1) {
        final px = (mx + quiet) * moduleSize;
        final py = (my + quiet) * moduleSize;
        img.fillRect(
          canvas,
          x1: px,
          y1: py,
          x2: px + moduleSize - 1,
          y2: py + moduleSize - 1,
          color: img.ColorRgb8(6, 27, 49),
        );
      }
    }
  }
  return Uint8List.fromList(img.encodePng(canvas));
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _createBlankCashOrder(
  WidgetTester tester, {
  String plate = 'B 7777 CW',
}) async {
  final plateField = find.byType(TextField).first;
  await tester.ensureVisible(plateField);
  await tester.enterText(plateField, plate);
  await tester.pumpAndSettle();

  await tester.tap(find.text('Pilih Metode Pembayaran'));
  await tester.pumpAndSettle();
  await _tapVisible(tester, find.text('Tunai (Cash)'));
  await _tapVisible(tester, find.text('Konfirmasi & Cetak Tiket'));
  expect(find.text('Tiket Berhasil Dicetak!'), findsOneWidget);
}

void main() {
  group('TelU Carwash POS End-to-End Widget Tests', () {
    testWidgets(
      'Onboarding tutorial & blank workspace: steps through 4-slide guide, updates cashier profile, and shows empty queue guidance',
      (WidgetTester tester) async {
        await _pumpApp(tester, showInitialTutorial: true);

        // Step 1/4 opens automatically on a blank workspace
        expect(find.text('PANDUAN (1/4)'), findsOneWidget);
        expect(find.text('TelU Carwash POS Siap Digunakan'), findsOneWidget);

        // Configure cashier from tutorial step 1
        await _tapVisible(
          tester,
          find.text('Atur Nama Kasir & Modal Awal'),
        );
        expect(find.text('Profil Operasional TelU Carwash'), findsOneWidget);
        final cashierField = find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(TextField),
            )
            .at(0);
        await tester.enterText(cashierField, 'Kasir Dinda');
        await _tapVisible(tester, find.text('Simpan Profil Shift'));
        expect(find.text('Kasir Dinda'), findsOneWidget);

        // Reopen tutorial anytime from AppBar help button & advance through 4 steps
        await _tapVisible(tester, find.byTooltip('Panduan Tutorial POS'));
        expect(find.text('PANDUAN (1/4)'), findsOneWidget);
        await _tapVisible(tester, find.text('Lanjut'));
        expect(find.text('PANDUAN (2/4)'), findsOneWidget);
        await _tapVisible(tester, find.text('Lanjut'));
        expect(find.text('PANDUAN (3/4)'), findsOneWidget);
        await _tapVisible(tester, find.text('Lanjut'));
        expect(find.text('PANDUAN (4/4)'), findsOneWidget);
        await _tapVisible(tester, find.text('Mulai Gunakan POS'));
        expect(find.text('PANDUAN (4/4)'), findsNothing);

        // Blank Antrian shows helpful onboarding card & 0 active units
        await tester.tap(find.text('Antrian'));
        await tester.pumpAndSettle();
        expect(find.text('0 KENDARAAN AKTIF'), findsOneWidget);
        expect(find.text('Antrian Masih Kosong'), findsOneWidget);
        expect(find.text('Buka Kasir'), findsOneWidget);
        await _tapVisible(tester, find.text('Buka Kasir'));
        expect(find.text('Tipe Kendaraan'), findsOneWidget);
      },
    );

    testWidgets(
      'Kasir cash registration: starts blank, toggles Mobil/Motor, cascades brand/series/Lainnya, normalizes plate, processes cash payment, and opens receipt modal',
      (WidgetTester tester) async {
        await _pumpApp(tester);

        // Initial blank app bar & Kasir shell verification
        expect(find.text('Kasir TelU'), findsOneWidget);
        expect(find.text('DEV • LOCAL'), findsOneWidget);
        expect(find.text('Tipe Kendaraan'), findsOneWidget);
        expect(find.text('Toyota'), findsOneWidget);
        expect(find.text('Agya'), findsOneWidget);
        expect(find.text('Cuci Mobil Kecil'), findsOneWidget);

        // Toggle Motor / Mobil and verify catalog + package updates
        await _tapVisible(tester, find.text('Motor'));
        expect(find.text('Honda'), findsOneWidget);
        expect(find.text('Beat'), findsOneWidget);
        expect(find.text('Cuci Motor Kecil'), findsOneWidget);
        expect(find.text('Cuci Motor Sedang'), findsOneWidget);
        expect(find.text('Cuci Motor Besar'), findsOneWidget);

        await _tapVisible(tester, find.text('Mobil'));
        expect(find.text('Cuci Mobil Kecil'), findsOneWidget);
        expect(find.text('Cuci Mobil Sedang'), findsOneWidget);
        expect(find.text('Cuci Mobil Besar'), findsOneWidget);

        // Select Fortuner from Seri / Model dropdown -> O(1) auto-selects Besar (Rp 100.000)
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('series_mobil_Toyota_Agya')),
        );
        await _tapVisible(tester, find.text('Fortuner').last);
        expect(find.text('Rp 100.000'), findsWidgets);

        // Select 'Lainnya' -> reveals custom 'Seri / Model Lainnya' TextField
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('series_mobil_Toyota_Fortuner')),
        );
        await _tapVisible(tester, find.text('Lainnya').last);
        expect(find.text('Seri / Model Lainnya'), findsOneWidget);

        // Empty submission when custom series is selected shows inline validation error
        await tester.tap(find.text('Pilih Metode Pembayaran'));
        await tester.pumpAndSettle();
        expect(
          find.text('Lengkapi Seri / Model dan Plat Nomor kendaraan terlebih dahulu.'),
          findsOneWidget,
        );

        // Fill Seri / Model Lainnya and Nomor Polisi (stripped spaces + uppercased)
        final modelField = find.byType(TextField).at(0);
        final plateField = find.byType(TextField).at(1);
        await tester.ensureVisible(modelField);
        await tester.enterText(modelField, 'Avanza Veloz');
        await tester.ensureVisible(plateField);
        await tester.enterText(plateField, 'b 7777 cw');
        await tester.pumpAndSettle();

        expect(find.text('PREVIEW PLAT:'), findsOneWidget);
        expect(find.text('B7777CW'), findsNWidgets(2));

        // Open Payment Modal
        await tester.tap(find.text('Pilih Metode Pembayaran'));
        await tester.pumpAndSettle();

        expect(find.text('Tunai (Cash)'), findsOneWidget);
        expect(find.text('QRIS'), findsOneWidget);

        // Select Cash method & pay Rp 150.000 for Rp 100.000 large package
        await _tapVisible(tester, find.text('Tunai (Cash)'));
        expect(find.text('Pembayaran Tunai (Cash)'), findsOneWidget);

        await _tapVisible(tester, find.text('150rb'));
        expect(find.text('Kembalian'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Rp 50.000'),
          ),
          findsOneWidget,
        );

        await _tapVisible(tester, find.text('Konfirmasi & Cetak Tiket'));

        // Verify Receipt Modal for first ticket on blank workspace (#001)
        expect(find.text('Tiket Berhasil Dicetak!'), findsOneWidget);
        expect(find.text('ANTRIAN #001'), findsOneWidget);
        expect(find.text('LUNAS'), findsOneWidget);
        expect(find.text('Toyota Avanza Veloz'), findsOneWidget);
        expect(find.text('B7777CW'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Rp 50.000'),
          ),
          findsOneWidget,
        );

        // Toggle 58mm thermal preview and finish registration
        await _tapVisible(tester, find.text('Preview 58mm'));
        expect(find.textContaining('TELU CARWASH POS'), findsOneWidget);

        await _tapVisible(tester, find.text('Selesai & Registrasi Baru'));
        expect(find.text('Tiket Berhasil Dicetak!'), findsNothing);
        // Active queue badge updated from 0 to 1
        expect(find.text('1'), findsOneWidget);
      },
    );

    testWidgets(
      'Kasir QRIS flow: renders QrImageView and gates Cetak Tiket until Foto Bukti Pembayaran is attached',
      (WidgetTester tester) async {
        await _pumpApp(tester);

        // Switch to Motor and pick Vario 160 from catalog dropdown
        await _tapVisible(tester, find.text('Motor'));
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('series_motor_Honda_Beat')),
        );
        await _tapVisible(tester, find.text('Vario 160').last);

        // Enter license plate (auto-uppercased & stripped of spaces)
        final plateField = find.byType(TextField).first;
        await tester.ensureVisible(plateField);
        await tester.enterText(plateField, 'b 5555 mtr');
        await tester.pumpAndSettle();
        expect(find.text('B5555MTR'), findsNWidgets(2));

        // Open Payment Modal and choose QRIS
        await tester.tap(find.text('Pilih Metode Pembayaran'));
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.text('QRIS'));

        expect(find.text('Pembayaran QRIS'), findsOneWidget);
        expect(find.byType(QrImageView), findsOneWidget);
        expect(find.text('Menunggu Pembayaran Customer...'), findsOneWidget);

        // Cetak Tiket must be disabled before proof attachment
        final printButtonFinder = find.ancestor(
          of: find.text('Cetak Tiket'),
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        expect(printButtonFinder, findsOneWidget);
        expect(
          tester.widget<ButtonStyleButton>(printButtonFinder).onPressed,
          isNull,
        );

        // Attach QRIS proof
        await _tapVisible(tester, find.text('Foto Bukti Pembayaran'));
        expect(find.text('Bukti Pembayaran Terlampir'), findsOneWidget);
        expect(find.text('Ganti'), findsOneWidget);
        expect(
          tester.widget<ButtonStyleButton>(printButtonFinder).onPressed,
          isNotNull,
        );

        // Submit QRIS order and verify Receipt Modal
        await _tapVisible(tester, find.text('Cetak Tiket'));
        expect(find.text('Tiket Berhasil Dicetak!'), findsOneWidget);
        expect(find.text('ANTRIAN #001'), findsOneWidget);
        expect(find.text('LUNAS'), findsOneWidget);
        expect(find.text('B5555MTR'), findsOneWidget);

        // Jump to Antrian directly from Receipt Modal
        await _tapVisible(tester, find.text('Lihat Antrian'));
        expect(find.text('1 KENDARAAN AKTIF'), findsOneWidget);
      },
    );

    testWidgets(
      'Antrian flow: receives order from Kasir, filters queue, assigns bay, marks washing ready, hands over key, and jumps back to Kasir',
      (WidgetTester tester) async {
        await _pumpApp(tester);

        // Register first vehicle from blank Kasir screen and navigate to Antrian
        await _createBlankCashOrder(tester, plate: 'D1092ABT');
        await _tapVisible(tester, find.text('Lihat Antrian'));

        expect(find.text('1 KENDARAAN AKTIF'), findsOneWidget);
        expect(find.text('DAFTAR ANTRIAN (SEMUA)'), findsOneWidget);
        expect(find.text('1 Unit'), findsOneWidget);
        expect(find.text('D1092ABT'), findsOneWidget);

        // Switch filter chips
        await _tapVisible(tester, find.text('Tunggu'));
        expect(find.text('DAFTAR ANTRIAN (TUNGGU)'), findsOneWidget);
        expect(find.text('1 Unit'), findsOneWidget);

        // Assign waiting vehicle (CW-001 / D1092ABT) to available BAY 01
        await _tapVisible(tester, find.text('MULAI CUCI - MASUKKAN KE BAY'));
        expect(find.text('ALOKASI BAY & OPERATOR'), findsOneWidget);
        expect(find.text('Mulai Cuci CW-001'), findsOneWidget);

        await _tapVisible(
          tester,
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.widgetWithText(ChoiceChip, 'BAY 01'),
          ),
        );
        await _tapVisible(
          tester,
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.widgetWithText(ChoiceChip, 'Asep'),
          ),
        );
        await _tapVisible(tester, find.text('Konfirmasi & Mulai Cuci'));

        expect(find.text('D1092ABT masuk ke BAY 01 (Asep).'), findsOneWidget);
        expect(find.text('0 Unit'), findsOneWidget);

        // Mark washing vehicle ready
        await _tapVisible(tester, find.text('Cuci'));
        expect(find.text('1 Unit'), findsOneWidget);
        await _tapVisible(
          tester,
          find.text('SELESAI CUCI (KE FINISHING)').first,
        );
        expect(
          find.textContaining('selesai dicuci dan siap diambil.'),
          findsOneWidget,
        );
        expect(find.text('0 Unit'), findsOneWidget);

        // Hand over ready vehicle's key
        await _tapVisible(tester, find.text('Siap'));
        expect(find.text('1 Unit'), findsOneWidget);
        await _tapVisible(
          tester,
          find.text('SERAHKAN KUNCI / AMBIL').first,
        );
        expect(
          find.textContaining('Serah terima kunci'),
          findsOneWidget,
        );
        expect(find.text('0 KENDARAAN AKTIF'), findsOneWidget);

        // Allow the handover SnackBar to auto-dismiss before tapping the bottom CTA
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Tap INPUT KENDARAAN BARU to jump back to Kasir
        await _tapVisible(tester, find.text('INPUT KENDARAAN BARU'));
        expect(find.text('Tipe Kendaraan'), findsOneWidget);
        expect(find.text('Pilih Metode Pembayaran'), findsOneWidget);
      },
    );

    testWidgets(
      'Shift flow: sets opening cash, records transaction, exports CSV/Excel dialog, checks Samakan Saldo for MATCH, closes shift, and reopens shift',
      (WidgetTester tester) async {
        await _pumpApp(tester);

        // First set opening cash modal via Shift banner setup
        await tester.tap(find.text('Shift'));
        await tester.pumpAndSettle();
        expect(find.text('Kasir TelU'), findsWidgets);
        expect(find.text('Rp 0'), findsWidgets);

        await _tapVisible(tester, find.text('Atur Kasir'));
        final openingCashField = find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(TextField),
            )
            .at(3);
        await tester.enterText(openingCashField, '200000');
        await _tapVisible(tester, find.text('Simpan Profil Shift'));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Record one Rp 50.000 cash order in Kasir
        await tester.tap(find.text('Kasir'));
        await tester.pumpAndSettle();
        await _createBlankCashOrder(tester, plate: 'B1000TCW');
        await _tapVisible(tester, find.text('Selesai & Registrasi Baru'));

        // Switch to Shift tab and check recorded totals
        await tester.tap(find.text('Shift'));
        await tester.pumpAndSettle();
        expect(find.text('AKTIF'), findsOneWidget);
        expect(find.text('Rp 50.000'), findsWidgets);
        expect(find.text('1 Unit'), findsNWidgets(2));

        // Export CSV / Excel & verify export dialog + Salin CSV
        String? copiedClipboardText;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall call) async {
            if (call.method == 'Clipboard.setData') {
              copiedClipboardText =
                  (call.arguments as Map<Object?, Object?>)['text'] as String?;
            }
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          );
        });

        final exportButton = find.text('Export CSV / Excel');
        await tester.ensureVisible(exportButton);
        await tester.pumpAndSettle();
        await tester.tap(exportButton);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          if (find.text('Export Laporan Excel / CSV').evaluate().isNotEmpty) {
            break;
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
        }
        await tester.pumpAndSettle();

        expect(find.text('Export Laporan Excel / CSV'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('1 transaksi'),
          ),
          findsOneWidget,
        );
        expect(
          find.text('UTF-8 BOM Excel-ready (siap dibuka langsung di Microsoft Excel)'),
          findsOneWidget,
        );
        expect(find.text('PREVIEW CSV'), findsOneWidget);
        expect(find.text('Salin CSV'), findsOneWidget);

        await tester.tap(find.text('Salin CSV'));
        await tester.pumpAndSettle();
        expect(find.text('CSV Disalin'), findsOneWidget);
        expect(
          copiedClipboardText,
          startsWith(CsvExportService.utf8Bom),
        );
        expect(
          copiedClipboardText,
          contains('LAPORAN TRANSAKSI SHIFT TELU CARWASH POS'),
        );
        expect(
          find.text('Isi CSV berhasil disalin ke clipboard.'),
          findsOneWidget,
        );

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Tutup'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Export Laporan Excel / CSV'), findsNothing);

        // Introduce discrepancy against Rp 250.000 expected cash, then tap Samakan Saldo
        final cashCountField = find.byType(TextField).at(0);
        await tester.ensureVisible(cashCountField);
        await tester.pumpAndSettle();
        await tester.enterText(cashCountField, '200000');
        await tester.pumpAndSettle();
        expect(find.text('SELISIH -Rp 50.000'), findsOneWidget);

        await _tapVisible(tester, find.text('Samakan Saldo'));
        expect(find.text('MATCH (Rp 0)'), findsOneWidget);

        // Enter supervisor notes
        final notesField = find.byType(TextField).at(1);
        await tester.ensureVisible(notesField);
        await tester.pumpAndSettle();
        await tester.enterText(
          notesField,
          'Kas laci cocok dan semua unit terdata.',
        );
        await tester.pumpAndSettle();

        // Close shift and confirm dialog
        await _tapVisible(
          tester,
          find.text('TUTUP SHIFT & CETAK REKAPITULASI'),
        );
        expect(find.text('Tutup Shift & Cetak Rekap?'), findsOneWidget);
        await _tapVisible(tester, find.text('Ya, Tutup Shift'));

        // Verify shift closing receipt modal (showShiftReceiptModal)
        expect(find.text('Rekapitulasi Tutup Shift'), findsOneWidget);
        expect(find.text('MATCH'), findsOneWidget);
        expect(find.textContaining('LAPORAN TUTUP SHIFT'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.textContaining('Kas laci cocok dan semua unit'),
          ),
          findsOneWidget,
        );

        await _tapVisible(tester, find.text('Tutup'));
        expect(find.text('Rekapitulasi Tutup Shift'), findsNothing);

        // Closed shift UI state
        expect(find.text('TUTUP'), findsOneWidget);
        expect(find.text('Lihat Rekapitulasi Tutup Shift'), findsOneWidget);

        // Reopen shift
        await _tapVisible(tester, find.text('BUKA SHIFT BARU (DEMO)'));
        expect(
          find.text('Shift baru (demo) dibuka dan siap digunakan.'),
          findsOneWidget,
        );
        expect(find.text('AKTIF'), findsOneWidget);
        expect(find.text('Shift Berikutnya'), findsWidgets);
        expect(find.text('0 Unit'), findsNWidgets(3));
      },
    );

    testWidgets(
      'Cross-tab operational guards: cancels waiting order in Antrian and blocks/reopens Kasir when shift is closed',
      (WidgetTester tester) async {
        await _pumpApp(tester);

        // 1. Register waiting order CW-001 then cancel it from Antrian
        await _createBlankCashOrder(tester, plate: 'B1234CXL');
        await _tapVisible(tester, find.text('Lihat Antrian'));
        await _tapVisible(tester, find.text('Tunggu'));
        expect(find.text('1 Unit'), findsOneWidget);

        await _tapVisible(tester, find.byIcon(Icons.close_rounded));
        expect(find.text('Batalkan Antrian?'), findsOneWidget);
        await _tapVisible(tester, find.text('Ya, Batalkan'));
        expect(find.text('Pesanan CW-001 dibatalkan.'), findsOneWidget);
        expect(find.text('0 Unit'), findsOneWidget);

        // 2. Close shift from Shift tab
        await tester.tap(find.text('Shift'));
        await tester.pumpAndSettle();
        await _tapVisible(
          tester,
          find.text('TUTUP SHIFT & CETAK REKAPITULASI'),
        );
        await _tapVisible(tester, find.text('Ya, Tutup Shift'));
        await _tapVisible(tester, find.text('Tutup'));

        // 3. Switch back to Kasir and verify locked banner + reopen from Kasir
        await tester.tap(find.text('Kasir'));
        await tester.pumpAndSettle();
        expect(find.text('Shift Kasir Sudah Ditutup'), findsOneWidget);

        final checkoutButton = find.ancestor(
          of: find.text('Pilih Metode Pembayaran'),
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        expect(
          tester.widget<ButtonStyleButton>(checkoutButton).onPressed,
          isNull,
        );

        await _tapVisible(tester, find.text('Buka Shift Baru'));
        expect(
          find.text('Shift baru berhasil dibuka dan siap menerima transaksi.'),
          findsOneWidget,
        );
        expect(find.text('Shift Kasir Sudah Ditutup'), findsNothing);
        expect(
          tester.widget<ButtonStyleButton>(checkoutButton).onPressed,
          isNotNull,
        );
      },
    );

    testWidgets(
      'Settings QR digitization flow: picks static QRIS PNG from gallery, converts to dynamic QRIS, and applies to checkout',
      (WidgetTester tester) async {
        final ownerStaticQr = QrisService.buildDefaultQrisPayload(
          amount: 0,
          nmid: 'ID2026998877665',
          reference: 'OUTLET01',
          merchantName: 'WARUNG CUCI MANTAP',
          city: 'BANDUNG',
        );
        final pickedBytes = _encodeTestQrPng(ownerStaticQr);

        await _pumpApp(
          tester,
          qrisPicker: (_) async => PickedQrImage(
            bytes: pickedBytes,
            fileName: 'qris_warung.png',
          ),
        );

        // Open Settings from the top AppBar gear button
        await _tapVisible(tester, find.byTooltip('Pengaturan Outlet & QRIS'));
        expect(find.text('Pengaturan TelU Carwash'), findsOneWidget);
        expect(find.text('BAWAAN APLIKASI'), findsOneWidget);

        // Pick owner's existing QR from Gallery -> decodes to Dynamic QRIS
        await _tapVisible(tester, find.text('Pilih dari Galeri'));
        expect(find.text('QRIS DINAMIS'), findsOneWidget);
        expect(find.text('WARUNG CUCI MANTAP'), findsOneWidget);
        expect(find.text('NMID: ID2026998877665'), findsOneWidget);
        expect(find.text('Sumber: qris_warung.png'), findsOneWidget);
        expect(find.text('Nominal Tagihan Otomatis'), findsOneWidget);

        // Close Settings sheet
        await _tapVisible(tester, find.byTooltip('Tutup'));
        expect(find.text('Pengaturan TelU Carwash'), findsNothing);

        // Checkout using QRIS and verify digitized merchant QRIS appears live
        final plateField = find.byType(TextField).first;
        await tester.ensureVisible(plateField);
        await tester.enterText(plateField, 'B1234QRS');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pilih Metode Pembayaran'));
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.text('QRIS'));

        expect(find.text('WARUNG CUCI MANTAP'), findsOneWidget);
        expect(find.text('NMID: ID2026998877665'), findsOneWidget);
        expect(find.text('QRIS DINAMIS'), findsOneWidget);
        expect(find.byType(QrImageView), findsOneWidget);
      },
    );
  });
}
