import 'package:flutter/material.dart';
import '../models/place.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import 'package:geolocator/geolocator.dart';

class PlacesProvider with ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  final LocationService _locationService = LocationService();

  List<Place> _places = [];
  List<Place> _filteredPlaces = [];
  Position? _currentPosition;
  bool _isLoading = false;
  String _selectedCategory = 'Все';
  String _errorMessage = '';

  List<Place> get places => _filteredPlaces.isEmpty ? _places : _filteredPlaces;
  Position? get currentPosition => _currentPosition;
  bool get isLoading => _isLoading;
  String get selectedCategory => _selectedCategory;
  String get errorMessage => _errorMessage;

  List<String> get categories => [
    'Все',
    'Достопримечательность',
    'Музей',
    'Парк',
    'Торговый центр',
    'Архитектура',
    'Религия',
    'Ресторан',
    'Отель',
  ];

  PlacesProvider() {
    loadPlaces();
    getCurrentLocation();
  }

  Future<void> loadPlaces() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _places = await _supabaseService.getAllPlaces();
      _filteredPlaces = _places;
    } catch (e) {
      _errorMessage = 'Ошибка загрузки мест: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> getCurrentLocation() async {
    _currentPosition = await _locationService.getCurrentLocation();
    notifyListeners();
  }

  Future<void> searchPlaces(String query) async {
    if (query.isEmpty) {
      _filteredPlaces = _places;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _filteredPlaces = await _supabaseService.searchPlaces(query);
    } catch (e) {
      _errorMessage = 'Ошибка поиска: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> filterByCategory(String category) async {
    _selectedCategory = category;
    _isLoading = true;
    notifyListeners();

    try {
      if (category == 'Все') {
        _filteredPlaces = await _supabaseService.getAllPlaces();
      } else {
        _filteredPlaces = await _supabaseService.filterByCategory(category);
      }
    } catch (e) {
      _errorMessage = 'Ошибка фильтрации: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  List<Place> getNearbyPlaces({double radiusKm = 10}) {
    if (_currentPosition == null) return [];

    return _places.where((place) {
      final distance = _locationService.calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        place.latitude,
        place.longitude,
      );
      return distance <= radiusKm;
    }).toList()
      ..sort((a, b) {
        final distA = _locationService.calculateDistance(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          a.latitude,
          a.longitude,
        );
        final distB = _locationService.calculateDistance(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          b.latitude,
          b.longitude,
        );
        return distA.compareTo(distB);
      });
  }

  double? getDistanceToPlace(Place place) {
    if (_currentPosition == null) return null;

    return _locationService.calculateDistance(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      place.latitude,
      place.longitude,
    );
  }

  Future<bool> addPlace(Place place) async {
    _isLoading = true;
    notifyListeners();

    try {
      final newPlace = await _supabaseService.addPlace(place);
      if (newPlace != null) {
        _places.insert(0, newPlace);
        _filteredPlaces = _places;
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      _errorMessage = 'Ошибка добавления места: $e';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }
}