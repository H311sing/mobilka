import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';
import '../main.dart';
import '../models/place.dart';
import '../models/favorite.dart';
import '../models/user_profile.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  // === МЕСТА ===

  // Получить все места
  Future<List<Place>> getAllPlaces() async {
    try {
      final response = await supabase
          .from(SupabaseConfig.placesTable)
          .select()
          .order('created_at', ascending: false);

      return (response as List).map((json) => Place.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching places: $e');
      return [];
    }
  }

  // Поиск мест
  Future<List<Place>> searchPlaces(String query) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.placesTable)
          .select()
          .or('name.ilike.%$query%,description.ilike.%$query%,category.ilike.%$query%')
          .order('rating', ascending: false);

      return (response as List).map((json) => Place.fromJson(json)).toList();
    } catch (e) {
      print('Error searching places: $e');
      return [];
    }
  }

  // Фильтр по категории
  Future<List<Place>> filterByCategory(String category) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.placesTable)
          .select()
          .eq('category', category)
          .order('rating', ascending: false);

      return (response as List).map((json) => Place.fromJson(json)).toList();
    } catch (e) {
      print('Error filtering places: $e');
      return [];
    }
  }

  // Добавить новое место (требует аутентификации)
  Future<Place?> addPlace(Place place) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.placesTable)
          .insert(place.toJson())
          .select()
          .single();

      return Place.fromJson(response);
    } catch (e) {
      print('Error adding place: $e');
      return null;
    }
  }

  // Получить место по ID
  Future<Place?> getPlaceById(String id) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.placesTable)
          .select()
          .eq('id', id)
          .single();

      return Place.fromJson(response);
    } catch (e) {
      print('Error fetching place: $e');
      return null;
    }
  }

  // === ИЗБРАННОЕ ===

  // Получить все избранные места пользователя
  Future<List<Place>> getFavoritePlaces(String userId) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.favoritesTable)
          .select('place_id, ${SupabaseConfig.placesTable}(*)')
          .eq('user_id', userId);

      return (response as List)
          .map((item) => Place.fromJson(item['places']))
          .toList();
    } catch (e) {
      print('Error fetching favorites: $e');
      return [];
    }
  }

  // Добавить в избранное
  Future<bool> addToFavorites(String placeId, String userId) async {
    try {
      await supabase.from(SupabaseConfig.favoritesTable).insert({
        'place_id': placeId,
        'user_id': userId,
      });
      return true;
    } catch (e) {
      print('Error adding to favorites: $e');
      return false;
    }
  }

  // Удалить из избранного
  Future<bool> removeFromFavorites(String placeId, String userId) async {
    try {
      await supabase
          .from(SupabaseConfig.favoritesTable)
          .delete()
          .eq('place_id', placeId)
          .eq('user_id', userId);
      return true;
    } catch (e) {
      print('Error removing from favorites: $e');
      return false;
    }
  }

  // Проверить, в избранном ли место
  Future<bool> isFavorite(String placeId, String userId) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.favoritesTable)
          .select()
          .eq('place_id', placeId)
          .eq('user_id', userId);

      return (response as List).isNotEmpty;
    } catch (e) {
      print('Error checking favorite: $e');
      return false;
    }
  }

  // Получить ID избранных мест
  Future<List<String>> getFavoriteIds(String userId) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.favoritesTable)
          .select('place_id')
          .eq('user_id', userId);

      return (response as List).map((item) => item['place_id'] as String).toList();
    } catch (e) {
      print('Error fetching favorite IDs: $e');
      return [];
    }
  }

  // === АУТЕНТИФИКАЦИЯ ===

  // Регистрация
  Future<AuthResponse?> signUp(String email, String password, {Map<String, dynamic>? data}) async {
    try {
      return await supabase.auth.signUp(
        email: email,
        password: password,
        data: data,
      );
    } catch (e) {
      print('Error signing up: $e');
      return null;
    }
  }

  // Вход
  Future<AuthResponse?> signIn(String email, String password) async {
    try {
      return await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      print('Error signing in: $e');
      return null;
    }
  }

  // Выход
  Future<void> signOut() async {
    try {
      await supabase.auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
    }
  }

  // Получить текущего пользователя
  User? getCurrentUser() {
    return supabase.auth.currentUser;
  }

  // === ПРОФИЛИ ПОЛЬЗОВАТЕЛЕЙ ===

  // Получить профиль по ID пользователя
  Future<UserProfile?> getProfile(String userId) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.profilesTable)
          .select()
          .eq('id', userId)
          .single();

      return UserProfile.fromJson(response);
    } catch (e) {
      print('Error fetching profile: $e');
      return null;
    }
  }

  // Создать профиль (обычно вызывается триггером автоматически)
  Future<UserProfile?> createProfile(UserProfile profile) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.profilesTable)
          .insert(profile.toJson())
          .select()
          .single();

      return UserProfile.fromJson(response);
    } catch (e) {
      print('Error creating profile: $e');
      return null;
    }
  }

  // Обновить профиль
  Future<UserProfile?> updateProfile(String userId, Map<String, dynamic> updates) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.profilesTable)
          .update(updates)
          .eq('id', userId)
          .select()
          .single();

      return UserProfile.fromJson(response);
    } catch (e) {
      print('Error updating profile: $e');
      return null;
    }
  }

  // Удалить профиль
  Future<bool> deleteProfile(String userId) async {
    try {
      await supabase
          .from(SupabaseConfig.profilesTable)
          .delete()
          .eq('id', userId);
      return true;
    } catch (e) {
      print('Error deleting profile: $e');
      return false;
    }
  }

  // Получить все профили (для админов или поиска пользователей)
  Future<List<UserProfile>> getAllProfiles({int limit = 50}) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.profilesTable)
          .select()
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map((json) => UserProfile.fromJson(json))
          .toList();
    } catch (e) {
      print('Error fetching all profiles: $e');
      return [];
    }
  }

  // === STORAGE (для изображений мест) ===

  // Загрузить изображение места
  Future<String?> uploadImage(String filePath, Uint8List fileBytes) async {
    try {
      await supabase.storage
          .from(SupabaseConfig.storageBlucket)
          .uploadBinary(filePath, fileBytes);

      final publicUrl = supabase.storage
          .from(SupabaseConfig.storageBlucket)
          .getPublicUrl(filePath);

      return publicUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  // Удалить изображение
  Future<bool> deleteImage(String filePath) async {
    try {
      await supabase.storage
          .from(SupabaseConfig.storageBlucket)
          .remove([filePath]);
      return true;
    } catch (e) {
      print('Error deleting image: $e');
      return false;
    }
  }

  // Получить список изображений
  Future<List<FileObject>> listImages(String folder) async {
    try {
      final response = await supabase.storage
          .from(SupabaseConfig.storageBlucket)
          .list(path: folder);
      return response;
    } catch (e) {
      print('Error listing images: $e');
      return [];
    }
  }

  // === STORAGE (для аватаров пользователей) ===

  // Загрузить аватар пользователя
  Future<String?> uploadAvatar(String userId, Uint8List fileBytes, String extension) async {
    try {
      final filePath = '$userId/avatar.$extension';

      await supabase.storage
          .from(SupabaseConfig.avatarsBucket)
          .uploadBinary(
        filePath,
        fileBytes,
        fileOptions: const FileOptions(upsert: true),
      );

      final publicUrl = supabase.storage
          .from(SupabaseConfig.avatarsBucket)
          .getPublicUrl(filePath);

      return publicUrl;
    } catch (e) {
      print('Error uploading avatar: $e');
      return null;
    }
  }

  // Удалить аватар пользователя
  Future<bool> deleteAvatar(String userId) async {
    try {
      final files = await supabase.storage
          .from(SupabaseConfig.avatarsBucket)
          .list(path: userId);

      if (files.isNotEmpty) {
        final filePaths = files.map((file) => '$userId/${file.name}').toList();
        await supabase.storage
            .from(SupabaseConfig.avatarsBucket)
            .remove(filePaths);
      }
      return true;
    } catch (e) {
      print('Error deleting avatar: $e');
      return false;
    }
  }

  // === ДОПОЛНИТЕЛЬНЫЕ УТИЛИТЫ ===

  // Проверить существование пользователя по email
  Future<bool> isEmailExists(String email) async {
    try {
      final response = await supabase
          .from(SupabaseConfig.profilesTable)
          .select('id')
          .eq('email', email);

      return (response as List).isNotEmpty;
    } catch (e) {
      print('Error checking email: $e');
      return false;
    }
  }

  // Получить статистику пользователя
  Future<Map<String, int>> getUserStats(String userId) async {
    try {
      // Количество избранных мест
      final favoritesResponse = await supabase
          .from(SupabaseConfig.favoritesTable)
          .select('id')
          .eq('user_id', userId);

      // Количество добавленных мест
      final placesResponse = await supabase
          .from(SupabaseConfig.placesTable)
          .select('id')
          .eq('user_id', userId);

      return {
        'favorites': (favoritesResponse as List).length,
        'places': (placesResponse as List).length,
      };
    } catch (e) {
      print('Error fetching user stats: $e');
      return {'favorites': 0, 'places': 0};
    }
  }
}