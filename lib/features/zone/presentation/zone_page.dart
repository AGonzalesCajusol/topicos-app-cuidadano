import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../models/citizen_zone_model.dart';
import '../providers/citizen_zone_provider.dart';

class ZonePage extends StatefulWidget {
  const ZonePage({required this.provider, super.key});

  final CitizenZoneProvider provider;

  @override
  State<ZonePage> createState() => _ZonePageState();
}

class _ZonePageState extends State<ZonePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.provider.loadCurrentZone());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi zona')),
      body: AnimatedBuilder(
        animation: widget.provider,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: _content(context))),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final provider = widget.provider;
    if (provider.status == CitizenZoneStatus.loading || provider.status == CitizenZoneStatus.detecting || provider.status == CitizenZoneStatus.confirming) {
      return AppLoading(message: provider.status == CitizenZoneStatus.detecting ? 'Obteniendo ubicación' : provider.status == CitizenZoneStatus.confirming ? 'Confirmando zona' : 'Consultando zona');
    }
    if (provider.status == CitizenZoneStatus.error) {
      return AppErrorState(title: 'No pudimos completar la operación', message: provider.errorMessage, onRetry: provider.loadCurrentZone);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const AppHeader(title: 'Mi zona', subtitle: 'Detecta y confirma la zona que te corresponde'),
      const SizedBox(height: AppSpacing.lg),
      if (provider.status == CitizenZoneStatus.confirmationRequired && provider.detectedZone != null)
        _DetectedCard(provider.detectedZone!, provider: provider)
      else if (provider.currentZone != null)
        _CurrentCard(provider.currentZone!),
      if (provider.currentZone == null && provider.detectedZone == null) const AppCard(child: AppEmptyState(title: 'No tienes una zona confirmada', message: 'Usa tu ubicación para encontrarla.')),
      const SizedBox(height: AppSpacing.lg),
      if (provider.detectedZone == null) AppButton.primary(label: 'Detectar mi zona', onPressed: provider.detectZone, icon: Icons.my_location),
    ]);
  }
}

class _CurrentCard extends StatelessWidget {
  const _CurrentCard(this.snapshot);

  final CitizenZoneSnapshot snapshot;

  @override
  Widget build(BuildContext context) => AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _StatusLabel(text: 'Zona confirmada'),
        const SizedBox(height: AppSpacing.sm),
        Text(snapshot.zone.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.md),
        Text('Precisión de confirmación: ${snapshot.coordinates.accuracy.toStringAsFixed(1)} m'),
      ]));
}

class _DetectedCard extends StatelessWidget {
  const _DetectedCard(this.snapshot, {required this.provider});

  final CitizenZoneSnapshot snapshot;
  final CitizenZoneProvider provider;

  @override
  Widget build(BuildContext context) => AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _StatusLabel(text: 'Zona detectada · requiere confirmación'),
        const SizedBox(height: AppSpacing.sm),
        Text(snapshot.zone.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text('Precisión GPS: ${snapshot.coordinates.accuracy.toStringAsFixed(1)} m'),
        const SizedBox(height: AppSpacing.md),
        Row(children: [
          Expanded(child: AppButton.secondary(label: 'Confirmar zona', onPressed: () => _confirm(context))),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: AppButton.outlined(label: 'Cancelar', onPressed: provider.cancelDetection)),
        ]),
      ]));

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await AppConfirmDialog.show(context: context, title: '¿Confirmar zona?', message: 'Se asignará “${snapshot.zone.name}” como tu zona actual.', confirmLabel: 'Confirmar');
    if (confirmed == true) await provider.confirmDetectedZone();
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.darkGreen));
}
