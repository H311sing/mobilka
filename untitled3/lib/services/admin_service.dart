import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  final _supabase = Supabase.instance.client;

  // Проверка админ прав
  Future<bool> isAdmin() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    try {
      final response = await _supabase
          .from('user_roles')
          .select('role')
          .eq('user_id', userId)
          .maybeSingle();

      return response?['role'] == 'admin';
    } catch (e) {
      return false;
    }
  }

  // === СТАТИСТИКА ===

  Future<Map<String, int>> getStatistics() async {
    try {
      // Подсчет пользователей - просто получаем все и считаем
      final usersResponse = await _supabase
          .from('profiles')
          .select('id');
      final usersCount = (usersResponse as List).length;

      // Подсчет мест
      final placesResponse = await _supabase
          .from('places')
          .select('id');
      final placesCount = (placesResponse as List).length;

      // Подсчет избранного
      final favoritesResponse = await _supabase
          .from('favorites')
          .select('id');
      final favoritesCount = (favoritesResponse as List).length;

      return {
        'users': usersCount,
        'places': placesCount,
        'favorites': favoritesCount,
      };
    } catch (e) {
      print('Ошибка получения статистики: $e');
      return {
        'users': 0,
        'places': 0,
        'favorites': 0,
      };
    }
  }

  // === УПРАВЛЕНИЕ МЕСТАМИ ===

  Future<List<Map<String, dynamic>>> getAllPlaces({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _supabase
          .from('places')
          .select()
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      print('Ошибка получения мест: $e');
      return [];
    }
  }

  Future<void> deletePlace(String placeId) async {
    try {
      await _supabase.from('places').delete().eq('id', placeId);
    } catch (e) {
      throw Exception('Ошибка удаления места: $e');
    }
  }

  Future<void> updatePlace(String placeId, Map<String, dynamic> data) async {
    try {
      await _supabase.from('places').update(data).eq('id', placeId);
    } catch (e) {
      throw Exception('Ошибка обновления места: $e');
    }
  }

  // === УПРАВЛЕНИЕ ПОЛЬЗОВАТЕЛЯМИ ===

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('id, email, full_name, avatar_url, created_at')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      print('Ошибка получения пользователей: $e');
      return [];
    }
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    try {
      // Проверяем, есть ли запись
      final existing = await _supabase
          .from('user_roles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (existing == null) {
        // Создаем новую запись
        await _supabase.from('user_roles').insert({
          'user_id': userId,
          'role': newRole,
        });
      } else {
        // Обновляем существующую
        await _supabase
            .from('user_roles')
            .update({'role': newRole}).eq('user_id', userId);
      }
    } catch (e) {
      throw Exception('Ошибка обновления роли: $e');
    }
  }

  Future<String?> getUserRole(String userId) async {
    try {
      final response = await _supabase
          .from('user_roles')
          .select('role')
          .eq('user_id', userId)
          .maybeSingle();

      return response?['role'] ?? 'user';
    } catch (e) {
      return 'user';
    }
  }

  // === ЛОГИ И АКТИВНОСТЬ ===

  Future<List<Map<String, dynamic>>> getRecentActivity({int limit = 20}) async {
    try {
      final response = await _supabase
          .from('places')
          .select('id, name, created_at, user_id')
          .order('created_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      print('Ошибка получения активности: $e');
      return [];
    }
  }

  // === ПОИСК ===

  Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    try {
      final response = await _supabase
          .from('places')
          .select()
          .or('name.ilike.%$query%,description.ilike.%$query%')
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      print('Ошибка поиска: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .or('email.ilike.%$query%,full_name.ilike.%$query%')
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      print('Ошибка поиска пользователей: $e');
      return [];
    }
  }

  // === СТАТИСТИКА ПО КАТЕГОРИЯМ ===

  Future<Map<String, int>> getPlacesByCategory() async {
    try {
      final response = await _supabase
          .from('places')
          .select('category');

      final places = List<Map<String, dynamic>>.from(response as List);
      final Map<String, int> categoryCounts = {};

      for (var place in places) {
        final category = place['category'] ?? 'Без категории';
        categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
      }

      return categoryCounts;
    } catch (e) {
      print('Ошибка получения статистики по категориям: $e');
      return {};
    }
  }

  // === СРЕДНИИ РЕЙТИНГ ===

  Future<double> getAverageRating() async {
    try {
      final response = await _supabase
          .from('places')
          .select('rating');

      final places = List<Map<String, dynamic>>.from(response as List);

      if (places.isEmpty) return 0.0;

      double sum = 0;
      int count = 0;

      for (var place in places) {
        if (place['rating'] != null) {
          sum += (place['rating'] as num).toDouble();
          count++;
        }
      }

      return count > 0 ? sum / count : 0.0;
    } catch (e) {
      print('Ошибка расчета среднего рейтинга: $e');
      return 0.0;
    }
  }
}