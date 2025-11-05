class SupabaseConfig {
  // Замените на ваши данные из Supabase Dashboard
  static const String supabaseUrl = 'https://fduxsckcxuvcekyglduh.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZkdXhzY2tjeHV2Y2VreWdsZHVoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE3NTU3MzEsImV4cCI6MjA3NzMzMTczMX0.3wwJWNwRLgfRfJbc8XzjZwJlYlvvs5MI0DUTbiQh1K8';

  // Названия таблиц
  static const String placesTable = 'places';
  static const String favoritesTable = 'favorites';
  static const String profilesTable = 'profiles';
  static const String avatarsBucket = 'avatars';
  static const String storageBlucket = 'place-images';
}