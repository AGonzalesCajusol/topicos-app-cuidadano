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
import '../models/citizen_rating_model.dart';
import '../providers/citizen_rating_provider.dart';
import '../repositories/citizen_rating_repository.dart';

class RatingListPage extends StatefulWidget {
  const RatingListPage({required this.provider, super.key});

  final CitizenRatingProvider provider;

  @override
  State<RatingListPage> createState() => _RatingListPageState();
}

class _RatingListPageState extends State<RatingListPage> {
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
        appBar: AppBar(title: const Text('Mis calificaciones')),
        body: AnimatedBuilder(animation: widget.provider, builder: (context, _) => RefreshIndicator(onRefresh: () => widget.provider.load(refresh: true), child: _body(context))),
      );

  Widget _body(BuildContext context) {
    final provider = widget.provider;
    if (provider.status == CitizenRatingStatus.loading) return ListView(children: const [SizedBox(height: 220), AppLoading(message: 'Cargando calificaciones')]);
    if (provider.status == CitizenRatingStatus.error && provider.items.isEmpty) return ListView(children: [const SizedBox(height: 180), AppErrorState(message: provider.errorMessage, onRetry: provider.load)]);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        const AppHeader(title: 'Mis calificaciones', subtitle: 'Tus opiniones registradas'),
        const SizedBox(height: AppSpacing.md),
        _FilterCard(provider: provider, month: _month, from: _from, to: _to),
        const SizedBox(height: AppSpacing.md),
        if (provider.status == CitizenRatingStatus.empty) const SizedBox(height: 160, child: AppEmptyState(title: 'Aún no tienes calificaciones', message: 'Podrás consultar aquí tus opiniones registradas.')),
        for (final item in provider.items) _RatingCard(item),
        if (provider.status == CitizenRatingStatus.loadingMore) const Padding(padding: EdgeInsets.all(AppSpacing.md), child: AppLoading(inline: true)),
        if (provider.hasNextPage && provider.status != CitizenRatingStatus.loadingMore) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton.outlined(label: 'Cargar más', onPressed: provider.loadMore),
        ],
      ],
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({required this.provider, required this.month, required this.from, required this.to});

  final CitizenRatingProvider provider;
  final TextEditingController month;
  final TextEditingController from;
  final TextEditingController to;

  @override
  Widget build(BuildContext context) => AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Filtros', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(controller: month, label: 'Mes', hint: 'YYYY-MM', prefixIcon: Icons.calendar_month_outlined),
        const SizedBox(height: AppSpacing.sm),
        Row(children: [Expanded(child: AppTextField(controller: from, label: 'Desde', hint: 'YYYY-MM-DD')), const SizedBox(width: AppSpacing.sm), Expanded(child: AppTextField(controller: to, label: 'Hasta', hint: 'YYYY-MM-DD'))]),
        const SizedBox(height: AppSpacing.md),
        AppButton.secondary(label: 'Aplicar filtros', onPressed: () => provider.applyFilters(CitizenRatingFilters(month: month.text.trim(), from: from.text.trim(), to: to.text.trim()))),
      ]));
}

class _RatingCard extends StatelessWidget {
  const _RatingCard(this.rating);

  final CitizenRatingModel rating;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(onTap: () => context.push('/ratings/${rating.id}'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(rating.programming.date == null ? 'Fecha no disponible' : DateFormat('dd/MM/yyyy').format(rating.programming.date!), style: Theme.of(context).textTheme.titleMedium)), _Stars(stars: rating.stars)]),
          const SizedBox(height: AppSpacing.sm),
          Text(rating.programming.zone.name ?? 'Zona no disponible'),
          const SizedBox(height: AppSpacing.xs),
          Text(rating.comment?.isNotEmpty == true ? rating.comment! : 'Sin comentario', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText)),
        ])),
      );
}

class _Stars extends StatelessWidget {
  const _Stars({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: List.generate(5, (index) => Icon(index < stars ? Icons.star : Icons.star_border, size: 18, color: AppColors.primary)));
}
