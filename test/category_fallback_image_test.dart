import 'package:flutter_test/flutter_test.dart';
import 'package:yanaworldwide_store/screens/top_category_detail_screen.dart';
import 'package:yanaworldwide_store/widgets/category_fallback_image.dart';

void main() {
  test('old cached placeholders use the local fallback', () {
    expect(hasOriginalCategoryImage(''), isFalse);
    expect(
      hasOriginalCategoryImage(
        'https://yanaworldwide.store/Yanaapp/Blank.jpg?v=126',
      ),
      isFalse,
    );
    expect(
      hasOriginalCategoryImage(
        'https://yanaworldwide.store/wp-content/uploads/woocommerce-placeholder.png',
      ),
      isFalse,
    );
  });

  test('original WordPress category image takes priority over stale artwork', () {
    const original = 'https://yanaworldwide.store/uploads/handlebar.jpg';
    final items = applyWordPressCategoryImages(
      const [
        MotorcycleAccessoryTab(
          title: 'Handle Bars',
          imageUrl: 'https://yanaworldwide.store/Yanaapp/Blank.jpg',
          link: '',
        ),
      ],
      [
        {
          'id': 123,
          'name': 'Handle Bars',
          'image': {'src': original},
        },
      ],
    );
    expect(items.single.imageUrl, original);
    expect(hasOriginalCategoryImage(items.single.imageUrl), isTrue);
    expect(items.single.categoryId, 123);
  });
}
