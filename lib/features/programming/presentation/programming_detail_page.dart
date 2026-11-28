import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../models/citizen_programming_model.dart';
import '../repositories/citizen_programming_repository.dart';

class ProgrammingDetailPage extends StatefulWidget {
  const ProgrammingDetailPage({required this.id, required this.repository, super.key});

  final int id;
  final CitizenProgrammingRepository repository;

  @override
  State<ProgrammingDetailPage> createState() => _ProgrammingDetailPageState();
}

class _ProgrammingDetailPageState extends State<ProgrammingDetailPage> {
  late Future<CitizenProgrammingModel> _programming;

  @override
  void initState() {
    super.initState();
    _programming = widget.repository.getDetail(widget.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detalle')), 
        body: FutureBuilder<CitizenProgrammingModel>(
          future: _programming,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const AppLoading(message: 'Cargando detalle');
            if (snapshot.hasError) {
              final error = snapshot.error;
              return AppErrorState(message: error is ApiException ? error.message : 'No se pudo cargar el detalle.', onRetry: () => setState(() => _programming = widget.repository.getDetail(widget.id)));
            }
            return _DetailContent(programming: snapshot.data!);
          },
        ),
      );
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.programming});

  final CitizenProgrammingModel programming;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppHeader(title: 'Detalle de programación', subtitle: 'Información recibida del backend'),
              const SizedBox(height: AppSpacing.lg),
              AppCard(child: Column(children: [
                _InfoRow(label: 'Fecha', value: programming.date == null ? 'No disponible' : DateFormat('dd/MM/yyyy').format(programming.date!)),
                _InfoRow(label: 'Zona', value: programming.zone.name),
                _InfoRow(label: 'Turno', value: programming.shift.name),
                _InfoRow(label: 'Horario', value: '${programming.shift.schedule.start} - ${programming.shift.schedule.end}'),
                _InfoRow(label: 'Estado', value: programming.status),
                _InfoRow(label: 'Vehículo', value: programming.vehicle.name),
                _InfoRow(label: 'Placa', value: programming.vehicle.plate),
              ])),
              const SizedBox(height: AppSpacing.md),
              if (programming.status == 'Iniciado') ...[
                AppButton.primary(label: 'Ver seguimiento GPS', onPressed: () => context.push('/programming/${programming.id}/tracking'), icon: Icons.location_on_outlined),
                const SizedBox(height: AppSpacing.md),
              ],
              Text('El seguimiento GPS estará disponible en una etapa posterior.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.secondaryText)),
            ]),
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)), Expanded(flex: 2, child: Text(value, textAlign: TextAlign.right))]),
      );
}
