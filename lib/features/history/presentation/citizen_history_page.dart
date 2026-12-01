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
                              'Historial',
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

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Todos'),
                            selected: _controller.from == null,
                            onSelected: _controller.canRequest
                                ? (_) {
                                    setState(() => _month = null);
                                    unawaited(_controller.loadList());
                                  }
                                : null,
                          ),
                          ChoiceChip(
                            label: const Text('Por mes'),
                            selected: _month != null,
                            onSelected: _controller.canRequest
                                ? (_) {
                                    final now = DateTime.now().toUtc().subtract(
                                      const Duration(hours: 5),
                                    );

                                    unawaited(_selectMonth(now));
                                  }
                                : null,
                          ),
                          ChoiceChip(
                            label: const Text('Por fechas'),
                            selected:
                                _month == null && _controller.from != null,
                            onSelected: _controller.canRequest
                                ? (_) => unawaited(_selectRange())
                                : null,
                          ),
                        ],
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
