import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/category_colors.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/l10n/app_localizations.dart';

/// The icons to choose from. The database stores the name.
const Map<String, IconData> categoryIcons = {
  'food': Icons.restaurant,
  'groceries': Icons.shopping_basket,
  'transport': Icons.directions_bus,
  'home': Icons.home,
  'bill': Icons.receipt,
  'shopping': Icons.shopping_bag,
  'health': Icons.medical_services,
  'education': Icons.school,
  'film': Icons.movie,
  'travel': Icons.flight,
  'family': Icons.family_restroom,
  'salary': Icons.payments,
  'business': Icons.storefront,
  'interest': Icons.percent,
  'gift': Icons.card_giftcard,
  'phone': Icons.smartphone,
  'car': Icons.directions_car,
  'fuel': Icons.local_gas_station,
  'sport': Icons.fitness_center,
  'pet': Icons.pets,
  'coffee': Icons.local_cafe,
  'repair': Icons.build,
  'other': Icons.category,
  'scale': Icons.balance,
};

/// What a screen reader says for an icon, and for a colour below.
String iconName(String icon, AppLocalizations texts) => switch (icon) {
  'food' => texts.iconFood,
  'groceries' => texts.iconGroceries,
  'transport' => texts.iconTransport,
  'home' => texts.iconHome,
  'bill' => texts.iconBill,
  'shopping' => texts.iconShopping,
  'health' => texts.iconHealth,
  'education' => texts.iconEducation,
  'film' => texts.iconFilm,
  'travel' => texts.iconTravel,
  'family' => texts.iconFamily,
  'salary' => texts.iconSalary,
  'business' => texts.iconBusiness,
  'interest' => texts.iconInterest,
  'gift' => texts.iconGift,
  'phone' => texts.iconPhone,
  'car' => texts.iconCar,
  'fuel' => texts.iconFuel,
  'sport' => texts.iconSport,
  'pet' => texts.iconPet,
  'coffee' => texts.iconCoffee,
  'repair' => texts.iconRepair,
  'scale' => texts.iconScale,
  _ => texts.iconOther,
};

String colorName(String color, AppLocalizations texts) => switch (color) {
  'orange' => texts.colorOrange,
  'yellow' => texts.colorYellow,
  'lime' => texts.colorLime,
  'green' => texts.colorGreen,
  'teal' => texts.colorTeal,
  'blue' => texts.colorBlue,
  'indigo' => texts.colorIndigo,
  'purple' => texts.colorPurple,
  'pink' => texts.colorPink,
  'red' => texts.colorRed,
  'brown' => texts.colorBrown,
  _ => texts.colorGrey,
};

/// The sign of a category. The name always stands beside it.
class const CategoryIcon(final CategoryLook look, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: categoryColor(look.color, context.scheme.brightness),
    foregroundColor: context.scheme.surfaceContainerLowest,
    child: Icon(categoryIcons[look.icon] ?? categoryIcons['other']),
  );
}
