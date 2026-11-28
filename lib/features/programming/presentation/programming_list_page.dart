import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/citizen_programming_model.dart';
import '../providers/citizen_programming_provider.dart';
import '../repositories/citizen_programming_repository.dart';

class ProgrammingListPage extends StatefulWidget {
  const ProgrammingListPage({required this.provider, super.key});

  final CitizenProgrammingProvider provider;

  @override
  State<ProgrammingListPage> createState() => _ProgrammingListPageState();
}

class _ProgrammingListPageState extends State<ProgrammingListPage> {
  final _month = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.provider.load());
  }

  @override
  void dispose() {
    _month.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Programaciones')),
      body: AnimatedBuilder(
        animation: widget.provider,
        builder: (context, _) => RefreshIndicator(
          onRefresh: () => widget.provider.load(refresh: true),
          child: _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final provider = widget.provider;
    if (provider.status == CitizenProgrammingStatus.loading) return ListView(children: const [SizedBox(height: 220), AppLoading(message: 'Cargando programaciones')]);
    if (provider.status == CitizenProgrammingStatus.error && provider.items.isEmpty) {
      return ListView(children: [SizedBox(height: 180), AppErrorState(message: provider.errorMessage, onRetry: provider.load)]);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        const AppHeader(title: 'Programaciones', subtitle: 'Consulta los recorridos de tu zona'),
        const SizedBox(height: AppSpacing.md),
        _FilterCard(provider: provider, month: _month, from: _from, to: _to),
        const SizedBox(height: AppSpacing.md),
        if (provider.status == CitizenProgrammingStatus.empty) const SizedBox(height: 160, child: AppEmptyState(title: 'No hay programaciones', message: 'Prueba con otros filtros o vuelve más tarde.')),
        for (final item in provider.items) _ProgrammingCard(item),
        if (provider.status == CitizenProgrammingStatus.loadingMore) const Padding(padding: EdgeInsets.all(AppSpacing.md), child: AppLoading(inline: true)),
        if (provider.hasNextPage && provider.status != CitizenProgrammingStatus.loadingMore) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton.outlined(label: 'Cargar más', onPressed: provider.loadMore),
        ],
      ],
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({required this.provider, required this.month, required this.from, required this.to});

  final CitizenProgrammingProvider provider;
  final TextEditingController month;
  final TextEditingController from;
  final TextEditingController to;

  @override
  Widget build(BuildContext context) => AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Filtros', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(controller: month, label: 'Mes', hint: 'YYYY-MM', prefixIcon: Icons.calendar_month_outlined),
        const SizedBox(height: AppSpacing.sm),
        Row(children: [
          Expanded(child: AppTextField(controller: from, label: 'Desde', hint: 'YYYY-MM-DD')),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: AppTextField(controller: to, label: 'Hasta', hint: 'YYYY-MM-DD')),
        ]),
        const SizedBox(height: AppSpacing.md),
        AppButton.secondary(
          label: 'Aplicar filtros',
          onPressed: () => provider.applyFilters(CitizenProgrammingFilters(month: month.text.trim(), from: from.text.trim(), to: to.text.trim())),
        ),
      ]));
}

class _ProgrammingCard extends StatelessWidget {
  const _ProgrammingCard(this.item);

  final CitizenProgrammingModel item;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          onTap: () => context.push('/programming/${item.id}'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(item.date == null ? 'Fecha no disponible' : DateFormat('dd/MM/yyyy').format(item.date!), style: Theme.of(context).textTheme.titleMedium)),
              _StatusBadge(status: item.status),
            ]),
            const SizedBox(height: AppSpacing.sm),
            Text(item.zone.name, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.xs),
            Text('${item.shift.name} · ${item.shift.schedule.start} - ${item.shift.schedule.end}'),
            const SizedBox(height: AppSpacing.xs),
            Text('${item.vehicle.name} · ${item.vehicle.plate}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText)),
          ]),
        ),
      );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: AppColors.softGreen, borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs), child: Text(status)),
      );
}
