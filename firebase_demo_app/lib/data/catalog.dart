import '../models/demo_user.dart';
import '../models/product.dart';

class Catalog {
  static const products = <Product>[
    Product(
      id: 'product_001',
      name: 'Wireless Headphones',
      category: 'Electronics',
      price: 129,
      description:
          'Over-ear headphones with clear sound and a long battery life.',
      rating: 4.7,
    ),
    Product(
      id: 'product_002',
      name: 'Quiet Focus Workbook',
      category: 'Books',
      price: 24,
      description: 'A practical notebook for planning deep work sessions.',
      rating: 4.5,
    ),
    Product(
      id: 'product_003',
      name: 'Canvas Laptop Sleeve',
      category: 'Accessories',
      price: 42,
      description: 'Padded sleeve that fits most 13–14 inch laptops.',
      rating: 4.4,
    ),
    Product(
      id: 'product_004',
      name: 'Stoneware Pour-Over Set',
      category: 'Home & Living',
      price: 58,
      description: 'Ceramic pour-over dripper with a matching mug.',
      rating: 4.8,
    ),
    Product(
      id: 'product_005',
      name: 'Portable SSD 1TB',
      category: 'Electronics',
      price: 119,
      description: 'Fast external storage for photos and project files.',
      rating: 4.6,
    ),
    Product(
      id: 'product_006',
      name: 'Walnut Phone Stand',
      category: 'Accessories',
      price: 29,
      description: 'Simple wooden stand for desk calls and videos.',
      rating: 4.3,
    ),
  ];

  static const users = <DemoUser>[
    DemoUser(
      id: 'demo_user_001',
      name: 'Sarah Chen',
      tier: 'Pro Member',
      platform: 'Android',
    ),
    DemoUser(
      id: 'demo_user_002',
      name: 'Michael Brooks',
      tier: 'Free Tier',
      platform: 'iOS',
    ),
    DemoUser(
      id: 'demo_user_003',
      name: 'Emma Alvarez',
      tier: 'Pro Member',
      platform: 'Web',
    ),
    DemoUser(
      id: 'demo_user_004',
      name: 'David Kim',
      tier: 'Free Tier',
      platform: 'Android',
    ),
    DemoUser(
      id: 'demo_user_005',
      name: 'Priya Shah',
      tier: 'Enterprise',
      platform: 'iOS',
    ),
  ];
}
