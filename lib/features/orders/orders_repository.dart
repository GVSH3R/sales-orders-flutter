import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/dio_client.dart';
import '../../core/models.dart';
import 'order_models.dart';
import 'order_request_mapper.dart';

class OrdersRepository {
  const OrdersRepository(this._dio);

  final Dio _dio;

  Future<PageResponse<Order>> list(OrderListQuery query) async {
    final params = <String, dynamic>{
      'page': query.page,
      'size': query.size,
    };
    if (query.createdFrom != null && isIsoDate(query.createdFrom)) {
      params['createdFrom'] = toApiDate(query.createdFrom!);
    }
    if (query.createdTo != null && isIsoDate(query.createdTo)) {
      params['createdTo'] = toApiDate(query.createdTo!);
    }

    final response = await _dio.get<Map<String, dynamic>>(
      '/api/orders',
      queryParameters: params,
    );
    return PageResponse.fromJson(response.data ?? const {}, Order.fromJson);
  }

  Future<Order> get(int id) async {
    final response = await _dio.get<Map<String, dynamic>>('/api/orders/$id');
    return Order.fromJson(response.data ?? const {});
  }

  Future<Order> create(CreateOrderRequest request, {required String idempotencyKey}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/orders',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return Order.fromJson(response.data ?? const {});
  }

  Future<Order> cancel(int id) async {
    final response = await _dio.post<Map<String, dynamic>>('/api/orders/$id/cancel');
    return Order.fromJson(response.data ?? const {});
  }
}

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(ref.watch(dioProvider)),
);
