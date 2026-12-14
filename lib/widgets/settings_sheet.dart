import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../di/providers.dart';
import '../models/qris_config.dart';
import '../theme/clearwash_theme.dart';

/// Active tab inside the TelU Carwash POS Settings modal sheet.
enum SettingsSection {
  qris('QRIS Digital'),
  cashier('Kasir & Shift');

  const SettingsSection(this.label);

  final String label;
}

/// Opens the TelU Carwash Settings sheet combining QRIS digitization and
/// cashier/shift profile settings, both persisted to Firestore when online.
Future<void> showAppSettingsModal(
  BuildContext context,
  WidgetRef ref, {
  SettingsSection initialSection = SettingsSection.qris,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SettingsModalSheet(initialSection: initialSection),
  );
}

class _SettingsModalSheet extends ConsumerStatefulWidget {
  const _SettingsModalSheet({required this.initialSection});

  final SettingsSection initialSection;

  @override
  ConsumerState<_SettingsModalSheet> createState() =>
      _SettingsModalSheetState();
}

class _SettingsModalSheetState extends ConsumerState<_SettingsModalSheet> {
  late SettingsSection _activeSection;

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: ClearWashTheme.sheetDecoration(),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClearWashTheme.sheetGrabber(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PENGATURAN OUTLET',
                          style: ClearWashTheme.sectionLabelStyle(
                            fontSize: 10.5,
                            color: ClearWashTheme.actionCobalt,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pengaturan TelU Carwash',
                          style: ClearWashTheme.headingStyle(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: ClearWashTheme.slateMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EFF6),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ClearWashTheme.borderHairline),
                ),
                child: Row(
                  children: SettingsSection.values
                      .map((section) {
                        final selected = section == _activeSection;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _activeSection = section);
                            },
                            child: AnimatedContainer(
                              duration: ClearWashTheme.motionDuration,
                              curve: ClearWashTheme.motionCurve,
                              constraints: const BoxConstraints(minHeight: 38),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? ClearWashTheme.surfaceCard
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                border: selected
                                    ? Border.all(
                                        color: ClearWashTheme.borderHairline,
                                      )
                                    : null,
                                boxShadow: selected
                                    ? ClearWashTheme.softShadow
                                    : null,
                              ),
                              child: Text(
                                section.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected
                                      ? ClearWashTheme.actionCobalt
                                      : ClearWashTheme.slateMuted,
                                ),
                              ),
                            ),
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ),
              const SizedBox(height: 16),
              switch (_activeSection) {
                SettingsSection.qris => const _QrisSettingsTab(),
                SettingsSection.cashier => const _CashierProfileTab(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _QrisSettingsTab extends ConsumerStatefulWidget {
  const _QrisSettingsTab();

  @override
  ConsumerState<_QrisSettingsTab> createState() => _QrisSettingsTabState();
}

class _QrisSettingsTabState extends ConsumerState<_QrisSettingsTab> {
  final TextEditingController _rawPayloadController = TextEditingController();
  bool _isBusy = false;
  bool _showManualInput = false;
  String? _statusMessage;
  bool _statusIsWarning = false;

  @override
  void dispose() {
    _rawPayloadController.dispose();
    super.dispose();
  }

  Future<void> _pickAndDigitize(ImageSource source) async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      final picker = ref.read(qrisImagePickerProvider);
      final picked = await picker(source);
      if (!mounted || picked == null) {
        if (mounted) {
          setState(() => _isBusy = false);
        }
        return;
      }

      final qrisService = ref.read(qrisServiceProvider);
      final outcome = qrisService.digitizeImageBytes(
        picked.bytes,
        fileName: picked.fileName,
      );
      await ref.read(carwashRepositoryProvider).saveQrisConfig(outcome.config);

      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _statusMessage = outcome.statusMessage;
        _statusIsWarning = !outcome.decodedFromQr;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _statusMessage = 'Gagal memproses gambar QR: $error';
        _statusIsWarning = true;
      });
    }
  }

  Future<void> _applyRawPayload() async {
    if (_isBusy) {
      return;
    }
    final raw = _rawPayloadController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _statusMessage = 'Tempel kode QRIS / string QR terlebih dahulu.';
        _statusIsWarning = true;
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      final qrisService = ref.read(qrisServiceProvider);
      final outcome = qrisService.digitizeRawText(raw);
      await ref.read(carwashRepositoryProvider).saveQrisConfig(outcome.config);
      if (!mounted) {
        return;
      }
      _rawPayloadController.clear();
      setState(() {
        _isBusy = false;
        _showManualInput = false;
        _statusMessage = outcome.statusMessage;
        _statusIsWarning = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _statusMessage = 'Gagal menyimpan kode QR: $error';
        _statusIsWarning = true;
      });
    }
  }

  Future<void> _toggleEmbedAmount(QrisConfig config, bool value) async {
    if (_isBusy) {
      return;
    }
    await ref.read(carwashRepositoryProvider).saveQrisConfig(
      config.copyWith(embedOrderAmount: value),
    );
  }

  Future<void> _toggleDisplayMode(QrisConfig config, bool useUploadedImage) async {
    if (_isBusy) {
      return;
    }
    final nextMode = useUploadedImage
        ? QrisSourceMode.uploadedImage
        : (config.rawPayload != null &&
                  ref
                          .read(qrisServiceProvider)
                          .tryParseEmvcoQris(config.rawPayload!) !=
                      null
              ? QrisSourceMode.emvcoDynamic
              : QrisSourceMode.customStatic);
    await ref.read(carwashRepositoryProvider).saveQrisConfig(
      config.copyWith(mode: nextMode),
    );
  }

  Future<void> _resetToDefault() async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      await ref.read(carwashRepositoryProvider).saveQrisConfig(
        const QrisConfig.defaultConfig(),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _statusMessage = 'QRIS dikembalikan ke pengaturan bawaan TelU Carwash.';
        _statusIsWarning = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isBusy = false;
        _statusMessage = 'Gagal mereset QRIS: $error';
        _statusIsWarning = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final config =
        ref.watch(qrisConfigProvider).value ?? const QrisConfig.defaultConfig();
    final qrisService = ref.watch(qrisServiceProvider);
    final previewData = qrisService.resolveCheckoutQrData(
      config,
      amount: 50000,
      reference: 'PREVIEW',
    );
    final fallbackBytes = config.decodeFallbackImageBytes();

    final badgeColors = switch (config.mode) {
      QrisSourceMode.emvcoDynamic => (
        bg: ClearWashTheme.readyBg,
        fg: ClearWashTheme.readyText,
        border: ClearWashTheme.readyAccent.withValues(alpha: 0.4),
      ),
      QrisSourceMode.customStatic => (
        bg: ClearWashTheme.washingBg,
        fg: ClearWashTheme.washingText,
        border: ClearWashTheme.actionCobalt.withValues(alpha: 0.4),
      ),
      QrisSourceMode.uploadedImage => (
        bg: ClearWashTheme.waitingBg,
        fg: ClearWashTheme.waitingText,
        border: ClearWashTheme.waitingAccent.withValues(alpha: 0.4),
      ),
      QrisSourceMode.defaultGenerated => (
        bg: ClearWashTheme.canvas,
        fg: ClearWashTheme.slateMuted,
        border: ClearWashTheme.borderHairline,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Digital QR Preview Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: ClearWashTheme.cardDecoration(
            color: ClearWashTheme.canvas,
            borderColor: ClearWashTheme.purpleSoftBorder,
            radius: 10,
            elevated: false,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          config.resolvedMerchantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: ClearWashTheme.slateInk,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          config.nmid?.isNotEmpty == true
                              ? 'NMID: ${config.nmid}'
                              : (config.sourceFileName ?? 'Preview QRIS Digital'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ClearWashTheme.monoStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ClearWashTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColors.bg,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: badgeColors.border),
                    ),
                    child: Text(
                      config.mode.badgeLabel,
                      style: ClearWashTheme.monoStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: badgeColors.fg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: ClearWashTheme.purpleLight,
                    width: 1.2,
                  ),
                ),
                child: _buildQrPreviewWidget(previewData, fallbackBytes),
              ),
              if (config.sourceFileName != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Sumber: ${config.sourceFileName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: ClearWashTheme.slateMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Pick existing QR from Gallery or Camera
        Text(
          'DIGITALISASI QR YANG SUDAH DIMILIKI',
          style: ClearWashTheme.sectionLabelStyle(),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pilih foto/gambar QRIS toko Anda dari Galeri atau ambil foto. Sistem otomatis mengubahnya menjadi QR Digital tajam dengan nominal tagihan otomatis.',
          style: TextStyle(
            fontSize: 12.5,
            color: ClearWashTheme.slateMuted,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _isBusy
                    ? null
                    : () => _pickAndDigitize(ImageSource.gallery),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: ClearWashTheme.actionCobalt,
                ),
                icon: _isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Pilih dari Galeri'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isBusy
                    ? null
                    : () => _pickAndDigitize(ImageSource.camera),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Foto QRIS'),
              ),
            ),
          ],
        ),

        if (_statusMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _statusIsWarning
                  ? ClearWashTheme.waitingBg
                  : ClearWashTheme.readyBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: (_statusIsWarning
                        ? ClearWashTheme.waitingAccent
                        : ClearWashTheme.readyAccent)
                    .withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              _statusMessage!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _statusIsWarning
                    ? ClearWashTheme.waitingText
                    : ClearWashTheme.readyText,
              ),
            ),
          ),
        ],

        if (config.mode == QrisSourceMode.emvcoDynamic) ...[
          const SizedBox(height: 8),
          Material(
            color: ClearWashTheme.surfaceCard,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: ClearWashTheme.borderHairline),
            ),
            child: SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: const Text(
                'Nominal Tagihan Otomatis',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ClearWashTheme.slateInk,
                ),
              ),
              subtitle: const Text(
                'Sematkan harga cuci (Rp) langsung ke QRIS saat checkout',
                style: TextStyle(fontSize: 11.5, color: ClearWashTheme.slateMuted),
              ),
              value: config.embedOrderAmount,
              activeTrackColor: ClearWashTheme.actionCobalt,
              onChanged: (val) => _toggleEmbedAmount(config, val),
            ),
          ),
        ],

        if (config.rawPayload != null &&
            config.rawPayload!.isNotEmpty &&
            fallbackBytes != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _isBusy
                ? null
                : () => _toggleDisplayMode(
                    config,
                    config.mode != QrisSourceMode.uploadedImage,
                  ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
            icon: Icon(
              config.mode == QrisSourceMode.uploadedImage
                  ? Icons.qr_code_2_rounded
                  : Icons.image_outlined,
              size: 18,
            ),
            label: Text(
              config.mode == QrisSourceMode.uploadedImage
                  ? 'Gunakan QR Digital Vektor'
                  : 'Tampilkan Gambar Asli yang Dipilih',
            ),
          ),
        ],

        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => setState(() => _showManualInput = !_showManualInput),
          style: TextButton.styleFrom(
            foregroundColor: ClearWashTheme.actionCobalt,
            alignment: Alignment.centerLeft,
          ),
          icon: Icon(
            _showManualInput
                ? Icons.expand_less_rounded
                : Icons.text_fields_rounded,
            size: 18,
          ),
          label: Text(
            _showManualInput
                ? 'Tutup Input Teks QRIS'
                : 'Atau Tempel Kode String QRIS Manual',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        if (_showManualInput) ...[
          TextField(
            controller: _rawPayloadController,
            maxLines: 3,
            style: ClearWashTheme.monoStyle(fontSize: 11.5, fixedWidth: true),
            decoration: const InputDecoration(
              hintText: 'Tempel payload QRIS (contoh: 000201010211...)',
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _isBusy ? null : _applyRawPayload,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              backgroundColor: ClearWashTheme.brandDark,
            ),
            child: const Text('Konversi String ke QR Digital'),
          ),
        ],

        if (config.hasCustomQr) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _isBusy ? null : _resetToDefault,
            style: TextButton.styleFrom(
              foregroundColor: ClearWashTheme.errorRed,
            ),
            icon: const Icon(Icons.restore_rounded, size: 17),
            label: const Text('Reset ke QRIS Bawaan Aplikasi'),
          ),
        ],
      ],
    );
  }

  Widget _buildQrPreviewWidget(
    String? qrData,
    Uint8List? fallbackBytes,
  ) {
    if (qrData != null && qrData.isNotEmpty) {
      return QrImageView(
        data: qrData,
        version: QrVersions.auto,
        size: 158,
        padding: const EdgeInsets.all(4),
        backgroundColor: Colors.white,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: ClearWashTheme.brandDark,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: ClearWashTheme.brandDark,
        ),
      );
    }
    if (fallbackBytes != null) {
      return Image.memory(
        fallbackBytes,
        width: 158,
        height: 158,
        fit: BoxFit.contain,
      );
    }
    return const SizedBox(
      width: 158,
      height: 158,
      child: Center(child: Icon(Icons.qr_code_2_rounded, size: 64)),
    );
  }
}

class _CashierProfileTab extends ConsumerStatefulWidget {
  const _CashierProfileTab();

  @override
  ConsumerState<_CashierProfileTab> createState() => _CashierProfileTabState();
}

class _CashierProfileTabState extends ConsumerState<_CashierProfileTab> {
  late final TextEditingController _cashierController;
  late final TextEditingController _bayLabelController;
  late final TextEditingController _shiftLabelController;
  late final TextEditingController _openingCashController;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final shift = ref.read(activeShiftProvider).value;
    _cashierController = TextEditingController(
      text: shift?.cashierName ?? 'Kasir TelU',
    );
    _bayLabelController = TextEditingController(
      text: shift?.bayLabel ?? 'TelU • 4 Bay',
    );
    _shiftLabelController = TextEditingController(
      text: shift?.shiftLabel ?? 'Shift Aktif',
    );
    _openingCashController = TextEditingController(
      text: '${shift?.openingCash ?? 0}',
    );
  }

  @override
  void dispose() {
    _cashierController.dispose();
    _bayLabelController.dispose();
    _shiftLabelController.dispose();
    _openingCashController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      final parsedCash = int.tryParse(_openingCashController.text.trim()) ?? 0;
      await ref.read(carwashRepositoryProvider).updateShiftProfile(
        cashierName: _cashierController.text,
        bayLabel: _bayLabelController.text,
        shiftLabel: _shiftLabelController.text,
        openingCash: parsedCash,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Profil kasir & shift TelU Carwash diperbarui.'),
          ),
        );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        _errorText = error is ArgumentError && error.message != null
            ? error.message.toString()
            : '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Profil Operasional TelU Carwash',
          style: ClearWashTheme.headingStyle(fontSize: 15.5),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cashierController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama Kasir',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _bayLabelController,
          decoration: const InputDecoration(
            labelText: 'Nama Outlet / Bay',
            prefixIcon: Icon(Icons.storefront_outlined),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _shiftLabelController,
          decoration: const InputDecoration(
            labelText: 'Label Shift',
            prefixIcon: Icon(Icons.schedule_outlined),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _openingCashController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: ClearWashTheme.monoStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
          decoration: const InputDecoration(
            labelText: 'Modal Awal Laci Kas',
            prefixText: 'Rp ',
          ),
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorText!,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: ClearWashTheme.errorRed,
            ),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: ClearWashTheme.brandDark,
          ),
          child: Text(_isSaving ? 'Menyimpan...' : 'Simpan Profil Shift'),
        ),
      ],
    );
  }
}
