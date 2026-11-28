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
import '../models/citizen_history_model.dart';
import '../providers/citizen_history_provider.dart';
import '../repositories/citizen_history_repository.dart';

class HistoryListPage extends StatefulWidget {
  const HistoryListPage({required this.provider, super.key});

  final CitizenHistoryProvider provider;

  @override
  State<HistoryListPage> createState() => _HistoryListPageState();
}

class _HistoryListPageState extends State<HistoryListPage> {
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Historial de servicios')),
        body: AnimatedBuilder(
          animation: widget.provider,
          builder: (context, _) => RefreshIndicator(onRefresh: () => widget.provider.load(refresh: true), child: _body(context)),
        ),
      );

  Widget _body(BuildContext context) {
    final provider = widget.provider;
    if (provider.status == CitizenHistoryStatus.loading) return ListView(children: const [SizedBox(height: 220), AppLoading(message: 'Cargando historial')]);
    if (provider.status == CitizenHistoryStatus.error && provider.items.isEmpty) return ListView(children: [const SizedBox(height: 180), AppErrorState(message: provider.errorMessage, onRetry: provider.load)]);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        const AppHeader(title: 'Historial', subtitle: 'Revisa tus servicios completados'),
        const SizedBox(height: AppSpacing.md),
        _FilterCard(provider: provider, month: _month, from: _from, to: _to),
        const SizedBox(height: AppSpacing.md),
        if (provider.status == CitizenHistoryStatus.empty) const SizedBox(height: 160, child: AppEmptyState(title: 'Historial vacío', message: 'Todavía no tienes servicios completados.')),
        for (final item in provider.items) _HistoryCard(item),
        if (provider.status == CitizenHistoryStatus.loadingMore) const Padding(padding: EdgeInsets.all(AppSpacing.md), child: AppLoading(inline: true)),
        if (provider.hasNextPage && provider.status != CitizenHistoryStatus.loadingMore) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton.outlined(label: 'Cargar más', onPressed: provider.loadMore),
        ],
      ],
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({required this.provider, required this.month, required this.from, required this.to});

  final CitizenHistoryProvider provider;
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
        AppButton.secondary(label: 'Aplicar filtros', onPressed: () => provider.applyFilters(CitizenHistoryFilters(month: month.text.trim(), from: from.text.trim(), to: to.text.trim()))),
      ]));
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard(this.item);

  final CitizenHistoryModel item;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          onTap: () => context.push('/history/${item.id}'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(item.date == null ? 'Fecha no disponible' : DateFormat('dd/MM/yyyy').format(item.date!), style: Theme.of(context).textTheme.titleMedium)),
              _StatusBadge(status: item.status),
            ]),
            const SizedBox(height: AppSpacing.sm),
            Text(item.zone.name ?? 'Zona no disponible', style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.xs),
            Text('${item.shift.name ?? 'Turno no disponible'} · ${item.shift.schedule.start} - ${item.shift.schedule.end}'),
            const SizedBox(height: AppSpacing.xs),
            Text('${item.vehicle.name ?? 'Vehículo no disponible'} · ${item.vehicle.plate ?? 'Placa no disponible'}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText)),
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
