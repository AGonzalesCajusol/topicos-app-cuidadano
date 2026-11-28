import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../models/citizen_rating_model.dart';
import '../repositories/citizen_rating_repository.dart';

class RatingDetailPage extends StatefulWidget {
  const RatingDetailPage({required this.id, required this.repository, super.key});

  final int id;
  final CitizenRatingRepository repository;

  @override
  State<RatingDetailPage> createState() => _RatingDetailPageState();
}

class _RatingDetailPageState extends State<RatingDetailPage> {
  late Future<CitizenRatingModel> _rating;

  @override
  void initState() {
    super.initState();
    _rating = widget.repository.getDetail(widget.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detalle de calificación')),
        body: FutureBuilder<CitizenRatingModel>(
          future: _rating,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const AppLoading(message: 'Cargando calificación');
            if (snapshot.hasError) {
              final error = snapshot.error;
              return AppErrorState(message: error is ApiException ? error.message : 'No se pudo cargar el detalle.', onRetry: () => setState(() => _rating = widget.repository.getDetail(widget.id)));
            }
            final rating = snapshot.data!;
            return SingleChildScrollView(padding: const EdgeInsets.all(AppSpacing.lg), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppHeader(title: 'Calificación registrada', subtitle: 'Las calificaciones no se pueden editar ni eliminar.'),
              const SizedBox(height: AppSpacing.lg),
              AppCard(child: Column(children: [
                _Row(label: 'Puntuación', value: '${rating.stars}/5'),
                _Row(label: 'Fecha', value: rating.createdAt == null ? 'No disponible' : DateFormat('dd/MM/yyyy HH:mm').format(rating.createdAt!.toLocal())),
                _Row(label: 'Servicio', value: '#${rating.programming.id ?? '—'}'),
                _Row(label: 'Zona', value: rating.programming.zone.name ?? 'No disponible'),
                _Row(label: 'Turno', value: rating.programming.shift.name ?? 'No disponible'),
                _Row(label: 'Horario', value: '${rating.programming.shift.schedule.start} - ${rating.programming.shift.schedule.end}'),
                _Row(label: 'Vehículo', value: rating.programming.vehicle.name ?? 'No disponible'),
                _Row(label: 'Placa', value: rating.programming.vehicle.plate ?? 'No disponible'),
              ])),
              const SizedBox(height: AppSpacing.md),
              AppCard(child: Text(rating.comment?.isNotEmpty == true ? rating.comment! : 'Sin comentario')),
            ]))));
          },
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm), child: Row(children: [Expanded(child: Text(label)), Expanded(flex: 2, child: Text(value, textAlign: TextAlign.right))]));
}
