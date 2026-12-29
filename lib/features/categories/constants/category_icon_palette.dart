import 'package:material_ui/material_ui.dart';

class CategoryIconOption {
  const CategoryIconOption({required this.code, required this.icon});

  final String code;
  final IconData icon;
}

class CategoryIconGroup {
  const CategoryIconGroup({required this.name, required this.icons});

  final String name;
  final List<CategoryIconOption> icons;
}

class CategoryIconPalette {
  static const List<CategoryIconGroup> groups = [
    CategoryIconGroup(
      name: 'Еда и напитки',
      icons: [
        CategoryIconOption(code: 'restaurant', icon: Icons.restaurant_outlined),
        CategoryIconOption(code: 'coffee', icon: Icons.coffee_outlined),
        CategoryIconOption(code: 'fastfood', icon: Icons.fastfood_outlined),
        CategoryIconOption(code: 'local_cafe', icon: Icons.local_cafe_outlined),
        CategoryIconOption(code: 'bakery', icon: Icons.bakery_dining_outlined),
        CategoryIconOption(code: 'lunch', icon: Icons.lunch_dining_outlined),
        CategoryIconOption(code: 'icecream', icon: Icons.icecream_outlined),
        CategoryIconOption(code: 'pizza', icon: Icons.local_pizza_outlined),
      ],
    ),
    CategoryIconGroup(
      name: 'Транспорт',
      icons: [
        CategoryIconOption(
          code: 'directions_car',
          icon: Icons.directions_car_outlined,
        ),
        CategoryIconOption(code: 'bus', icon: Icons.directions_bus_outlined),
        CategoryIconOption(code: 'train', icon: Icons.train_outlined),
        CategoryIconOption(code: 'flight', icon: Icons.flight_outlined),
        CategoryIconOption(
          code: 'bicycle',
          icon: Icons.directions_bike_outlined,
        ),
        CategoryIconOption(code: 'taxi', icon: Icons.local_taxi_outlined),
        CategoryIconOption(
          code: 'motorcycle',
          icon: Icons.two_wheeler_outlined,
        ),
        CategoryIconOption(
          code: 'fuel',
          icon: Icons.local_gas_station_outlined,
        ),
      ],
    ),
    CategoryIconGroup(
      name: 'Дом и быт',
      icons: [
        CategoryIconOption(code: 'home', icon: Icons.home_outlined),
        CategoryIconOption(code: 'chair', icon: Icons.chair_outlined),
        CategoryIconOption(
          code: 'construction',
          icon: Icons.construction_outlined,
        ),
        CategoryIconOption(code: 'lightbulb', icon: Icons.lightbulb_outline),
        CategoryIconOption(code: 'plumbing', icon: Icons.plumbing_outlined),
        CategoryIconOption(
          code: 'cleaning',
          icon: Icons.cleaning_services_outlined,
        ),
        CategoryIconOption(code: 'yard', icon: Icons.yard_outlined),
        CategoryIconOption(
          code: 'electrical',
          icon: Icons.electrical_services_outlined,
        ),
      ],
    ),
    CategoryIconGroup(
      name: 'Покупки и вещи',
      icons: [
        CategoryIconOption(code: 'shopping', icon: Icons.shopping_bag_outlined),
        CategoryIconOption(
          code: 'shopping_cart',
          icon: Icons.shopping_cart_outlined,
        ),
        CategoryIconOption(code: 'clothes', icon: Icons.checkroom_outlined),
        CategoryIconOption(code: 'devices', icon: Icons.devices_outlined),
        CategoryIconOption(code: 'phone', icon: Icons.phone_android_outlined),
        CategoryIconOption(code: 'computer', icon: Icons.computer_outlined),
        CategoryIconOption(code: 'store', icon: Icons.store_outlined),
        CategoryIconOption(
          code: 'card_giftcard',
          icon: Icons.card_giftcard_outlined,
        ),
      ],
    ),
    CategoryIconGroup(
      name: 'Здоровье и спорт',
      icons: [
        CategoryIconOption(
          code: 'medical',
          icon: Icons.medical_services_outlined,
        ),
        CategoryIconOption(code: 'medication', icon: Icons.medication_outlined),
        CategoryIconOption(
          code: 'hospital',
          icon: Icons.local_hospital_outlined,
        ),
        CategoryIconOption(
          code: 'dentist',
          icon: Icons.medical_services_outlined,
        ),
        CategoryIconOption(code: 'psychology', icon: Icons.psychology_outlined),
        CategoryIconOption(code: 'spa', icon: Icons.spa_outlined),
        CategoryIconOption(code: 'heart', icon: Icons.monitor_heart_outlined),
        CategoryIconOption(
          code: 'fitness',
          icon: Icons.fitness_center_outlined,
        ),
      ],
    ),
    CategoryIconGroup(
      name: 'Развлечения и отдых',
      icons: [
        CategoryIconOption(code: 'movie', icon: Icons.movie_outlined),
        CategoryIconOption(
          code: 'subscriptions',
          icon: Icons.subscriptions_outlined,
        ),
        CategoryIconOption(code: 'music', icon: Icons.music_note_outlined),
        CategoryIconOption(code: 'games', icon: Icons.sports_esports_outlined),
        CategoryIconOption(
          code: 'theater',
          icon: Icons.theater_comedy_outlined,
        ),
        CategoryIconOption(
          code: 'celebration',
          icon: Icons.celebration_outlined,
        ),
        CategoryIconOption(code: 'photo', icon: Icons.photo_camera_outlined),
        CategoryIconOption(code: 'book', icon: Icons.book_outlined),
      ],
    ),
    CategoryIconGroup(
      name: 'Финансы',
      icons: [
        CategoryIconOption(code: 'payments', icon: Icons.payments_outlined),
        CategoryIconOption(
          code: 'account_balance_wallet',
          icon: Icons.account_balance_wallet_outlined,
        ),
        CategoryIconOption(
          code: 'account_balance',
          icon: Icons.account_balance_outlined,
        ),
        CategoryIconOption(code: 'savings', icon: Icons.savings_outlined),
        CategoryIconOption(
          code: 'credit_card',
          icon: Icons.credit_card_outlined,
        ),
        CategoryIconOption(
          code: 'currency_exchange',
          icon: Icons.currency_exchange_outlined,
        ),
        CategoryIconOption(code: 'receipt', icon: Icons.receipt_long_outlined),
        CategoryIconOption(
          code: 'trending_up',
          icon: Icons.trending_up_outlined,
        ),
      ],
    ),
    CategoryIconGroup(
      name: 'Работа и образование',
      icons: [
        CategoryIconOption(code: 'work', icon: Icons.work_outline),
        CategoryIconOption(code: 'school', icon: Icons.school_outlined),
        CategoryIconOption(code: 'menu_book', icon: Icons.menu_book_outlined),
        CategoryIconOption(code: 'laptop', icon: Icons.laptop_mac_outlined),
        CategoryIconOption(
          code: 'business',
          icon: Icons.business_center_outlined,
        ),
        CategoryIconOption(code: 'science', icon: Icons.science_outlined),
        CategoryIconOption(code: 'calculate', icon: Icons.calculate_outlined),
        CategoryIconOption(code: 'language', icon: Icons.language_outlined),
      ],
    ),
    CategoryIconGroup(
      name: 'Семья и питомцы',
      icons: [
        CategoryIconOption(code: 'pets', icon: Icons.pets_outlined),
        CategoryIconOption(code: 'child_care', icon: Icons.child_care_outlined),
        CategoryIconOption(
          code: 'family',
          icon: Icons.family_restroom_outlined,
        ),
        CategoryIconOption(
          code: 'volunteer',
          icon: Icons.volunteer_activism_outlined,
        ),
        CategoryIconOption(
          code: 'child_friendly',
          icon: Icons.child_friendly_outlined,
        ),
        CategoryIconOption(code: 'stroller', icon: Icons.stroller_outlined),
        CategoryIconOption(code: 'park', icon: Icons.park_outlined),
        CategoryIconOption(code: 'sports', icon: Icons.sports_soccer_outlined),
      ],
    ),
    CategoryIconGroup(
      name: 'Другое',
      icons: [
        CategoryIconOption(code: 'category', icon: Icons.category_outlined),
        CategoryIconOption(code: 'more', icon: Icons.more_horiz),
        CategoryIconOption(code: 'event', icon: Icons.event_outlined),
        CategoryIconOption(code: 'phone_general', icon: Icons.phone_outlined),
        CategoryIconOption(code: 'wifi', icon: Icons.wifi_outlined),
        CategoryIconOption(code: 'travel', icon: Icons.travel_explore_outlined),
        CategoryIconOption(code: 'handyman', icon: Icons.handyman_outlined),
        CategoryIconOption(code: 'gift', icon: Icons.redeem_outlined),
      ],
    ),
  ];

  static Map<String, IconData> get icons => {
    for (final group in groups)
      for (final option in group.icons) option.code: option.icon,
  };

  static IconData iconForCode(String? code) {
    return icons[code] ?? Icons.category_outlined;
  }
}
