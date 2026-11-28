import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../../../core/widgets/app_text_field.dart';

/// Demonstration-only screen for the visual component stage. It is not routed
/// from the production application flow.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TOPICOS Ciudadano')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 720 ? AppSpacing.xl : AppSpacing.md;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(horizontalPadding, AppSpacing.lg, horizontalPadding, AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppHeader(title: 'Sistema visual', subtitle: 'Componentes reutilizables de TOPICOS Ciudadano'),
                      const SizedBox(height: AppSpacing.lg),
                      _buildButtonsSection(),
                      const SizedBox(height: AppSpacing.lg),
                      _buildFieldsSection(),
                      const SizedBox(height: AppSpacing.lg),
                      _buildStatesSection(),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildButtonsSection() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Botones'),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton.primary(label: 'Primary', onPressed: () {}, expand: false),
              AppButton.secondary(label: 'Secondary', onPressed: () {}, expand: false),
              AppButton.outlined(label: 'Outlined', onPressed: () {}, expand: false),
              AppButton.primary(label: 'Cargando', onPressed: () {}, isLoading: true, expand: false),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.primary(label: 'Botón adaptable', onPressed: () {}),
        ],
      ),
    );
  }

  Widget _buildFieldsSection() {
    return AppCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle(title: 'Campos'),
            const SizedBox(height: AppSpacing.md),
            const AppTextField(label: 'Nombre', hint: 'Escribe tu nombre', prefixIcon: Icons.person_outline),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Contraseña',
              hint: 'Mínimo 6 caracteres',
              prefixIcon: Icons.lock_outline,
              obscureText: true,
              validator: (value) => value != null && value.length < 6 ? 'Usa al menos 6 caracteres' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.outlined(label: 'Validar formulario', onPressed: () => _formKey.currentState?.validate(), expand: false),
          ],
        ),
      ),
    );
  }

  Widget _buildStatesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(title: 'Estados'),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth >= 700 ? (constraints.maxWidth - AppSpacing.md) / 2 : constraints.maxWidth;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                SizedBox(width: itemWidth, height: 220, child: const AppCard(child: AppLoading(message: 'Cargando datos'))),
                SizedBox(width: itemWidth, height: 220, child: AppCard(child: AppErrorState(title: 'No se pudo cargar', onRetry: () {}))),
                SizedBox(width: itemWidth, height: 220, child: const AppCard(child: AppEmptyState(title: 'Sin resultados', message: 'Aquí aparecerá tu historial.'))),
                SizedBox(
                  width: itemWidth,
                  child: AppCard(
                    child: AppButton.outlined(
                      label: 'Abrir confirmación',
                      onPressed: () => AppConfirmDialog.show(
                        context: context,
                        title: '¿Deseas continuar?',
                        message: 'Este diálogo es una demostración visual.',
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(title, style: Theme.of(context).textTheme.titleLarge);
}
