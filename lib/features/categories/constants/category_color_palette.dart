class CategoryColorGroup {
  const CategoryColorGroup({required this.name, required this.colors});

  final String name;
  final List<int> colors;
}

abstract final class CategoryColorPalette {
  static const List<CategoryColorGroup> groups = [
    CategoryColorGroup(
      name: 'Красные и коралловые',
      colors: [
        0xFFB85C5C,
        0xFFCC6868,
        0xFFD47D70,
        0xFFB87575,
        0xFFE18B7A,
        0xFF994D59,
      ],
    ),
    CategoryColorGroup(
      name: 'Розовые',
      colors: [
        0xFFCA789D,
        0xFFD982A8,
        0xFFB96388,
        0xFFE39BB5,
        0xFFA95D78,
        0xFFCC8C9F,
      ],
    ),
    CategoryColorGroup(
      name: 'Фиолетовые',
      colors: [
        0xFF8D79B5,
        0xFF9B83C7,
        0xFF765E9E,
        0xFFB096D1,
        0xFF806C91,
        0xFFA58AB8,
      ],
    ),
    CategoryColorGroup(
      name: 'Синие',
      colors: [
        0xFF5C8DAD,
        0xFF477BA5,
        0xFF6B9FC2,
        0xFF52769B,
        0xFF789DBB,
        0xFF416783,
      ],
    ),
    CategoryColorGroup(
      name: 'Голубые',
      colors: [
        0xFF65A6B5,
        0xFF79B8C5,
        0xFF528EAA,
        0xFF8BC3CE,
        0xFF5D91A0,
        0xFF70A9C0,
      ],
    ),
    CategoryColorGroup(
      name: 'Бирюзовые',
      colors: [
        0xFF5D9B9A,
        0xFF4F8987,
        0xFF70AAA4,
        0xFF438F82,
        0xFF83B8AA,
        0xFF527E79,
      ],
    ),
    CategoryColorGroup(
      name: 'Зелёные',
      colors: [
        0xFF789B78,
        0xFF668B67,
        0xFF8A9B55,
        0xFF91A96E,
        0xFF557D5D,
        0xFFA0B58A,
      ],
    ),
    CategoryColorGroup(
      name: 'Жёлтые',
      colors: [
        0xFFD4B45C,
        0xFFC5A34B,
        0xFFE0C477,
        0xFFB99A45,
        0xFFD9C18E,
        0xFFA88C43,
      ],
    ),
    CategoryColorGroup(
      name: 'Оранжевые',
      colors: [
        0xFFD49A52,
        0xFFC98245,
        0xFFE0A466,
        0xFFB96F3D,
        0xFFD58A59,
        0xFFA96D48,
      ],
    ),
    CategoryColorGroup(
      name: 'Коричневые и нейтральные',
      colors: [
        0xFFAA8A62,
        0xFF927653,
        0xFFB49A79,
        0xFF77818C,
        0xFF65717D,
        0xFF89939B,
      ],
    ),
  ];

  static List<int> get colors => [for (final group in groups) ...group.colors];
}
