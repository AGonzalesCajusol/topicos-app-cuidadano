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
  required bool isTomorrow,
  required bool isCalendar,
}) async {
  final result = await showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(sheetContext).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '¿Qué deseas consultar?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            const _FilterSectionTitle('PROGRAMACIONES'),
            const SizedBox(height: 6),
            _serviceMenuItem(
              key: const ValueKey('services-filter-upcoming'),
              icon: Icons.event_note_rounded,
              title: 'Próximas',
              subtitle: 'Todos los servicios pendientes',
              selected: isUpcoming,
              onTap: () => Navigator.of(sheetContext).pop('upcoming'),
            ),
            _serviceMenuItem(
              key: const ValueKey('services-filter-tomorrow'),
              icon: Icons.wb_sunny_outlined,
              title: 'Mañana',
              subtitle: 'Servicios programados para mañana',
              selected: isTomorrow,
              onTap: () => Navigator.of(sheetContext).pop('tomorrow'),
            ),
            _serviceMenuItem(
              key: const ValueKey('services-filter-calendar'),
              icon: Icons.calendar_month_outlined,
              title: 'Elegir una fecha',
              subtitle: 'Consultar el calendario de recolección',
              selected: isCalendar,
              onTap: () => Navigator.of(sheetContext).pop('calendar'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1),
            ),
            const _FilterSectionTitle('HISTORIAL'),
            const SizedBox(height: 6),
            _serviceMenuItem(
              key: const ValueKey('services-filter-history'),
              icon: Icons.history_rounded,
              title: 'Recorridos realizados',
              subtitle: 'Servicios finalizados y filtros por fecha',
              selected: false,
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

  if (!controller.canRequest) return;

  switch (result) {
    case 'upcoming':
      if (!isUpcoming) await controller.loadUpcoming();
      break;
    case 'tomorrow':
      if (!isTomorrow) await controller.loadTomorrow();
      break;
    case 'calendar':
      if (!isCalendar) await controller.showCalendar();
      break;
  }
}

class _FilterSectionTitle extends StatelessWidget {
  const _FilterSectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 4),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

Widget _serviceMenuItem({
  required Key key,
  required IconData icon,
  required String title,
  required String subtitle,
  required bool selected,
  required VoidCallback onTap,
}) {
  const accent = Color(0xFF166534);

  return ListTile(
    key: key,
    dense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    selected: selected,
    selectedTileColor: const Color(0xFFDCFCE7),
    leading: Icon(icon, color: selected ? accent : AppColors.textSecondary),
    title: Text(
      title,
      style: TextStyle(
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      ),
    ),
    subtitle: Text(subtitle),
    trailing: selected
        ? const Icon(Icons.check_circle_rounded, color: accent)
        : const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
    onTap: onTap,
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Planifica tu día.',
                                style: Theme.of(context).textTheme.headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                              ),
                            ),
                            Material(
                              color: const Color(0xFF166534),
                              borderRadius: BorderRadius.circular(14),
                              child: IconButton(
                                key: const ValueKey('services-filter-button'),
                                tooltip: 'Abrir filtros de servicios',
                                onPressed: controller.canRequest
                                    ? () => _openServicesFilter(
                                          context,
                                          controller,
                                          isUpcoming: isUpcoming,
                                          isTomorrow: isTomorrow,
                                          isCalendar: controller.viewMode ==
                                              ProgrammingViewMode.calendar,
                                        )
                                    : null,
                                icon: const Icon(
                                  Icons.filter_list_rounded,
                                  color: Colors.white,
                                  size: 25,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFF166534),
                                  foregroundColor: Colors.white,
                                  fixedSize: const Size(50, 50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ],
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

                        const SizedBox(height: 12),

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
