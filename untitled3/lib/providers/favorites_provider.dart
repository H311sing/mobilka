import 'package:flutter/material.dart';
import '../models/place.dart';
import '../services/supabase_service.dart';

class FavoritesProvider with ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();

  List<String> _favoriteIds = [];
  List<Place> _favoritePlaces = [];
  bool _isLoading = false;
  String _errorMessage = '';

  List<String> get favoriteIds => _favoriteIds;
  List<Place> get favoritePlaces => _favoritePlaces;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  Future<void> loadFavorites(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _favoriteIds = await _supabaseService.getFavoriteIds(userId);
      _favoritePlaces = await _supabaseService.getFavoritePlaces(userId);
    } catch (e) {
      _errorMessage = 'Ошибка загрузки избранного: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  bool isFavorite(String placeId) {
    return _favoriteIds.contains(placeId);
  }

  Future<bool> toggleFavorite(Place place, String userId) async {
    try {
      if (isFavorite(place.id)) {
        final success = await _supabaseService.removeFromFavorites(place.id, userId);
        if (success) {
          _favoriteIds.remove(place.id);
          _favoritePlaces.removeWhere((p) => p.id == place.id);
          notifyListeners();
          return true;
        }
      } else {
        final success = await _supabaseService.addToFavorites(place.id, userId);
        if (success) {
          _favoriteIds.add(place.id);
          _favoritePlaces.add(place);
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      _errorMessage = 'Ошибка: $e';
    }

    return false;
  }

  void clearFavorites() {
    _favoriteIds.clear();
    _favoritePlaces.clear();
    notifyListeners();
  }
}