import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:topicos_ciudadano/features/programming/models/citizen_programming_model.dart';
import 'package:topicos_ciudadano/features/programming/presentation/programming_detail_page.dart';
import 'package:topicos_ciudadano/features/programming/repositories/citizen_programming_repository.dart';

class _FakeProgrammingRepository implements CitizenProgrammingRepository {
  @override
  Future<CitizenProgrammingPage> getList({required CitizenProgrammingFilters filters, int page = 1}) => throw UnimplementedError();

  @override
  Future<CitizenProgrammingModel> getDetail(int id) async => CitizenProgrammingModel(
        id: id,
        date: DateTime(2026, 11, 20),
        zone: const CitizenProgrammingZone(id: 1, name: 'Zona Centro'),
        shift: const CitizenProgrammingShift(id: 1, name: 'Manana', schedule: CitizenProgrammingSchedule(start: '08:00', end: '12:00')),
        status: 'Iniciado',
        vehicle: const CitizenProgrammingVehicle(id: 1, name: 'Recolector', code: 'R-1', plate: 'ABC-123'),
      );
}

void main() {
  testWidgets('el seguimiento conserva el ID de la programación', (tester) async {
    final router = GoRouter(
      initialLocation: '/programming/42',
      routes: [
        GoRoute(path: '/programming/:id', builder: (context, state) => ProgrammingDetailPage(id: int.parse(state.pathParameters['id']!), repository: _FakeProgrammingRepository())),
        GoRoute(path: '/programming/:id/tracking', builder: (context, state) => Text('tracking-${state.pathParameters['id']}')),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver seguimiento GPS'));
    await tester.pumpAndSettle();
    expect(find.text('tracking-42'), findsOneWidget);
  });
}
