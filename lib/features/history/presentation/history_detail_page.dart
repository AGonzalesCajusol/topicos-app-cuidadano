import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../models/citizen_history_model.dart';
import '../repositories/citizen_history_repository.dart';

class HistoryDetailPage extends StatefulWidget {
  const HistoryDetailPage({required this.id, required this.repository, super.key});

  final int id;
  final CitizenHistoryRepository repository;

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  late Future<CitizenHistoryModel> _history;

  @override
  void initState() {
    super.initState();
    _history = widget.repository.getDetail(widget.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detalle del servicio')),
        body: FutureBuilder<CitizenHistoryModel>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const AppLoading(message: 'Cargando detalle');
            if (snapshot.hasError) {
              final error = snapshot.error;
              return AppErrorState(message: error is ApiException ? error.message : 'No se pudo cargar el detalle.', onRetry: () => setState(() => _history = widget.repository.getDetail(widget.id)));
            }
            return _DetailContent(history: snapshot.data!);
          },
        ),
      );
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.history});

  final CitizenHistoryModel history;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppHeader(title: 'Servicio histórico', subtitle: 'Información conservada por TOPICOS'),
              const SizedBox(height: AppSpacing.lg),
              AppCard(child: Column(children: [
                _InfoRow(label: 'Fecha', value: _date(history.date)),
                _InfoRow(label: 'Zona', value: history.zone.name ?? 'No disponible'),
                _InfoRow(label: 'Turno', value: history.shift.name ?? 'No disponible'),
                _InfoRow(label: 'Horario', value: '${history.shift.schedule.start} - ${history.shift.schedule.end}'),
                _InfoRow(label: 'Vehículo', value: history.vehicle.name ?? 'No disponible'),
                _InfoRow(label: 'Placa', value: history.vehicle.plate ?? 'No disponible'),
                _InfoRow(label: 'Estado', value: history.status),
                _InfoRow(label: 'Inicio', value: _dateTime(history.startedAt)),
                _InfoRow(label: 'Finalización', value: _dateTime(history.finishedAt)),
              ])),
              const SizedBox(height: AppSpacing.md),
              AppButton.primary(label: 'Calificar servicio', icon: Icons.star_outline, onPressed: () => context.push('/ratings/new/${history.id}')),
            ]),
          ),
        ),
      );

  String _date(DateTime? value) => value == null ? 'No disponible' : DateFormat('dd/MM/yyyy').format(value);
  String _dateTime(DateTime? value) => value == null ? 'No disponible' : DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(children: [Expanded(child: Text(label)), Expanded(flex: 2, child: Text(value, textAlign: TextAlign.right))]),
      );
}
