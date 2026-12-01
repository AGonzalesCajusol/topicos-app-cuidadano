import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/programming_models.dart';

const programmingMonthNames = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

String programmingDateLabel(DateTime date) {
  const weekdays = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  final month = programmingMonthNames[date.month - 1].toLowerCase();

  return '${weekdays[date.weekday - 1]}, '
      '${date.day} de $month';
}

class ProgrammingCalendar extends StatelessWidget {
  const ProgrammingCalendar({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.today,
    required this.markedDates,
    required this.onSelect,
    this.onPrevious,
    this.onNext,
  });

  final DateTime month;
  final DateTime? selectedDate;
  final DateTime? today;
  final Set<String> markedDates;

  final ValueChanged<DateTime> onSelect;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final first = DateTime.utc(month.year, month.month);
    final days = DateTime.utc(month.year, month.month + 1, 0).day;

    final leading = first.weekday - 1;
    final cells = ((leading + days + 6) ~/ 7) * 7;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Mes anterior',
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '${programmingMonthNames[month.month - 1]} '
                    '${month.year}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Mes siguiente',
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final name in [
                  'Lun',
                  'Mar',
                  'Mié',
                  'Jue',
                  'Vie',
                  'Sáb',
                  'Dom',
                ])
                  Expanded(
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cells,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 47,
              ),
              itemBuilder: (context, index) {
                final day = index - leading + 1;

                if (day < 1 || day > days) {
                  return const SizedBox.shrink();
                }

                final date = DateTime.utc(month.year, month.month, day);

                final selected = selectedDate == date;
                final isToday = today == date;
                final marked = markedDates.contains(calendarDate(date));

                return Semantics(
                  button: true,
                  selected: selected,
                  label:
                      '${programmingDateLabel(date)}'
                      '${marked ? ', con servicios' : ''}',
                  child: InkWell(
                    key: ValueKey('calendar-${calendarDate(date)}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onSelect(date),
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: isToday && !selected
                            ? Border.all(color: AppColors.primary)
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: !marked
                                  ? Colors.transparent
                                  : selected
                                  ? Colors.white
                                  : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.circle, size: 7, color: AppColors.success),
                SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'Días con servicios programados',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
