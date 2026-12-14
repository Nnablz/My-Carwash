import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/providers.dart';
import '../models/shift_summary.dart';
import '../theme/clearwash_theme.dart';
import 'onboarding_sheets.dart';
import 'settings_sheet.dart';

/// Top navigation bar for TelU Carwash POS displaying the brand logo, active
/// cashier/outlet context, tutorial trigger, and Firestore runtime status.
class ClearWashAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const ClearWashAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shiftAsync = ref.watch(activeShiftProvider);
    final isFirebaseReady = ref.watch(isFirebaseReadyProvider);
    final appEnv = ref.watch(appEnvironmentProvider);

    final shift = shiftAsync.value;
    final cashierName = shift?.cashierName.trim().isNotEmpty == true
        ? shift!.cashierName.trim()
        : (shiftAsync.isLoading ? 'Memuat Shift...' : 'Kasir TelU');
    final initial = cashierName.substring(0, 1).toUpperCase();
    final bayLabel = shift?.bayLabel ?? 'TelU Carwash';
    final shiftLabel = shift?.shiftLabel ?? 'Menghubungkan terminal...';
    final isClosed = shift?.status == ShiftStatus.closed;

    return Container(
      decoration: BoxDecoration(
        color: ClearWashTheme.surfaceCard,
        border: const Border(
          bottom: BorderSide(
            color: ClearWashTheme.borderHairline,
            width: 1.0,
          ),
        ),
        boxShadow: ClearWashTheme.softShadow,
      ),
      child: AppBar(
            toolbarHeight: 68,
            automaticallyImplyLeading: false,
            backgroundColor: Colors.transparent,
            foregroundColor: ClearWashTheme.slateInk,
            titleSpacing: 16,
            title: Row(
              children: [
                _BrandLogoBadge(initial: initial, isShiftOpen: !isClosed),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => showCashierSetupModal(context, ref),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                cashierName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: ClearWashTheme.slateInk,
                                  letterSpacing: -0.25,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: ClearWashTheme.canvas,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: ClearWashTheme.borderHairline,
                                    width: 1.0,
                                  ),
                                ),
                                child: Text(
                                  bayLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: ClearWashTheme.slateMuted,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: isClosed
                                    ? ClearWashTheme.waitingAccent
                                    : ClearWashTheme.readyAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                isClosed ? '$shiftLabel • TUTUP' : shiftLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isClosed
                                      ? ClearWashTheme.waitingText
                                      : ClearWashTheme.slateMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Panduan Tutorial POS',
                  onPressed: () => showTutorialModal(context, ref),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(34, 34),
                    fixedSize: const Size(34, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                    backgroundColor: ClearWashTheme.surfaceSubtle,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: const BorderSide(
                        color: ClearWashTheme.purpleSoftBorder,
                      ),
                    ),
                  ),
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    size: 18,
                    color: ClearWashTheme.actionCobalt,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Pengaturan Outlet & QRIS',
                  onPressed: () => showAppSettingsModal(context, ref),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(34, 34),
                    fixedSize: const Size(34, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                    backgroundColor: ClearWashTheme.surfaceSubtle,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: const BorderSide(
                        color: ClearWashTheme.purpleSoftBorder,
                      ),
                    ),
                  ),
                  icon: const Icon(
                    Icons.settings_outlined,
                    size: 18,
                    color: ClearWashTheme.actionCobalt,
                  ),
                ),
                const SizedBox(width: 6),
                _DataModeChip(
                  envLabel: appEnv.label,
                  isFirebaseReady: isFirebaseReady,
                ),
              ],
            ),
      ),
    );
  }
}

class _BrandLogoBadge extends StatelessWidget {
  const _BrandLogoBadge({required this.initial, required this.isShiftOpen});

  final String initial;
  final bool isShiftOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: isShiftOpen ? ClearWashTheme.softShadow : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ColorFiltered(
          colorFilter: isShiftOpen
              ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
              : const ColorFilter.mode(Colors.grey, BlendMode.saturation),
          child: Image.asset(
            'assets/images/telu_carwash_logo.png',
            width: 40,
            height: 40,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [ClearWashTheme.actionCobalt, ClearWashTheme.brandDark],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DataModeChip extends StatelessWidget {
  const _DataModeChip({
    required this.envLabel,
    required this.isFirebaseReady,
  });

  final String envLabel;
  final bool isFirebaseReady;

  @override
  Widget build(BuildContext context) {
    final bgColor = isFirebaseReady
        ? ClearWashTheme.readyBg
        : ClearWashTheme.canvas;
    final borderColor = isFirebaseReady
        ? ClearWashTheme.readyAccent.withValues(alpha: 0.35)
        : ClearWashTheme.borderHairline;
    final dotColor = isFirebaseReady
        ? ClearWashTheme.readyAccent
        : ClearWashTheme.waitingAccent;
    final textColor = isFirebaseReady
        ? ClearWashTheme.readyText
        : ClearWashTheme.slateMuted;
    final modeLabel = isFirebaseReady ? 'FIRESTORE' : 'LOCAL';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            '$envLabel • $modeLabel',
            style: ClearWashTheme.monoStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: textColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
