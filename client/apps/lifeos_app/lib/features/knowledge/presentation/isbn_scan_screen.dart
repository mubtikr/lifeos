/// ISBN barcode scanner for the quick-intake sheet (TASK-402B plan D7).
///
/// A calm camera page that returns the first book barcode it reads; the
/// caller fills the ISBN field. Errors stay human-readable (Doc 01 §8-9).
library;

import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Full-screen barcode scanner returning the raw ISBN string on pop.
class IsbnScanScreen extends StatefulWidget {
  /// Creates the ISBN scanner screen.
  const IsbnScanScreen({super.key});

  @override
  State<IsbnScanScreen> createState() => _IsbnScanScreenState();
}

class _IsbnScanScreenState extends State<IsbnScanScreen> {
  MobileScannerController? _controller;
  bool _handled = false;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop(raw.trim());
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = KnowledgeStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final controller = _controller ??= MobileScannerController(
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.code128,
      ],
    );
    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      appBar: AppBar(title: Text(strings.scanIsbn)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: MobileScanner(
                controller: controller,
                onDetect: _onDetect,
                errorBuilder: (context, error) => Center(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(
                      LifeOSTokens.spaceSm,
                    ),
                    child: LifeOsSurface(
                      child: Text(
                        strings.scanFailed,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
              child: LifeOsTextButton(
                label: strings.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
