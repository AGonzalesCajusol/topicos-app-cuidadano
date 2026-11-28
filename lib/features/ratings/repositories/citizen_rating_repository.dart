import '../../../core/network/api_response.dart';
import '../../../core/errors/json_contract_exception.dart';
import '../../../core/network/citizen_api_client.dart';
import '../models/citizen_rating_model.dart';

class CitizenRatingFilters {
  const CitizenRatingFilters({this.month, this.from, this.to, this.perPage = 15});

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

class CitizenRatingPage {
  const CitizenRatingPage({required this.items, required this.meta, required this.links});

  final List<CitizenRatingModel> items;
  final Map<String, dynamic> meta;
  final Map<String, dynamic> links;

  bool get hasNextPage => (meta['current_page'] as num?)?.toInt() != null && (meta['current_page'] as num).toInt() < ((meta['last_page'] as num?)?.toInt() ?? 1);
}

abstract interface class CitizenRatingRepository {
  Future<CitizenRatingModel> create({required int programmingId, required int stars, String? comment});
  Future<CitizenRatingPage> getList({required CitizenRatingFilters filters, int page = 1});
  Future<CitizenRatingModel> getDetail(int id);
}

class CitizenRatingRepositoryImpl implements CitizenRatingRepository {
  const CitizenRatingRepositoryImpl(this.apiClient);

  final CitizenApiClient apiClient;

  @override
  Future<CitizenRatingModel> create({required int programmingId, required int stars, String? comment}) async {
    final response = await apiClient.post('/calificaciones', body: {
      'programming_id': programmingId,
      'stars': stars,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    });
    return CitizenRatingModel.fromJson(jsonObject(response.raw['data'], 'data'));
  }

  @override
  Future<CitizenRatingPage> getList({required CitizenRatingFilters filters, int page = 1}) async {
    final response = await apiClient.get('/calificaciones', queryParameters: filters.toQuery(page: page));
    final paginated = PaginatedResponse<CitizenRatingModel>.fromJson(response.raw, parseItem: (item) => CitizenRatingModel.fromJson(Map<String, dynamic>.from(item as Map)));
    return CitizenRatingPage(items: paginated.data, meta: paginated.meta, links: paginated.links);
  }

  @override
  Future<CitizenRatingModel> getDetail(int id) async {
    final response = await apiClient.get('/calificaciones/$id');
    return CitizenRatingModel.fromJson(Map<String, dynamic>.from(response.raw['data'] as Map));
  }
}
