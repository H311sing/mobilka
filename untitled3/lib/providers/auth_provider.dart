import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';
import '../services/supabase_service.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../main.dart';

class AuthProvider with ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  User? _currentUser;
  UserProfile? _userProfile;
  UserRole? _userRole;
  bool _isLoading = true;

  User? get currentUser => _currentUser;
  UserProfile? get userProfile => _userProfile;
  UserRole? get userRole => _userRole;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  bool get isAdmin => _userRole?.isAdmin ?? false;
  String? get userId => _currentUser?.id;

  AuthProvider() {
    _initAuth();
  }

  void _initAuth() {
    _currentUser = supabase.auth.currentUser;
    _isLoading = false;

    // Загрузить профиль если пользователь авторизован
    if (_currentUser != null) {
      _loadUserProfile();
      _loadUserRole();
    }

    notifyListeners();

    // Слушать изменения аутентификации
    supabase.auth.onAuthStateChange.listen((data) {
      _currentUser = data.session?.user;
      if (_currentUser != null) {
        _loadUserProfile();
        _loadUserRole();
      } else {
        _userProfile = null;
        _userRole = null;
      }
      notifyListeners();
    });
  }

  // Загрузить профиль пользователя с повторными попытками
  Future<void> _loadUserProfile() async {
    if (_currentUser == null) return;

    // Попытаться загрузить профиль с повторами (триггер может срабатывать с задержкой)
    for (int i = 0; i < 5; i++) {
      _userProfile = await _supabaseService.getProfile(_currentUser!.id);
      if (_userProfile != null) {
        notifyListeners();
        return;
      }
      // Подождать перед следующей попыткой
      await Future.delayed(Duration(milliseconds: 500 * (i + 1)));
    }

    // Если профиль не создался автоматически, создать вручную
    if (_userProfile == null) {
      debugPrint('Profile not found, creating manually...');
      _userProfile = await _createProfileManually();
    }

    notifyListeners();
  }

  // Загрузить роль пользователя
  Future<void> _loadUserRole() async {
    if (_currentUser == null) return;

    try {
      final response = await supabase
          .from('user_roles')
          .select()
          .eq('user_id', _currentUser!.id)
          .maybeSingle();

      if (response != null) {
        _userRole = UserRole.fromJson(response);
      } else {
        // Если роли нет, создаем роль 'user' по умолчанию
        await _createDefaultRole();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user role: $e');
    }
  }

  // Создать роль по умолчанию
  Future<void> _createDefaultRole() async {
    if (_currentUser == null) return;

    try {
      final response = await supabase
          .from('user_roles')
          .insert({
        'user_id': _currentUser!.id,
        'role': 'user',
      })
          .select()
          .single();

      _userRole = UserRole.fromJson(response);
      notifyListeners();
    } catch (e) {
      debugPrint('Error creating default role: $e');
    }
  }

  // Проверить является ли пользователь администратором
  Future<bool> checkIsAdmin() async {
    if (_currentUser == null) return false;

    try {
      final response = await supabase
          .from('user_roles')
          .select('role')
          .eq('user_id', _currentUser!.id)
          .maybeSingle();

      return response?['role'] == 'admin';
    } catch (e) {
      debugPrint('Error checking admin status: $e');
      return false;
    }
  }

  // Создать профиль вручную (если триггер не сработал)
  Future<UserProfile?> _createProfileManually() async {
    if (_currentUser == null) return null;

    try {
      final profile = UserProfile(
        id: _currentUser!.id,
        email: _currentUser!.email ?? '',
        fullName: _currentUser!.userMetadata?['full_name'] ?? '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      return await _supabaseService.createProfile(profile);
    } catch (e) {
      debugPrint('Error creating profile manually: $e');
      return null;
    }
  }

  // Регистрация с дополнительными данными
  Future<String?> signUp(String email, String password, {String? fullName}) async {
    try {
      debugPrint('Starting sign up for: $email');

      final response = await _supabaseService.signUp(
        email,
        password,
        data: {
          'full_name': fullName ?? '',
        },
      );

      if (response?.user != null) {
        debugPrint('User created: ${response!.user!.id}');
        _currentUser = response.user;

        // Подождать создания профиля триггером
        debugPrint('Waiting for profile creation...');
        await _loadUserProfile();
        await _loadUserRole();

        if (_userProfile != null) {
          debugPrint('Profile loaded successfully');
        } else {
          debugPrint('Profile not found after sign up');
        }

        notifyListeners();
        return null; // Успех
      }
      return 'Ошибка регистрации';
    } catch (e) {
      debugPrint('Sign up error: $e');
      return e.toString();
    }
  }

  Future<String?> signIn(String email, String password) async {
    try {
      final response = await _supabaseService.signIn(email, password);
      if (response?.user != null) {
        _currentUser = response!.user;
        await _loadUserProfile();
        await _loadUserRole();
        notifyListeners();
        return null; // Успех
      }
      return 'Неверный email или пароль';
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await _supabaseService.signOut();
    _currentUser = null;
    _userProfile = null;
    _userRole = null;
    notifyListeners();
  }

  // Обновить профиль
  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    if (_currentUser == null) return false;

    final updatedProfile = await _supabaseService.updateProfile(
      _currentUser!.id,
      updates,
    );

    if (updatedProfile != null) {
      _userProfile = updatedProfile;
      notifyListeners();
      return true;
    }
    return false;
  }

  // Обновить аватар
  Future<bool> updateAvatar(Uint8List imageBytes, String extension) async {
    if (_currentUser == null) return false;

    final avatarUrl = await _supabaseService.uploadAvatar(
      _currentUser!.id,
      imageBytes,
      extension,
    );

    if (avatarUrl != null) {
      return await updateProfile({'avatar_url': avatarUrl});
    }
    return false;
  }

  // Получить статистику пользователя
  Future<Map<String, int>> getUserStats() async {
    if (_currentUser == null) return {'favorites': 0, 'places': 0};
    return await _supabaseService.getUserStats(_currentUser!.id);
  }
}