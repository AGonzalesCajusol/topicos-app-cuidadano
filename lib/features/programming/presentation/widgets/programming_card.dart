import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/programming_models.dart';
import 'programming_calendar.dart';

class ProgrammingCard extends StatelessWidget {
  const ProgrammingCard({super.key, required this.programming, this.onTap});

  final ProgrammingModel programming;
  final VoidCallback? onTap;

  Color get statusColor => switch (programming.status) {
    ProgrammingStatus.programmed => AppColors.primary,
    ProgrammingStatus.rescheduled => const Color(0xFFB45309),
    ProgrammingStatus.started => const Color(0xFF2563EB),
    ProgrammingStatus.finished => AppColors.success,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F2EA),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Servicio de recolección',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          programming.zoneName,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    programming.status.label,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              _InformationRow(
                icon: Icons.calendar_today_outlined,
                title: 'Fecha de recolección',
                value: '\${programmingDateLabel(programming.date)}, \${programming.date.year}',
              ),
              const SizedBox(height: 14),
              const Divider(height: 28),
              _InformationRow(
                icon: Icons.schedule_outlined,
                title: programming.shift ?? 'Turno no disponible',
                value: programming.hours ?? 'Horario no disponible',
              ),
              const SizedBox(height: 14),
              _InformationRow(
                icon: Icons.local_shipping_outlined,
                title: 'Vehículo asignado',
                value: programming.vehicle ?? 'No disponible',
              ),
              const SizedBox(height: 14),
              _InformationRow(
                icon: Icons.badge_outlined,
                title: 'Placa',
                value: programming.plate ?? 'No disponible',
              ),
              if (onTap != null) ...[
                const Divider(height: 28),
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ver detalle',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 21),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
