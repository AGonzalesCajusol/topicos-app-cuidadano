import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../application/programming_controller.dart';
import '../data/models/programming_models.dart';

import 'widgets/programming_calendar.dart';
import 'widgets/programming_card.dart';
import 'widgets/programming_feedback.dart';
import 'widgets/programming_view.dart';

Future<void> _openServicesFilter(
  BuildContext context,
  ProgrammingController controller, {
  required bool isUpcoming,
}) async {
  const accent = Color(0xFF166534);
  const accentSoft = Color(0xFFDCFCE7);

  final result = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(sheetContext).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              '¿Qué servicios deseas consultar?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Puedes revisar lo que viene o consultar recorridos finalizados.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              key: const ValueKey('services-filter-upcoming'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isUpcoming
                      ? const Color(0xFF86EFAC)
                      : AppColors.border,
                ),
              ),
              tileColor: isUpcoming ? accentSoft : null,
              leading: const Icon(
                Icons.upcoming_rounded,
                color: accent,
              ),
              title: const Text(
                'Próximas programaciones',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Consulta las próximas fechas de recolección.'),
              trailing: isUpcoming
                  ? const Icon(Icons.check_circle, color: accent)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop('upcoming'),
            ),
            const SizedBox(height: 10),
            ListTile(
              key: const ValueKey('services-filter-history'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              leading: const Icon(
                Icons.history_rounded,
                color: accent,
              ),
              title: const Text(
                'Recorridos realizados',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Filtra servicios finalizados por mes, día o fechas.',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(sheetContext).pop('history'),
            ),
          ],
        ),
      );
    },
  );

  if (!context.mounted || result == null) return;

  if (result == 'history') {
    await Navigator.of(context).pushNamed(AppRoutes.history);
    return;
  }

  if (result == 'upcoming' && !isUpcoming && controller.canRequest) {
    await controller.loadUpcoming();
  }
}

Future<void> _openStatusFilter(
  BuildContext context,
  ProgrammingController controller,
) async {
  var selected = controller.filter?.apiValue ?? 'all';

  final result = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        Widget option(String value, String label, IconData icon) {
          final active = selected == value;

          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              icon,
              color: active ? AppColors.primary : AppColors.textSecondary,
            ),
            title: Text(
              label,
              style: TextStyle(
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            trailing: active
                ? const Icon(Icons.check_circle, color: AppColors.primary)
                : null,
            onTap: () => setSheetState(() => selected = value),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Filtrar programaciones',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Selecciona el estado que deseas consultar.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              option('all', 'Todos los estados', Icons.layers_outlined),
              for (final status in ProgrammingStatus.values)
                option(status.apiValue, status.label, Icons.circle_outlined),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext, selected),
                child: const Text('Aplicar filtro'),
              ),
            ],
          ),
        );
      },
    ),
  );

  if (result == null || !controller.canRequest) return;

  await controller.applyFilter(
    result == 'all' ? null : ProgrammingStatus.fromApi(result),
  );
}

class CitizenProgrammingPage extends StatelessWidget {
  const CitizenProgrammingPage({
    super.key,
    required this.createController,
    this.showUpcomingInitially = false,
    this.active = true,
  });

  final ProgrammingController Function() createController;
  final bool showUpcomingInitially;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return ProgrammingView(
      createController: createController,
      upcoming: showUpcomingInitially,
      active: active,
      builder: (context, controller) {
        final result = controller.result;
        final month = controller.month;
        final selected = controller.selectedDate;
        final isTomorrow =
            controller.viewMode == ProgrammingViewMode.tomorrow;
        final isUpcoming =
            controller.viewMode == ProgrammingViewMode.upcoming;

        final displayItems = isUpcoming
            ? controller.upcomingItems
            : controller.selectedItems;

        final sectionTitle = isUpcoming
            ? 'Próximos servicios'
            : isTomorrow
            ? 'Programación de mañana'
            : selected == null
            ? 'Servicios programados'
            : programmingDateLabel(selected);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(showUpcomingInitially ? 'Servicios' : 'Programaciones'),
            actions: [
              IconButton(
                tooltip: 'Actualizar programaciones',
                onPressed: controller.canRequest ? controller.refresh : null,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                          'CALENDARIO DE RECOLECCIÓN',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Planifica tu día.',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          result == null
                              ? 'Consulta las próximas recolecciones de tu sector.'
                              : result.zoneName,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),

                        FilledButton.tonalIcon(
                          key: const ValueKey('services-filter-button'),
                          onPressed: controller.canRequest
                              ? () => _openServicesFilter(
                                    context,
                                    controller,
                                    isUpcoming: isUpcoming,
                                  )
                              : null,
                          icon: const Icon(Icons.tune_rounded),
                          label: const Text('Filtrar'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFDCFCE7),
                            foregroundColor: const Color(0xFF166534),
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              avatar: const Icon(
                                Icons.wb_sunny_outlined,
                                size: 17,
                              ),
                              label: const Text('Mañana'),
                              selected: isTomorrow,
                              onSelected: controller.canRequest
                                  ? (_) => unawaited(controller.loadTomorrow())
                                  : null,
                            ),
                            ChoiceChip(
                              avatar: const Icon(
                                Icons.upcoming_outlined,
                                size: 17,
                              ),
                              label: const Text('Próximas'),
                              selected: isUpcoming,
                              onSelected: controller.canRequest
                                  ? (_) => unawaited(controller.loadUpcoming())
                                  : null,
                            ),
                            ChoiceChip(
                              avatar: const Icon(
                                Icons.calendar_month_outlined,
                                size: 17,
                              ),
                              label: const Text('Calendario'),
                              selected:
                                  controller.viewMode ==
                                  ProgrammingViewMode.calendar,
                              onSelected: controller.canRequest
                                  ? (_) => unawaited(controller.showCalendar())
                                  : null,
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        if (!isUpcoming)
                          OutlinedButton.icon(
                            onPressed: controller.canRequest
                                ? () => _openStatusFilter(context, controller)
                                : null,
                            icon: const Icon(Icons.filter_list_rounded),
                            label: Text(
                              controller.filter == null
                                  ? 'Filtrar por estado'
                                  : 'Estado: ${controller.filter!.label}',
                            ),
                            style: OutlinedButton.styleFrom(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),

                        if (month != null &&
                            controller.viewMode ==
                                ProgrammingViewMode.calendar) ...[
                          const SizedBox(height: 20),
                          ProgrammingCalendar(
                            month: month,
                            selectedDate: selected,
                            today: result?.today,
                            markedDates: controller.markedDates,
                            onSelect: controller.selectDate,
                            onPrevious: controller.canRequest
                                ? controller.previousMonth
                                : null,
                            onNext: controller.canRequest
                                ? controller.nextMonth
                                : null,
                          ),
                        ],

                        if (controller.status ==
                                ProgrammingLoadStatus.initial ||
                            controller.isBusy) ...[
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ] else if (controller.error != null) ...[
                          const SizedBox(height: 16),
                          ProgrammingFeedback(
                            title: 'No se pudieron cargar las programaciones',
                            message: controller.error!.message,
                            icon: Icons.cloud_off_outlined,
                            onRetry: controller.canRequest
                                ? controller.refresh
                                : null,
                          ),
                        ] else if (result != null) ...[
                          const SizedBox(height: 24),
                          Text(
                            sectionTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isUpcoming
                                ? 'Este mes y el siguiente · ${displayItems.length} servicios pendientes'
                                : '${displayItems.length} servicios encontrados',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (displayItems.isEmpty)
                            ProgrammingFeedback(
                              title: isTomorrow
                                  ? 'No hay recolección programada para mañana'
                                  : isUpcoming
                                  ? 'No hay próximas programaciones'
                                  : 'No hay servicios programados',
                              message: isUpcoming
                                  ? 'No encontramos servicios pendientes para este mes ni para el siguiente. Puedes revisar otros meses desde el calendario.'
                                  : isTomorrow
                                  ? 'No tienes servicios registrados para el día siguiente. Revisa el calendario para consultar otras fechas.'
                                  : 'Selecciona otra fecha o modifica el filtro para consultar los servicios.',
                              icon: Icons.event_busy_outlined,
                            )
                          else
                            for (final item in displayItems) ...[
                              ProgrammingCard(
                                programming: item,
                                onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.programmingDetail,
                                  arguments: item.id,
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                        ],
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
}
