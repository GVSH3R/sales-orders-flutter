import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/dio_client.dart';
import '../../core/models.dart';
import 'item_models.dart';

class ItemsRepository {
  const ItemsRepository(this._dio);

  final Dio _dio;

  Future<PageResponse<Item>> list({int page = 0, int size = 10}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/items',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResponse.fromJson(response.data ?? const {}, Item.fromJson);
  }

  Future<Item> create({required String name, required double price}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/items',
      data: {'name': name.trim(), 'price': price},
    );
    return Item.fromJson(response.data ?? const {});
  }

  Future<Item> updatePrice({required int id, required double price}) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/api/items/$id',
      data: {'price': price},
    );
    return Item.fromJson(response.data ?? const {});
  }
}

final itemsRepositoryProvider = Provider<ItemsRepository>(
  (ref) => ItemsRepository(ref.watch(dioProvider)),
);
