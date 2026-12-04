import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';

import '../../auth/presentation/auth_scope.dart';
import '../../programming/presentation/widgets/programming_card.dart';
import '../../programming/presentation/widgets/programming_feedback.dart';

import '../application/history_controller.dart';

enum _HistoryPeriod { all, thisMonth, last30Days, custom }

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
      case _HistoryPeriod.custom:
        await _selectRange();
        break;
    }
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

                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                '¿Qué recorridos quieres consultar?',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Este historial incluye únicamente servicios finalizados.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Todo'),
                                    selected: _period == _HistoryPeriod.all,
                                    onSelected: _controller.canRequest
                                        ? (_) => _applyPeriod(_HistoryPeriod.all)
                                        : null,
                                  ),
                                  ChoiceChip(
                                    label: const Text('Este mes'),
                                    selected: _period == _HistoryPeriod.thisMonth,
                                    onSelected: _controller.canRequest
                                        ? (_) => _applyPeriod(_HistoryPeriod.thisMonth)
                                        : null,
                                  ),
                                  ChoiceChip(
                                    label: const Text('Últimos 30 días'),
                                    selected: _period == _HistoryPeriod.last30Days,
                                    onSelected: _controller.canRequest
                                        ? (_) => _applyPeriod(_HistoryPeriod.last30Days)
                                        : null,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _controller.canRequest
                                    ? _selectRange
                                    : null,
                                icon: const Icon(Icons.date_range_rounded),
                                label: const Text('Elegir fechas'),
                                style: OutlinedButton.styleFrom(
                                  alignment: Alignment.centerLeft,
                                ),
                              ),
                              if (_period != _HistoryPeriod.all) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.filter_alt_rounded,
                                      size: 17,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        _period == _HistoryPeriod.thisMonth
                                            ? 'Mostrando recorridos de este mes'
                                            : _period == _HistoryPeriod.last30Days
                                            ? 'Mostrando los últimos 30 días'
                                            : 'Periodo: ${_controller.from} al ${_controller.to}',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _controller.canRequest
                                          ? () => _applyPeriod(_HistoryPeriod.all)
                                          : null,
                                      child: const Text('Limpiar'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Card(
                        margin: EdgeInsets.zero,
                        color: const Color(0xFFEFF6FF),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.event_available_rounded,
                                    color: Color(0xFF1D4ED8),
                                    size: 28,
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '¿Buscas una próxima recolección?',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1E3A8A),
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Las futuras fechas están en Mis programaciones.',
                                          style: TextStyle(
                                            color: Color(0xFF1E40AF),
                                            fontSize: 12,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () => Navigator.of(context)
                                    .pushNamed(AppRoutes.programming, arguments: 'upcoming'),
                                icon: const Icon(Icons.calendar_month_rounded),
                                label: const Text('Ver próximas programaciones'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF1D4ED8),
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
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
