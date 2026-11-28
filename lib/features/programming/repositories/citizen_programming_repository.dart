import '../../../core/network/api_response.dart';
import '../../../core/errors/json_contract_exception.dart';
import '../../../core/network/citizen_api_client.dart';
import '../models/citizen_programming_model.dart';

class CitizenProgrammingFilters {
  const CitizenProgrammingFilters({this.month, this.from, this.to, this.perPage = 15});

  final String? month;
  final String? from;
  final String? to;
  final int perPage;

  Map<String, dynamic> toQuery({int? page}) => {
        ...?(month?.isNotEmpty == true ? {'month': month} : null),
        ...?(from?.isNotEmpty == true ? {'from': from} : null),
        ...?(to?.isNotEmpty == true ? {'to': to} : null),
        'per_page': perPage,
        ...?(page == null ? null : {'page': page}),
      };
}

class CitizenProgrammingPage {
  const CitizenProgrammingPage({required this.items, required this.meta, required this.links});

  final List<CitizenProgrammingModel> items;
  final Map<String, dynamic> meta;
  final Map<String, dynamic> links;

  bool get hasNextPage => (meta['current_page'] as num?)?.toInt() != null && (meta['current_page'] as num).toInt() < ((meta['last_page'] as num?)?.toInt() ?? 1);
}

abstract interface class CitizenProgrammingRepository {
  Future<CitizenProgrammingPage> getList({required CitizenProgrammingFilters filters, int page = 1});
  Future<CitizenProgrammingModel> getDetail(int id);
}

class CitizenProgrammingRepositoryImpl implements CitizenProgrammingRepository {
  const CitizenProgrammingRepositoryImpl(this.apiClient);

  final CitizenApiClient apiClient;

  @override
  Future<CitizenProgrammingPage> getList({required CitizenProgrammingFilters filters, int page = 1}) async {
    final response = await apiClient.get('/programaciones', queryParameters: filters.toQuery(page: page));
    final paginated = PaginatedResponse<CitizenProgrammingModel>.fromJson(response.raw, parseItem: (item) => CitizenProgrammingModel.fromJson(Map<String, dynamic>.from(item as Map)));
    return CitizenProgrammingPage(items: paginated.data, meta: paginated.meta, links: paginated.links);
  }

  @override
  Future<CitizenProgrammingModel> getDetail(int id) async {
    final response = await apiClient.get('/programaciones/$id');
    return CitizenProgrammingModel.fromJson(jsonObject(response.raw['data'], 'data'));
  }
}
