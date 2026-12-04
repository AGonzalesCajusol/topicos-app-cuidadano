import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';
import '../../../shared/widgets/app_placeholder_page.dart';

import '../application/zone_controller.dart';
import '../data/models/zone_models.dart';
import '../data/services/citizen_location_service.dart';

import 'widgets/zone_information_card.dart';
import 'widgets/zone_map.dart';

class ZonePage extends StatefulWidget {
  const ZonePage({
    super.key,
    this.actions = const [],
    this.createController,
    this.allowBack = false,
    this.showTiles = false,
  });

  final List<Widget> actions;
  final ZoneController Function()? createController;
  final bool allowBack;
  final bool showTiles;

  @override
  State<ZonePage> createState() => _ZonePageState();
}

class _ZonePageState extends State<ZonePage> {
  ZoneController? _controller;

  bool _dialogOpen = false;
  bool _showManualSelection = false;
  final TextEditingController _zoneSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _controller = widget.createController?.call();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller != null) {
        unawaited(_controller!.load());
      }
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    _zoneSearchController.dispose();

    super.dispose();
  }

  Future<void> _confirmZone(ZoneController controller) async {
    if (!controller.canConfirm || _dialogOpen) {
      return;
    }

    final previousZone = controller.current?.zone;
    final detectedZone = controller.detection?.zone;

    if (detectedZone == null) return;

    if (previousZone != null && previousZone.id != detectedZone.id) {
      _dialogOpen = true;

      bool? accepted;

      try {
        accepted = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
              size: 36,
            ),
            title: const Text('¿Cambiar tu zona?'),
            content: Text(
              'Tu zona actual es ${previousZone.name}.\n\n'
              'Se actualizará a ${detectedZone.name}. '
              'Tus próximas programaciones corresponderán '
              'a la nueva zona.',
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirmar cambio'),
              ),
            ],
          ),
        );
      } finally {
        _dialogOpen = false;
      }

      if (!mounted || accepted != true) return;
    }

    await controller.confirm();

    if (!mounted) return;

    final confirmation = controller.confirmation;

    if (confirmation != null && widget.allowBack) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(confirmation.message)));
    }
  }

  Future<void> _openManualSelection(ZoneController controller) async {
    if (controller.isBusy || _dialogOpen || controller.current == null) {
      return;
    }

    controller.selectZone(null);
    _zoneSearchController.clear();

    setState(() => _showManualSelection = true);

    await controller.loadAvailableZones();
  }

  Future<void> _confirmManualZone(ZoneController controller) async {
    if (!controller.canAssignManually || _dialogOpen) return;

    final previousZone = controller.current?.zone;
    final selectedZone = controller.selectedZone;

    if (selectedZone == null) return;

    if (previousZone != null && previousZone.id != selectedZone.id) {
      _dialogOpen = true;
      bool? accepted;

      try {
        accepted = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
              size: 36,
            ),
            title: const Text('Cambiar tu zona'),
            content: Text(
              'Tu zona actual es ${previousZone.name}.\n\n'
              'Se actualizara a ${selectedZone.name}. '
              'Tus proximas programaciones corresponderan '
              'a la nueva zona.',
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirmar cambio'),
              ),
            ],
          ),
        );
      } finally {
        _dialogOpen = false;
      }

      if (!mounted || accepted != true) return;
    }

    await controller.assignManually();

    if (!mounted) return;

    final confirmation = controller.confirmation;

    if (confirmation == null) return;

    _zoneSearchController.clear();
    setState(() => _showManualSelection = false);

    if (widget.allowBack) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(confirmation.message)));
    }
  }

  Future<void> _openSettings(
    ZoneController controller, {
    required bool application,
  }) async {
    bool opened = false;

    try {
      opened = application
          ? await controller.openAppSettings()
          : await controller.openLocationSettings();
    } catch (_) {
      opened = false;
    }

    if (!mounted || opened) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No se pudieron abrir los ajustes del dispositivo.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    // Compatibility for isolated presentation tests.
    if (controller == null) {
      return AppPlaceholderPage(
        title: 'Mi zona',
        description: 'Identifica y confirma tu zona de residencia.',
        icon: Icons.location_on_outlined,
        actions: widget.actions,
      );
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return PopScope(
          canPop: !controller.isBusy,
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              automaticallyImplyLeading: widget.allowBack,
              title: const Text('Mi zona'),
            ),
            body: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDesign.pagePadding),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppDesign.maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'TU SECTOR DE RECOLECCIÓN',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          widget.allowBack
                              ? 'Gestiona tu ubicación.'
                              : 'Encuentra tu zona.',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'Identifica y confirma tu zona de residencia.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 24),

                        ..._buildContent(controller),

                        if (controller.errorMessage != null) ...[
                          const SizedBox(height: 16),

                          _buildError(controller),
                        ],

                        const SizedBox(height: 24),

                        AbsorbPointer(
                          absorbing: controller.isBusy,
                          child: Opacity(
                            opacity: controller.isBusy ? 0.6 : 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final action in widget.actions) ...[
                                  action,
                                  const SizedBox(height: 12),
                                ],
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Tu ubicación solo se solicita cuando '
                          'decides identificar tu zona.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildContent(ZoneController controller) {
    if (controller.isBusy) {
      final message = switch (controller.operation) {
        ZoneOperation.loading =>
          _showManualSelection
              ? 'Cargando zonas disponibles...'
              : 'Consultando tu zona...',
        ZoneOperation.detecting => 'Obteniendo tu ubicación...',
        ZoneOperation.confirming => 'Confirmando tu zona...',
        ZoneOperation.idle => 'Cargando...',
      };

      return [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
          child: Column(
            children: [
              const CircularProgressIndicator(color: AppColors.primary),

              const SizedBox(height: 20),

              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              const Text(
                'Estamos verificando la información.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      ];
    }

    final detection = controller.detection;
    final current = controller.current;

    if (_showManualSelection) {
      return _buildManualSelection(controller);
    }

    if (current == null) {
      return [
        const Icon(
          Icons.location_searching,
          size: 56,
          color: AppColors.primary,
        ),

        const SizedBox(height: 24),

        FilledButton(
          onPressed: controller.load,
          child: const Text('Consultar mi zona'),
        ),
      ];
    }

    if (detection != null) {
      return _buildDetection(controller, detection);
    }

    final zone = current.zone;

    if (zone != null) {
      return [
        ZoneMap(
          zones: [zone],
          location: current.assignment?.location,
          selectedZoneId: zone.id,
          showTiles: widget.showTiles,
        ),

        const SizedBox(height: 16),

        ZoneInformationCard(
          label: 'ZONA ACTUAL',
          title: zone.name,
          description: zone.description ?? 'Zona de recolección asignada.',
          icon: Icons.check_circle_outline,
        ),

        if (current.assignment != null) ...[
          const SizedBox(height: 10),

          const Text(
            'El marcador representa la ubicación registrada '
            'al confirmar tu zona, no tu ubicación en tiempo real.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],

        const SizedBox(height: 24),

        OutlinedButton(
          onPressed: controller.canDetect ? controller.detect : null,
          child: const Text('Cambiar mi zona'),
        ),
        const SizedBox(height: 12),

        OutlinedButton(
          onPressed: () => _openManualSelection(controller),
          child: const Text('Cambiar zona manualmente'),
        ),
      ];
    }

    return [
      Container(
        height: 205,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F2EA),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Center(
          child: Container(
            width: 150,
            height: 150,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFD1EBD6),
            ),
            child: Center(
              child: Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFB7DFBF),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: AppColors.primary,
                  size: 68,
                ),
              ),
            ),
          ),
        ),
      ),

      const SizedBox(height: 24),

      const Text(
        'Activa tu ubicación',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w800,
        ),
      ),

      const SizedBox(height: 8),

      const Text(
        'Utilizaremos el GPS para identificar '
        'el sector de recolección que te corresponde.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textSecondary, height: 1.5),
      ),

      const SizedBox(height: 24),

      FilledButton(
        onPressed: controller.canDetect ? controller.detect : null,
        child: const Text('Detectar mi ubicación'),
      ),
      const SizedBox(height: 12),

      OutlinedButton(
        onPressed: () => _openManualSelection(controller),
        child: const Text('Seleccionar zona manualmente'),
      ),
    ];
  }

  List<Widget> _buildDetection(
    ZoneController controller,
    ZoneDetectionModel detection,
  ) {
    final detected = detection.zone;

    final color = switch (detection.status) {
      ZoneDetectionStatus.detected => AppColors.primary,
      ZoneDetectionStatus.outside => AppColors.error,
      ZoneDetectionStatus.ambiguous => AppColors.warning,
    };

    final label = switch (detection.status) {
      ZoneDetectionStatus.detected => 'ZONA DETECTADA',
      ZoneDetectionStatus.outside => 'SIN COBERTURA',
      ZoneDetectionStatus.ambiguous => 'UBICACIÓN AMBIGUA',
    };

    final title = switch (detection.status) {
      ZoneDetectionStatus.detected => detected!.name,
      ZoneDetectionStatus.outside => 'Fuera de las zonas disponibles',
      ZoneDetectionStatus.ambiguous => 'No encontramos una zona única',
    };

    return [
      ZoneMap(
        zones: detection.matches,
        location: detection.location,
        selectedZoneId: detected?.id,
        showTiles: widget.showTiles,
      ),

      const SizedBox(height: 16),

      ZoneInformationCard(
        label: label,
        title: title,
        description: detection.message,
        color: color,
      ),

      const SizedBox(height: 12),

      Row(
        children: [
          const Icon(Icons.gps_fixed, size: 17, color: AppColors.textSecondary),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              'Precisión GPS: '
              '${detection.location.accuracy.toStringAsFixed(1)} m',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),

      const SizedBox(height: 24),

      if (controller.canConfirm) ...[
        FilledButton(
          onPressed: () => _confirmZone(controller),
          child: const Text('Confirmar mi zona'),
        ),

        const SizedBox(height: 12),
      ],

      OutlinedButton(
        onPressed: controller.detect,
        child: const Text('Actualizar ubicación'),
      ),
      const SizedBox(height: 12),

      OutlinedButton(
        onPressed: () => _openManualSelection(controller),
        child: const Text('Elegir zona manualmente'),
      ),

      const SizedBox(height: 8),

      TextButton(
        onPressed: controller.discardDetection,
        child: const Text('Cancelar'),
      ),
    ];
  }

  List<Widget> _buildManualSelection(ZoneController controller) {
    final zones = controller.availableZones;
    final selected = controller.selectedZone;
    final query = _zoneSearchController.text.trim().toLowerCase();
    final filteredZones = zones.where((zone) {
      final searchableText = [
        zone.name,
        zone.description ?? '',
        zone.id.toString(),
      ].join(' ').toLowerCase();
      return query.isEmpty || searchableText.contains(query);
    }).toList();

    if (zones.isEmpty) {
      return [
        ZoneInformationCard(
          label: 'SELECCION MANUAL',
          title: controller.hasLoadedAvailableZones
              ? 'No hay zonas disponibles'
              : 'No se pudieron cargar las zonas',
          description: 'Puedes volver a consultar las zonas disponibles.',
          icon: Icons.map_outlined,
        ),

        const SizedBox(height: 16),

        OutlinedButton(
          onPressed: controller.isBusy
              ? null
              : () => controller.loadAvailableZones(force: true),
          child: const Text('Volver a cargar zonas'),
        ),

        TextButton(
          onPressed: controller.isBusy
              ? null
              : () {
                  controller.selectZone(null);
                  _zoneSearchController.clear();
                  setState(() => _showManualSelection = false);
                },
          child: const Text('Cancelar'),
        ),
      ];
    }

    return [
      const ZoneInformationCard(
        label: 'SELECCION MANUAL',
        title: 'Elige tu zona de residencia',
        description:
            'No necesitas estar fisicamente dentro de la zona. '
            'Selecciona el sector donde resides.',
        icon: Icons.map_outlined,
      ),

      const SizedBox(height: 16),

      TextField(
        controller: _zoneSearchController,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Buscar por nombre o sector',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _zoneSearchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Limpiar búsqueda',
                  onPressed: () {
                    _zoneSearchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      ),

      const SizedBox(height: 12),

      if (filteredZones.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 36,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 8),
              Text(
                query.isEmpty
                    ? 'No hay zonas disponibles'
                    : 'No encontramos zonas que coincidan con "$query".',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        )
      else
        for (final zone in filteredZones)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: RadioListTile<int>(
              value: zone.id,
              groupValue: selected?.id,
              onChanged: controller.isBusy ? null : controller.selectZone,
              activeColor: AppColors.primary,
              title: Text(
                zone.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: zone.description?.trim().isNotEmpty == true
                  ? Text(zone.description!)
                  : null,
            ),
          ),

      if (selected != null) ...[
        const SizedBox(height: 16),

        ZoneMap(
          zones: [selected],
          selectedZoneId: selected.id,
          showTiles: widget.showTiles,
        ),

        const SizedBox(height: 12),

        ZoneInformationCard(
          label: 'ZONA SELECCIONADA',
          title: selected.name,
          description:
              selected.description ?? 'Zona seleccionada para tu residencia.',
          icon: Icons.check_circle_outline,
        ),
      ],

      const SizedBox(height: 24),

      FilledButton(
        onPressed: controller.canAssignManually
            ? () => _confirmManualZone(controller)
            : null,
        child: const Text('Confirmar mi zona'),
      ),

      const SizedBox(height: 12),

      OutlinedButton(
        onPressed: controller.isBusy
            ? null
            : () {
                controller.selectZone(null);
                setState(() => _showManualSelection = false);
              },
        child: const Text('Cancelar'),
      ),
    ];
  }

  Widget _buildError(ZoneController controller) {
    final locationError = controller.locationError?.type;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: ZoneInformationCard(
            label: 'ATENCIÓN',
            title: 'No pudimos continuar',
            description: controller.errorMessage!,
            icon: Icons.error_outline,
            color: AppColors.error,
          ),
        ),

        if (locationError == CitizenLocationError.serviceDisabled) ...[
          const SizedBox(height: 12),

          OutlinedButton(
            onPressed: () => _openSettings(controller, application: false),
            child: const Text('Activar ubicación'),
          ),
        ],

        if (locationError == CitizenLocationError.permissionDeniedForever) ...[
          const SizedBox(height: 12),

          OutlinedButton(
            onPressed: () => _openSettings(controller, application: true),
            child: const Text('Abrir ajustes de permisos'),
          ),
        ],
      ],
    );
  }
}
