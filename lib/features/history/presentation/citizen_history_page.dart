import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../../auth/presentation/auth_scope.dart';
import '../../programming/presentation/widgets/programming_card.dart';
import '../../programming/presentation/widgets/programming_feedback.dart';

import '../application/history_controller.dart';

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
  });

  final HistoryController Function(int?) createController;
  final bool active;

  @override
  State<CitizenHistoryPage> createState() => _CitizenHistoryPageState();
}

class _CitizenHistoryPageState extends State<CitizenHistoryPage> {
  late final HistoryController _controller;

  bool _scheduled = false;
  bool _refreshOnActivate = false;

  DateTime? _month;

  static const _months = [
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

  String _date(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }

  Future<void> _selectMonth(DateTime month) async {
    if (!_controller.canRequest) return;

    setState(() {
      _month = DateTime(month.year, month.month);
    });

    await _controller.loadList(
      from: _date(DateTime(month.year, month.month)),
      to: _date(DateTime(month.year, month.month + 1, 0)),
    );
  }

  Future<void> _selectRange() async {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 5));

    final today = DateTime(now.year, now.month, now.day);

    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: 'Selecciona el intervalo',
      saveText: 'Aplicar',
      cancelText: 'Cancelar',
    );

    if (!mounted || range == null || !_controller.canRequest) {
      return;
    }

    setState(() => _month = null);

    await _controller.loadList(from: _date(range.start), to: _date(range.end));
  }

  Future<void> _openFilters() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Filtrar historial',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Elige el periodo que deseas consultar.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.all_inclusive_rounded),
              title: const Text('Todo el historial'),
              subtitle: const Text('Mostrar todos los recorridos finalizados'),
              trailing: _controller.from == null
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(sheetContext, 'all'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month_rounded),
              title: const Text('Este mes'),
              subtitle: const Text('Consultar recorridos del mes actual'),
              trailing: _month != null
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(sheetContext, 'month'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.date_range_rounded),
              title: const Text('Rango personalizado'),
              subtitle: const Text('Seleccionar fecha inicial y final'),
              trailing: _month == null && _controller.from != null
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(sheetContext, 'range'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || selected == null || !_controller.canRequest) return;

    if (selected == 'all') {
      setState(() => _month = null);
      await _controller.loadList();
    } else if (selected == 'month') {
      final now = DateTime.now().toUtc().subtract(const Duration(hours: 5));
      await _selectMonth(now);
    } else if (selected == 'range') {
      await _selectRange();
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
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Actividad',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => Navigator.of(context)
                                .pushNamed(AppRoutes.programming),
                            icon: const Icon(Icons.calendar_month_rounded),
                            label: const Text('Programaciones'),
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
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _controller.canRequest
                                  ? _openFilters
                                  : null,
                              icon: const Icon(Icons.tune_rounded),
                              label: const Text('Filtrar recorridos'),
                              style: OutlinedButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.filledTonal(
                            tooltip: 'Quitar filtros',
                            onPressed: _controller.canRequest &&
                                    _controller.from != null
                                ? () {
                                    setState(() => _month = null);
                                    unawaited(_controller.loadList());
                                  }
                                : null,
                            icon: const Icon(Icons.filter_alt_off_rounded),
                          ),
                        ],
                      ),
                      if (_controller.from != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Chip(
                              avatar: const Icon(Icons.calendar_today, size: 16),
                              label: Text(
                                _month != null
                                    ? '${_months[_month!.month - 1]} ${_month!.year}'
                                    : '${_controller.from} — ${_controller.to}',
                              ),
                              onDeleted: _controller.canRequest
                                  ? () {
                                      setState(() => _month = null);
                                      unawaited(_controller.loadList());
                                    }
                                  : null,
                            ),
                          ),
                        ),

                      if (_month != null)
                        Row(
                          children: [
                            IconButton(
                              onPressed: _controller.canRequest
                                  ? () => _selectMonth(
                                      DateTime(_month!.year, _month!.month - 1),
                                    )
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                            ),
                            Expanded(
                              child: Text(
                                '${_months[_month!.month - 1]} '
                                '${_month!.year}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _controller.canRequest
                                  ? () => _selectMonth(
                                      DateTime(_month!.year, _month!.month + 1),
                                    )
                                  : null,
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        )
                      else if (_controller.from != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            '${_controller.from} a ${_controller.to}',
                          ),
                        ),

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
