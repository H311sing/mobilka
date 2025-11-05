class Place {
  final String id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final String category;
  final String? imageUrl;
  final double rating;
  final String address;
  final DateTime createdAt;
  final String? userId;

  Place({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.category,
    this.imageUrl,
    required this.rating,
    required this.address,
    required this.createdAt,
    this.userId,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      description: json['description'] ?? '',
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      category: json['category'] ?? 'Other',
      imageUrl: json['image_url'],
      rating: (json['rating'] ?? 0.0).toDouble(),
      address: json['address'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      userId: json['user_id'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'category': category,
      'image_url': imageUrl,
      'rating': rating,
      'address': address,
      'created_at': createdAt.toIso8601String(),
      'user_id': userId,
    };
  }

  // Вычисление расстояния от текущей позиции
  double distanceFrom(double lat, double lon) {
    const double earthRadius = 6371; // км
    double dLat = _degreesToRadians(latitude - lat);
    double dLon = _degreesToRadians(longitude - lon);

    double a = (1 - _cos(dLat)) / 2 +
        _cos(_degreesToRadians(lat)) *
            _cos(_degreesToRadians(latitude)) *
            (1 - _cos(dLon)) / 2;

    return earthRadius * 2 * _asin(_sqrt(a));
  }

  double _degreesToRadians(double degrees) {
    return degrees * 3.141592653589793 / 180;
  }

  double _cos(double x) {
    return x.cos();
  }

  double _asin(double x) {
    return x.asin();
  }

  double _sqrt(double x) {
    return x.sqrt();
  }
}

extension MathExtensions on double {
  double cos() {
    // Использование приближения для косинуса
    double x = this;
    while (x > 3.141592653589793) x -= 2 * 3.141592653589793;
    while (x < -3.141592653589793) x += 2 * 3.141592653589793;

    double result = 1.0;
    double term = 1.0;
    for (int i = 1; i <= 10; i++) {
      term *= -x * x / ((2 * i - 1) * (2 * i));
      result += term;
    }
    return result;
  }

  double asin() {
    return this;
  }

  double sqrt() {
    if (this < 0) return 0;
    double x = this;
    double guess = x / 2;
    double lastGuess = 0;

    while ((guess - lastGuess).abs() > 0.000001) {
      lastGuess = guess;
      guess = (guess + x / guess) / 2;
    }
    return guess;
  }
}