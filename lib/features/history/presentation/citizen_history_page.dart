import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../../auth/presentation/auth_scope.dart';
import '../../programming/presentation/widgets/programming_card.dart';
import '../../programming/presentation/widgets/programming_feedback.dart';

import '../application/history_controller.dart';

enum _HistoryPeriod { all, thisMonth, last30Days, month, day, custom }

class CitizenHistoryTab extends StatelessWidget {
  const CitizenHistoryTab({
    super.key,
    required this.createController,
    required this.active,
  });

  final HistoryController Function(int?) createController;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);

    return CitizenHistoryPage(
      key: ValueKey((auth.sessionIdentity, auth.citizen?.zoneId)),
      createController: createController,
      active: active,
    );
  }
}

class CitizenHistoryPage extends StatefulWidget {
  const CitizenHistoryPage({
    super.key,
    required this.createController,
    this.active = true,
    this.showTitle = true,
  });

  final HistoryController Function(int?) createController;
  final bool active;
  final bool showTitle;

  @override
  State<CitizenHistoryPage> createState() => _CitizenHistoryPageState();
}

class _CitizenHistoryPageState extends State<CitizenHistoryPage> {
  late final HistoryController _controller;

  bool _scheduled = false;
  bool _refreshOnActivate = false;

  _HistoryPeriod _period = _HistoryPeriod.all;

  @override
  void initState() {
    super.initState();

    _controller = widget.createController(null);
  }

  @override
  void didUpdateWidget(covariant CitizenHistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.active && !oldWidget.active) {
      _refreshOnActivate = true;
    }
  }

  void _scheduleLoad() {
    if (_scheduled) return;

    _scheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;

      if (!mounted ||
          !widget.active ||
          ModalRoute.of(context)?.isCurrent != true ||
          !_controller.canRequest) {
        return;
      }

      _refreshOnActivate = false;

      unawaited(_controller.refreshList());
    });
  }

  DateTime _todayInLima() {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 5));
    return DateTime(now.year, now.month, now.day);
  }

  String _date(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }

  Future<void> _applyPeriod(_HistoryPeriod period) async {
    if (!_controller.canRequest) return;

    if (period == _HistoryPeriod.custom) {
      await _selectRange();
      return;
    }
    if (period == _HistoryPeriod.month) {
      await _selectMonth();
      return;
    }
    if (period == _HistoryPeriod.day) {
      await _selectDay();
      return;
    }

    final today = _todayInLima();
    setState(() => _period = period);

    switch (period) {
      case _HistoryPeriod.all:
        await _controller.loadList();
        break;
      case _HistoryPeriod.thisMonth:
        final firstDay = DateTime(today.year, today.month, 1);
        await _controller.loadList(
          from: _date(firstDay),
          to: _date(today),
        );
        break;
      case _HistoryPeriod.last30Days:
        final firstDay = today.subtract(const Duration(days: 29));
        await _controller.loadList(
          from: _date(firstDay),
          to: _date(today),
        );
        break;
      case _HistoryPeriod.month:
      case _HistoryPeriod.day:
      case _HistoryPeriod.custom:
        return;
    }
  }

  Future<void> _selectMonth() async {
    final today = _todayInLima();
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDate: today,
      helpText: 'Selecciona cualquier día del mes que deseas consultar',
      cancelText: 'Cancelar',
      confirmText: 'Ver mes',
    );

    if (!mounted || selected == null || !_controller.canRequest) return;

    final firstDay = DateTime(selected.year, selected.month, 1);
    final lastDay = selected.year == today.year && selected.month == today.month
        ? today
        : DateTime(selected.year, selected.month + 1, 0);

    setState(() => _period = _HistoryPeriod.month);
    await _controller.loadList(
      from: _date(firstDay),
      to: _date(lastDay),
    );
  }

  Future<void> _selectDay() async {
    final today = _todayInLima();
    final day = await showDatePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDate: today,
      helpText: 'Selecciona el día del recorrido',
      cancelText: 'Cancelar',
      confirmText: 'Ver recorridos',
    );

    if (!mounted || day == null || !_controller.canRequest) return;

    setState(() => _period = _HistoryPeriod.day);
    final selectedDate = _date(day);
    await _controller.loadList(from: selectedDate, to: selectedDate);
  }

  Future<void> _selectRange() async {
    final today = _todayInLima();

    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: 'Busca recorridos finalizados entre dos fechas',
      saveText: 'Ver recorridos',
      cancelText: 'Cancelar',
    );

    if (!mounted || range == null || !_controller.canRequest) {
      return;
    }

    setState(() => _period = _HistoryPeriod.custom);

    await _controller.loadList(
      from: _date(range.start),
      to: _date(range.end),
    );
  }

  Future<void> _showFilters() async {
    if (!_controller.canRequest) return;

    final selectedPeriod = await showModalBottomSheet<_HistoryPeriod>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        final sheetColor = Theme.of(sheetContext).colorScheme.surface;
        const accent = Color(0xFF166534);
        const accentSoft = Color(0xFFDCFCE7);

        Widget periodChip(String label, _HistoryPeriod period) {
          final selected = _period == period;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: true,
            onSelected: _controller.canRequest
                ? (_) => Navigator.of(sheetContext).pop(period)
                : null,
            selectedColor: accentSoft,
            backgroundColor: sheetColor,
            side: BorderSide(
              color: selected ? const Color(0xFF22A06B) : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
            labelStyle: TextStyle(
              color: selected
                  ? accent
                  : (isDark ? Colors.white70 : AppColors.textPrimary),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: sheetColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: Padding(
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
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.filter_alt_rounded,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Consultar recorridos por fecha',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Selecciona un día para ver los servicios que finalizaron en esa fecha.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar filtros',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    periodChip('Todo', _HistoryPeriod.all),
                    periodChip('Este mes', _HistoryPeriod.thisMonth),
                    periodChip('Últimos 30 días', _HistoryPeriod.last30Days),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _controller.canRequest
                      ? () => Navigator.of(sheetContext).pop(
                            _HistoryPeriod.month,
                          )
                      : null,
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: const Text('Elegir un mes'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    backgroundColor: accentSoft.withValues(alpha: 0.45),
                    side: const BorderSide(color: Color(0xFF86EFAC)),
                    minimumSize: const Size.fromHeight(48),
                    alignment: Alignment.centerLeft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _controller.canRequest
                      ? () => Navigator.of(sheetContext).pop(
                            _HistoryPeriod.day,
                          )
                      : null,
                  icon: const Icon(Icons.event_rounded),
                  label: const Text('Seleccionar día y ver recorridos'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    backgroundColor: accentSoft.withValues(alpha: 0.45),
                    side: const BorderSide(color: Color(0xFF86EFAC)),
                    minimumSize: const Size.fromHeight(48),
                    alignment: Alignment.centerLeft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _controller.canRequest
                      ? () => Navigator.of(sheetContext).pop(
                            _HistoryPeriod.custom,
                          )
                      : null,
                  icon: const Icon(Icons.date_range_rounded),
                  label: const Text('Elegir un rango de fechas'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    backgroundColor: accentSoft.withValues(alpha: 0.45),
                    side: const BorderSide(color: Color(0xFF86EFAC)),
                    minimumSize: const Size.fromHeight(48),
                    alignment: Alignment.centerLeft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Solo aparecerán los recorridos que realmente se hayan finalizado en la fecha elegida.',
                  style: TextStyle(
                    color: isDark ? Colors.white60 : AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedPeriod != null && mounted) {
      await _applyPeriod(selectedPeriod);
    }
  }

  Future<void> _openDetail(int id) async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.historyDetail, arguments: id);

    if (mounted && widget.active) {
      _refreshOnActivate = true;
      _scheduleLoad();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (widget.active &&
            (!_controller.attempted || _refreshOnActivate) &&
            _controller.canRequest) {
          _scheduleLoad();
        }

        final result = _controller.list;

        return SafeArea(
          child: RefreshIndicator(
            onRefresh: _controller.refreshList,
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
                      if (widget.showTitle) Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Historial de recorridos',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Actualizar historial',
                            onPressed: _controller.canRequest
                                ? _controller.refreshList
                                : null,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.history, color: Colors.white, size: 32),
                            SizedBox(height: 12),
                            Text(
                              'Servicios realizados',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Consulta los recorridos de tu zona '
                              'y tus calificaciones.',
                              style: TextStyle(
                                color: Color(0xFFDCFCE7),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Recorridos finalizados',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Elige una fecha para ver qué recorridos se realizaron ese día.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            key: const ValueKey('history-filter-button'),
                            onPressed: _controller.canRequest
                                ? _showFilters
                                : null,
                            icon: const Icon(Icons.calendar_month_rounded, size: 18),
                            label: const Text('Elegir fecha'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFDCFCE7),
                              foregroundColor: const Color(0xFF166534),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_period != _HistoryPeriod.all) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFBBF7D0),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.filter_alt_rounded,
                                size: 17,
                                color: Color(0xFF166534),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _period == _HistoryPeriod.thisMonth
                                      ? 'Mostrando recorridos de este mes'
                                      : _period == _HistoryPeriod.last30Days
                                          ? 'Mostrando los últimos 30 días'
                                          : _period == _HistoryPeriod.month
                                              ? 'Recorridos del mes ' +
                                                    (_controller.from?.substring(0, 7) ?? '—')
                                              : _period == _HistoryPeriod.day
                                                  ? 'Recorridos del día ' +
                                                        (_controller.from ?? '—')
                                                  : 'Periodo: ' +
                                                    (_controller.from ?? '—') +
                                                    ' al ' +
                                                    (_controller.to ?? '—'),
                                  style: const TextStyle(
                                    color: Color(0xFF166534),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _controller.canRequest
                                    ? () => _applyPeriod(_HistoryPeriod.all)
                                    : null,
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF166534),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('Quitar'),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      if (_controller.accessLost)
                        const ProgrammingFeedback(
                          title: 'Historial no disponible',
                          message: 'Tu sesión o zona ha cambiado.',
                          icon: Icons.lock_outline,
                        )
                      else if (_controller.isBusy || !_controller.attempted)
                        const Center(child: CircularProgressIndicator())
                      else if (_controller.error != null)
                        ProgrammingFeedback(
                          title: 'No pudimos cargar el historial',
                          message: _controller.error!.message,
                          icon: Icons.cloud_off_outlined,
                          onRetry: _controller.canRequest
                              ? _controller.refreshList
                              : null,
                        )
                      else if (result != null) ...[
                        Text(
                          '${result.pagination.total} '
                          'servicios realizados',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),

                        const SizedBox(height: 14),

                        if (result.items.isEmpty)
                          const ProgrammingFeedback(
                            title: 'Sin servicios registrados',
                            message:
                                'No hay recorridos finalizados '
                                'para las fechas seleccionadas.',
                            icon: Icons.history,
                          ),

                        for (final item in result.items) ...[
                          Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ProgrammingCard(
                                    programming: item.programming,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Icon(
                                        item.alreadyRated
                                            ? Icons.star
                                            : Icons.star_border,
                                        color: const Color(0xFFF59E0B),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          item.alreadyRated
                                              ? '${item.ratingStars}/5 · Calificado'
                                              : 'Pendiente de calificar',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    key: ValueKey(
                                      'history-detail-${item.programming.id}',
                                    ),
                                    onPressed: () =>
                                        _openDetail(item.programming.id),
                                    child: const Text(
                                      'Ver detalle del recorrido',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),
                        ],

                        if (result.pagination.lastPage > 1 ||
                            result.pagination.currentPage > 1)
                          Row(
                            children: [
                              IconButton(
                                onPressed:
                                    result.pagination.currentPage > 1 &&
                                        _controller.canRequest
                                    ? _controller.previousPage
                                    : null,
                                icon: const Icon(Icons.chevron_left),
                              ),
                              Expanded(
                                child: Text(
                                  'Página ${result.pagination.currentPage}'
                                  ' de ${result.pagination.lastPage}',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              IconButton(
                                onPressed:
                                    result.pagination.hasMorePages &&
                                        _controller.canRequest
                                    ? _controller.nextPage
                                    : null,
                                icon: const Icon(Icons.chevron_right),
                              ),
                            ],
                          ),
                      ],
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
