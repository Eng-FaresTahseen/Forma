/// One food item logged by the user (shared by Home, Nutrition and the sheet).
class FoodEntry {
  final String name;
  final String meal; // Breakfast / Lunch / Dinner / Snack
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
  const FoodEntry({
    required this.name,
    required this.meal,
    required this.kcal,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });
}
