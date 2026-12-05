import 'package:flutter/material.dart';

const String categoryFallbackAsset =
    'assets/category_fallback/category_bike.webp';

/// True only for a real remote category image, not WooCommerce placeholders.
bool hasOriginalCategoryImage(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      !const ['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty) {
    return false;
  }
  final path = uri.path.toLowerCase();
  return !path.endsWith('/blank.jpg') &&
      !path.contains('/woocommerce-placeholder');
}

class CategoryFallbackImage extends StatelessWidget {
  const CategoryFallbackImage({super.key, this.fit = BoxFit.contain});

  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      categoryFallbackAsset,
      fit: fit,
      filterQuality: FilterQuality.low,
    );
  }
}
