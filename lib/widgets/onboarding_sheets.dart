import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/providers.dart';
import '../theme/clearwash_theme.dart';

/// Opens the interactive 4-step TelU Carwash POS onboarding tutorial sheet.
Future<void> showTutorialModal(
  BuildContext context,
  WidgetRef ref,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _TutorialModalSheet(
      onNavigateTab: (index) {
        Navigator.of(sheetContext).pop();
        ref.read(activeTabIndexProvider.notifier).setTab(index);
      },
      onOpenCashierSetup: () {
        Navigator.of(sheetContext).pop();
        showCashierSetupModal(context, ref);
      },
    ),
  );
}

/// Opens a sheet allowing the operator to customize cashier, bay label,
/// shift label, and opening cash drawer balance on a fresh workspace.
Future<void> showCashierSetupModal(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CashierSetupSheet(),
  );
}

class _TutorialStepData {
  const _TutorialStepData({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bullets,
    this.tabActionLabel,
    this.targetTabIndex,
  });

  final String badge;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> bullets;
  final String? tabActionLabel;
  final int? targetTabIndex;
}

const List<_TutorialStepData> _tutorialSteps = <_TutorialStepData>[
  _TutorialStepData(
    badge: 'SELAMAT DATANG',
    title: 'TelU Carwash POS Siap Digunakan',
    subtitle:
        'Workspace Anda masih bersih tanpa data contoh. Ikuti panduan singkat ini untuk mulai mencatat transaksi pertama.',
    icon: Icons.rocket_launch_rounded,
    bullets: <String>[
      'Catat transaksi mobil & motor dengan kalkulasi harga otomatis.',
      'Kelola alokasi 4 bay cuci (3 Mobil + 1 Motor) secara real-time.',
      'Rekonsiliasi tunai & QRIS lengkap dengan export CSV / Excel.',
    ],
  ),
  _TutorialStepData(
    badge: 'LANGKAH 1 • TAB KASIR',
    title: 'Input Kendaraan & Terima Bayar',
    subtitle:
        'Daftarkan kendaraan pelanggan dari tab Kasir hanya dalam hitungan detik.',
    icon: Icons.point_of_sale_rounded,
    bullets: <String>[
      'Pilih Mobil atau Motor, lalu pilih Merek & Seri kendaraan.',
      'Ketik Plat Nomor — sistem otomatis merapikan format huruf besar.',
      'Tekan Pilih Metode Pembayaran untuk bayar Tunai atau QRIS dinamis.',
    ],
    tabActionLabel: 'Buka Tab Kasir',
    targetTabIndex: 0,
  ),
  _TutorialStepData(
    badge: 'LANGKAH 2 • TAB ANTRIAN',
    title: 'Masukkan ke Bay & Serahkan Kunci',
    subtitle:
        'Setiap pesanan lunas otomatis masuk ke antrian dengan status Menunggu.',
    icon: Icons.local_car_wash_rounded,
    bullets: <String>[
      'Tekan Mulai Cuci untuk memilih slot Bay kosong dan nama Operator.',
      'Setelah pencucian selesai, tekan Selesai Cuci (Ke Finishing).',
      'Gunakan filter Tunggu / Cuci / Siap lalu tekan Serahkan Kunci.',
    ],
    tabActionLabel: 'Lihat Tab Antrian',
    targetTabIndex: 1,
  ),
  _TutorialStepData(
    badge: 'LANGKAH 3 • TAB SHIFT',
    title: 'Pantau Omzet & Tutup Shift',
    subtitle:
        'Semua pendapatan Tunai & QRIS direkap otomatis selama shift berlangsung.',
    icon: Icons.assessment_rounded,
    bullets: <String>[
      'Atur nama Kasir & Modal Awal laci kapan saja sebelum tutup shift.',
      'Export CSV / Excel untuk menyimpan laporan harian transaksi.',
      'Hitung uang tunai fisik, cek status MATCH, lalu Tutup Shift.',
    ],
    tabActionLabel: 'Cek Tab Shift',
    targetTabIndex: 2,
  ),
];

class _TutorialModalSheet extends StatefulWidget {
  const _TutorialModalSheet({
    required this.onNavigateTab,
    required this.onOpenCashierSetup,
  });

  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenCashierSetup;

  @override
  State<_TutorialModalSheet> createState() => _TutorialModalSheetState();
}

class _TutorialModalSheetState extends State<_TutorialModalSheet> {
  int _stepIndex = 0;

  @override
  Widget build(BuildContext context) {
    final step = _tutorialSteps[_stepIndex];
    final isFirst = _stepIndex == 0;
    final isLast = _stepIndex == _tutorialSteps.length - 1;

    return Container(
      decoration: ClearWashTheme.sheetDecoration(),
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
                Text(
                  'PANDUAN (${_stepIndex + 1}/${_tutorialSteps.length})',
                  style: ClearWashTheme.sectionLabelStyle(
                    fontSize: 11,
                    color: ClearWashTheme.actionCobalt,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    foregroundColor: ClearWashTheme.slateMuted,
                  ),
                  child: const Text(
                    'Lewati',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Progress bar
            Row(
              children: List<Widget>.generate(_tutorialSteps.length, (idx) {
                final active = idx <= _stepIndex;
                return Expanded(
                  child: AnimatedContainer(
                    duration: ClearWashTheme.motionDuration,
                    height: 4,
                    margin: EdgeInsets.only(
                      right: idx == _tutorialSteps.length - 1 ? 0 : 6,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? ClearWashTheme.actionCobalt
                          : ClearWashTheme.borderHairline,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),

            // Brand hero header on step 0, icon card on workflow steps
            AnimatedSwitcher(
              duration: ClearWashTheme.motionDuration,
              child: KeyedSubtree(
                key: ValueKey(_stepIndex),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            ClearWashTheme.brandDark,
                            Color(0xFF2E2B8C),
                            ClearWashTheme.actionCobalt,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: ClearWashTheme.featuredShadow,
                      ),
                      child: Row(
                        children: [
                          if (isFirst)
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: ClearWashTheme.purpleLight.withValues(
                                    alpha: 0.75,
                                  ),
                                  width: 1.4,
                                ),
                                boxShadow: ClearWashTheme.softShadow,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.asset(
                                  'assets/images/telu_carwash_logo.png',
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.local_car_wash_rounded,
                                    color: Colors.white,
                                    size: 36,
                                  ),
                                ),
                              ),
                            )
                          else
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: ClearWashTheme.purpleLight
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Icon(
                                step.icon,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  step.badge,
                                  style: ClearWashTheme.sectionLabelStyle(
                                    fontSize: 10,
                                    color: ClearWashTheme.purpleLight,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  step.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      step.subtitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: ClearWashTheme.slateSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: ClearWashTheme.cardDecoration(
                        color: ClearWashTheme.canvas,
                        radius: 10,
                        elevated: false,
                      ),
                      child: Column(
                        children: step.bullets
                            .asMap()
                            .entries
                            .map((entry) {
                              final isEnd =
                                  entry.key == step.bullets.length - 1;
                              return Padding(
                                padding: EdgeInsets.only(bottom: isEnd ? 0 : 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 20,
                                      height: 20,
                                      margin: const EdgeInsets.only(top: 1),
                                      decoration: BoxDecoration(
                                        color: ClearWashTheme.surfaceSubtle,
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: ClearWashTheme.purpleSoftBorder,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '${entry.key + 1}',
                                        style: ClearWashTheme.monoStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: ClearWashTheme.actionCobalt,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        entry.value,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: ClearWashTheme.slateInk,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            })
                            .toList(growable: false),
                      ),
                    ),
                    if (isFirst) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: widget.onOpenCashierSetup,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          side: const BorderSide(
                            color: ClearWashTheme.purpleLight,
                          ),
                          foregroundColor: ClearWashTheme.actionCobalt,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.badge_outlined, size: 18),
                        label: const Text('Atur Nama Kasir & Modal Awal'),
                      ),
                    ] else if (step.tabActionLabel != null &&
                        step.targetTabIndex != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () =>
                            widget.onNavigateTab(step.targetTabIndex!),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          side: const BorderSide(
                            color: ClearWashTheme.purpleLight,
                          ),
                          foregroundColor: ClearWashTheme.actionCobalt,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 17),
                        label: Text(step.tabActionLabel!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (!isFirst) ...[
                  Expanded(
                    flex: 4,
                    child: OutlinedButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _stepIndex--);
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        side: const BorderSide(
                          color: ClearWashTheme.borderSlate,
                        ),
                        foregroundColor: ClearWashTheme.slateInk,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Sebelumnya'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 6,
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      if (isLast) {
                        Navigator.of(context).pop();
                      } else {
                        setState(() => _stepIndex++);
                      }
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      backgroundColor: isLast
                          ? ClearWashTheme.brandDark
                          : ClearWashTheme.actionCobalt,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(isLast ? 'Mulai Gunakan POS' : 'Lanjut'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CashierSetupSheet extends ConsumerStatefulWidget {
  const _CashierSetupSheet();

  @override
  ConsumerState<_CashierSetupSheet> createState() => _CashierSetupSheetState();
}

class _CashierSetupSheetState extends ConsumerState<_CashierSetupSheet> {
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
      final parsedCash =
          int.tryParse(_openingCashController.text.trim()) ?? 0;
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
              const SizedBox(height: 14),
              Text(
                'PENGATURAN KASIR & SHIFT',
                style: ClearWashTheme.sectionLabelStyle(
                  fontSize: 10.5,
                  color: ClearWashTheme.actionCobalt,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Profil Operasional TelU Carwash',
                style: ClearWashTheme.headingStyle(fontSize: 18),
              ),
              const SizedBox(height: 14),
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
          ),
        ),
      ),
    );
  }
}
