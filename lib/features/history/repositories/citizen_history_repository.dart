import '../../../core/network/api_response.dart';
import '../../../core/errors/json_contract_exception.dart';
import '../../../core/network/citizen_api_client.dart';
import '../models/citizen_history_model.dart';

class CitizenHistoryFilters {
  const CitizenHistoryFilters({this.month, this.from, this.to, this.zoneId, this.perPage = 15});

  final String? month;
  final String? from;
  final String? to;
  final int? zoneId;
  final int perPage;

  Map<String, dynamic> toQuery({int? page}) => {
        ...?(month?.isNotEmpty == true ? {'month': month} : null),
        ...?(from?.isNotEmpty == true ? {'from': from} : null),
        ...?(to?.isNotEmpty == true ? {'to': to} : null),
        ...?(zoneId == null ? null : {'zone_id': zoneId}),
        'per_page': perPage,
        ...?(page == null ? null : {'page': page}),
      };
}

class CitizenHistoryPage {
  const CitizenHistoryPage({required this.items, required this.meta, required this.links});

  final List<CitizenHistoryModel> items;
  final Map<String, dynamic> meta;
  final Map<String, dynamic> links;

  bool get hasNextPage => (meta['current_page'] as num?)?.toInt() != null && (meta['current_page'] as num).toInt() < ((meta['last_page'] as num?)?.toInt() ?? 1);
}

abstract interface class CitizenHistoryRepository {
  Future<CitizenHistoryPage> getList({required CitizenHistoryFilters filters, int page = 1});
  Future<CitizenHistoryModel> getDetail(int id);
}

class CitizenHistoryRepositoryImpl implements CitizenHistoryRepository {
  const CitizenHistoryRepositoryImpl(this.apiClient);

  final CitizenApiClient apiClient;

  @override
  Future<CitizenHistoryPage> getList({required CitizenHistoryFilters filters, int page = 1}) async {
    final response = await apiClient.get('/historial', queryParameters: filters.toQuery(page: page));
    final paginated = PaginatedResponse<CitizenHistoryModel>.fromJson(response.raw, parseItem: (item) => CitizenHistoryModel.fromJson(Map<String, dynamic>.from(item as Map)));
    return CitizenHistoryPage(items: paginated.data, meta: paginated.meta, links: paginated.links);
  }

  @override
  Future<CitizenHistoryModel> getDetail(int id) async {
    final response = await apiClient.get('/historial/$id');
    return CitizenHistoryModel.fromJson(jsonObject(response.raw['data'], 'data'));
  }
}
