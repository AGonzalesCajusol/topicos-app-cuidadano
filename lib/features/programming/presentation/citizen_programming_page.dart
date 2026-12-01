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

class CitizenProgrammingPage extends StatelessWidget {
  const CitizenProgrammingPage({super.key, required this.createController});

  final ProgrammingController Function() createController;

  @override
  Widget build(BuildContext context) {
    return ProgrammingView(
      createController: createController,
      builder: (context, controller) {
        final result = controller.result;
        final month = controller.month;
        final selected = controller.selectedDate;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Programaciones'),
            actions: [
              IconButton(
                tooltip: 'Actualizar calendario',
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
                              ? 'Consulta los servicios de tu sector.'
                              : result.zoneName,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (month != null)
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
                            title: 'No se pudo cargar el calendario',
                            message: controller.error!.message,
                            icon: Icons.cloud_off_outlined,
                            onRetry: controller.canRequest
                                ? controller.refresh
                                : null,
                          ),
                        ] else if (result != null) ...[
                          const SizedBox(height: 20),
                          DropdownButtonFormField<String>(
                            initialValue: controller.filter?.apiValue ?? 'all',
                            decoration: const InputDecoration(
                              labelText: 'Filtrar por estado',
                              prefixIcon: Icon(Icons.filter_list_rounded),
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: 'all',
                                child: Text('Todos los estados'),
                              ),
                              for (final status in ProgrammingStatus.values)
                                DropdownMenuItem(
                                  value: status.apiValue,
                                  child: Text(status.label),
                                ),
                            ],
                            onChanged: controller.canRequest
                                ? (value) {
                                    controller.applyFilter(
                                      value == null || value == 'all'
                                          ? null
                                          : ProgrammingStatus.fromApi(value),
                                    );
                                  }
                                : null,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            selected == null
                                ? 'Servicios programados'
                                : programmingDateLabel(selected),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${controller.selectedItems.length} '
                            'servicios encontrados',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (controller.selectedItems.isEmpty)
                            const ProgrammingFeedback(
                              title: 'No hay servicios programados',
                              message:
                                  'Selecciona otra fecha o modifica '
                                  'el filtro para consultar los servicios.',
                              icon: Icons.event_busy_outlined,
                            )
                          else
                            for (final item in controller.selectedItems) ...[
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
