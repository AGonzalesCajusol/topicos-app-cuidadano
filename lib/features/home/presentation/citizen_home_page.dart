import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../../auth/presentation/auth_scope.dart';
import '../../programming/application/programming_controller.dart';
import '../../programming/presentation/widgets/programming_calendar.dart';
import '../../programming/presentation/widgets/programming_card.dart';
import '../../programming/presentation/widgets/programming_feedback.dart';
import '../../programming/presentation/widgets/programming_view.dart';

class CitizenHomePage extends StatelessWidget {
  const CitizenHomePage({
    super.key,
    required this.createController,
    this.active = true,
  });

  final ProgrammingController Function() createController;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);

    return ProgrammingView(
      createController: createController,
      daily: true,
      active: active,
      builder: (context, controller) {
        final result = controller.result;

        return SafeArea(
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
                      const Row(
                        children: [
                          Icon(
                            Icons.eco_rounded,
                            color: AppColors.primary,
                            size: 30,
                          ),
                          SizedBox(width: 9),
                          Text(
                            'TOPICOS',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '¡Hola, ${auth.citizen?.firstName ?? 'ciudadano'}!',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Conoce los servicios de recolección de tu zona.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFF15803D)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  color: Colors.white,
                                  size: 19,
                                ),
                                SizedBox(width: 7),
                                Text(
                                  'MI ZONA',
                                  style: TextStyle(
                                    color: Color(0xFFDCFCE7),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              result?.zoneName ?? 'Zona asignada',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  Navigator.of(context)
                                      .pushNamed(AppRoutes.zoneManage),
                              child: const Text('Consultar mi zona'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Servicios de hoy',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Actualizar servicios',
                            onPressed: controller.canRequest
                                ? controller.refresh
                                : null,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),
                      if (result != null)
                        Text(
                          programmingDateLabel(result.today),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      const SizedBox(height: 16),
                      if (controller.status == ProgrammingLoadStatus.initial ||
                          controller.isBusy)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (controller.error != null)
                        ProgrammingFeedback(
                          title: 'No pudimos consultar los servicios',
                          message: controller.error!.message,
                          icon: Icons.cloud_off_outlined,
                          onRetry: controller.canRequest
                              ? controller.refresh
                              : null,
                        )
                      else if (controller.items.isEmpty)
                        const ProgrammingFeedback(
                          title: 'No hay servicios para hoy',
                          message:
                              'Consulta el calendario para conocer '
                              'las próximas fechas de recolección.',
                          icon: Icons.event_available_outlined,
                        )
                      else
                        for (final item in controller.items) ...[
                          ProgrammingCard(
                            programming: item,
                            onTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.programmingDetail,
                              arguments: item.id,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () =>
                            Navigator.of(context)
                                .pushNamed(AppRoutes.programming),
                        child: const Text('Mis programaciones'),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Juntos construimos una ciudad más limpia.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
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
