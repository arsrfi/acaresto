import 'package:material_ui/material_ui.dart';

class CompanyProfile {
  const CompanyProfile({
    required this.name,
    required this.tagline,
    required this.address,
    required this.email,
    required this.phone,
    this.logoIndex = 0,
    this.brandColorValue = 0xFFE06D3B,
  });

  final String name;
  final String tagline;
  final String address;
  final String email;
  final String phone;
  final int logoIndex;
  final int brandColorValue;

  Color get brandColor => Color(brandColorValue);

  static const List<IconData> logoIcons = [
    Icons.restaurant_rounded,
    Icons.local_cafe_rounded,
    Icons.ramen_dining_rounded,
    Icons.bakery_dining_rounded,
    Icons.local_pizza_rounded,
    Icons.storefront_rounded,
  ];

  static const List<Color> brandColors = [
    Color(0xFFE06D3B),
    Color(0xFF2E7D5B),
    Color(0xFFD99B26),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFDC3545),
  ];

  IconData get logoIcon => logoIcons[logoIndex.clamp(0, logoIcons.length - 1)];

  CompanyProfile copyWith({
    String? name,
    String? tagline,
    String? address,
    String? email,
    String? phone,
    int? logoIndex,
    int? brandColorValue,
  }) {
    return CompanyProfile(
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      address: address ?? this.address,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      logoIndex: logoIndex ?? this.logoIndex,
      brandColorValue: brandColorValue ?? this.brandColorValue,
    );
  }

  static const CompanyProfile defaultProfile = CompanyProfile(
    name: 'AcaResto',
    tagline: 'Modern Culinary & Bistro',
    address: 'Jl. Jenderal Sudirman No. 88, Jakarta',
    email: 'halo@acaresto.id',
    phone: '0812-3456-7890',
    logoIndex: 0,
    brandColorValue: 0xFFE06D3B,
  );
}
