import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/router.dart';
import '../../../core/errors/app_exception.dart';
import 'scanner_cubit.dart';
import 'scanner_state.dart';

typedef BarcodePreviewBuilder =
    Widget Function(BuildContext context, Rect scanWindow);

/// The scan window inside a barcode preview of [size]: a centred band, 80%
/// of the width, half as tall (at most 80% of the height). Shared by the
/// overlay and the detector so what the courier sees is what is scanned.
Rect scanWindowFor(Size size) {
  final width = size.width * 0.8;
  final height = (width / 2).clamp(0.0, size.height * 0.8);
  return Rect.fromCenter(
    center: size.center(Offset.zero),
    width: width,
    height: height,
  );
}

/// Scan a parcel: barcode → optional label photo → confirmation form.
///
/// Expects a [ScannerCubit] above it. The camera previews are injected as
/// builders so widget tests can replace the platform views.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.barcodePreview,
    required this.labelPreview,
  });

  /// Live barcode camera preview (mobile_scanner). Detection must be
  /// limited to the given scan window, in the preview's own coordinates.
  final BarcodePreviewBuilder barcodePreview;

  /// Label photo preview (camera package); built only while capturing.
  final WidgetBuilder labelPreview;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  ScannerCubit get _cubit => context.read<ScannerCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Start once the preview widget is attached.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cubit.start();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _cubit.onAppPaused();
      case AppLifecycleState.resumed:
        _cubit.onAppResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _manualEntry() async {
    final tracking = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualEntryDialog(),
    );
    if (tracking == null || !mounted) return;
    await _cubit.submitManualTracking(tracking);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScannerCubit, ScannerState>(
      listenWhen: (_, state) => state is ScannerCompleted,
      listener: (context, state) {
        if (state is ScannerCompleted) {
          Navigator.of(
            context,
          ).pushReplacementNamed(Routes.confirmParcel, arguments: state.draft);
        }
      },
      builder:
          (context, state) => Scaffold(
            appBar: AppBar(
              title: const Text('Ler encomenda'),
              actions: [
                if (state is ScannerScanning)
                  IconButton(
                    tooltip: 'Lanterna',
                    icon: const Icon(Icons.flashlight_on_outlined),
                    onPressed: _cubit.toggleTorch,
                  ),
              ],
            ),
            body: Column(
              children: [
                Expanded(child: _preview(context, state)),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _Panel(state: state, onManualEntry: _manualEntry),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _preview(BuildContext context, ScannerState state) => switch (state) {
    ScannerScanning() || ScannerBarcodeDetected() => LayoutBuilder(
      builder: (context, constraints) {
        final window = scanWindowFor(constraints.biggest);
        return Stack(
          fit: StackFit.expand,
          children: [
            widget.barcodePreview(context, window),
            Positioned.fromRect(
              rect: window,
              child: const _ScanWindowOverlay(),
            ),
          ],
        );
      },
    ),
    ScannerCapturingLabel() => widget.labelPreview(context),
    ScannerProcessingOcr() ||
    ScannerCompleted() => const Center(child: CircularProgressIndicator()),
    ScannerFailure() => const Center(
      child: Icon(Icons.no_photography_outlined, size: 64),
    ),
  };
}

/// Status text and the actions available in each state.
class _Panel extends StatelessWidget {
  const _Panel({required this.state, required this.onManualEntry});

  final ScannerState state;
  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ScannerCubit>();
    final manual = OutlinedButton.icon(
      icon: const Icon(Icons.keyboard_outlined),
      label: const Text('Introduzir manualmente'),
      onPressed: onManualEntry,
    );
    final withoutPhoto = OutlinedButton(
      onPressed: cubit.continueWithoutPhoto,
      child: const Text('Continuar sem foto'),
    );
    final nextParcel = TextButton(
      onPressed: cubit.resumeScanning,
      child: const Text('Ler outra encomenda'),
    );

    final (String status, List<Widget> actions) = switch (state) {
      ScannerScanning(:final invalidBarcodeRead) => (
        invalidBarcodeRead
            ? 'Código lido não parece um número de seguimento.'
            : 'Aponte a câmara para o código de barras da etiqueta.',
        [manual],
      ),
      ScannerBarcodeDetected(:final trackingNumber, isDuplicate: true) => (
        DuplicateTrackingNumberException(trackingNumber).message,
        [
          FilledButton(
            onPressed: cubit.resumeScanning,
            child: const Text('Ler outra encomenda'),
          ),
          manual,
        ],
      ),
      ScannerBarcodeDetected(:final trackingNumber) => (
        'Código lido: $trackingNumber',
        [
          FilledButton.icon(
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Fotografar etiqueta'),
            onPressed: cubit.openLabelCamera,
          ),
          withoutPhoto,
          nextParcel,
        ],
      ),
      ScannerCapturingLabel() => (
        'Enquadre a etiqueta completa e tire a foto.',
        [
          FilledButton.icon(
            icon: const Icon(Icons.camera),
            label: const Text('Tirar foto'),
            onPressed: cubit.captureLabel,
          ),
          withoutPhoto,
        ],
      ),
      ScannerProcessingOcr() => ('A ler a etiqueta…', const <Widget>[]),
      ScannerCompleted() => ('Leitura concluída.', const <Widget>[]),
      ScannerFailure(
        :final error,
        :final recoverable,
        :final pendingTrackingNumber,
      ) =>
        (
          pendingTrackingNumber == null
              ? '${error.message}\n'
                  'Pode introduzir o número de seguimento manualmente.'
              : error.message,
          [
            if (recoverable)
              FilledButton(
                onPressed:
                    pendingTrackingNumber == null
                        ? cubit.resumeScanning
                        : cubit.openLabelCamera,
                child: const Text('Tentar novamente'),
              ),
            if (pendingTrackingNumber != null) withoutPhoto else manual,
          ],
        ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          status,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (state is ScannerProcessingOcr) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        for (final action in actions) ...[const SizedBox(height: 8), action],
      ],
    );
  }
}

/// Visual guide for where to hold the barcode.
class _ScanWindowOverlay extends StatelessWidget {
  const _ScanWindowOverlay();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.primary,
          width: 3,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}

class _ManualEntryDialog extends StatefulWidget {
  const _ManualEntryDialog();

  @override
  State<_ManualEntryDialog> createState() => _ManualEntryDialogState();
}

class _ManualEntryDialogState extends State<_ManualEntryDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final tracking = parseTrackingNumber(_controller.text);
    if (tracking == null) {
      setState(() => _error = 'Introduza entre 6 e 40 letras ou algarismos.');
      return;
    }
    Navigator.of(context).pop(tracking);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Número de seguimento'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.characters,
      decoration: InputDecoration(
        labelText: 'Número de seguimento',
        errorText: _error,
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Confirmar')),
    ],
  );
}
