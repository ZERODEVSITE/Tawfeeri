import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/units.dart';

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.kind,
    this.icon,
  });

  final int id;
  final String code;
  final String nameAr;
  final String nameEn;
  final String kind;
  final String? icon;

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;

  factory CategoryItem.fromMap(Map<String, dynamic> m) => CategoryItem(
        id: m['id'] as int,
        code: m['code'] as String,
        nameAr: m['name_ar'] as String,
        nameEn: m['name_en'] as String,
        kind: m['kind'] as String,
        icon: m['icon'] as String?,
      );
}

class HouseholdMember {
  const HouseholdMember({
    this.id,
    required this.name,
    this.ageGroup,
    this.portionFactor = 1.0,
    this.allergies,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String? ageGroup; // child, teen, adult, senior
  final double portionFactor;
  final String? allergies;
  final String createdAt;

  factory HouseholdMember.fromMap(Map<String, dynamic> m) => HouseholdMember(
        id: m['id'] as int?,
        name: m['name'] as String,
        ageGroup: m['age_group'] as String?,
        portionFactor: (m['portion_factor'] as num?)?.toDouble() ?? 1.0,
        allergies: m['allergies'] as String?,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'age_group': ageGroup,
        'portion_factor': portionFactor,
        'allergies': allergies,
        'created_at': createdAt,
      };
}

class FoodPreference {
  const FoodPreference({
    this.id,
    this.memberId,
    required this.type,
    required this.value,
  });

  final int? id;
  final int? memberId;
  final String type; // like, dislike, avoid_tag, prefer_tag, allergy
  final String value;

  factory FoodPreference.fromMap(Map<String, dynamic> m) => FoodPreference(
        id: m['id'] as int?,
        memberId: m['member_id'] as int?,
        type: m['type'] as String,
        value: m['value'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'member_id': memberId,
        'type': type,
        'value': value,
      };
}

class Budget {
  const Budget({
    this.id,
    required this.period,
    required this.amount,
    required this.startDate,
    this.endDate,
    this.isActive = true,
  });

  final int? id;
  final String period; // daily, weekly, monthly
  final Money amount;
  final String startDate;
  final String? endDate;
  final bool isActive;

  factory Budget.fromMap(Map<String, dynamic> m) => Budget(
        id: m['id'] as int?,
        period: m['period'] as String,
        amount: Money(m['amount'] as int),
        startDate: m['start_date'] as String,
        endDate: m['end_date'] as String?,
        isActive: (m['is_active'] as int? ?? 1) == 1,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'period': period,
        'amount': amount.minor,
        'start_date': startDate,
        'end_date': endDate,
        'is_active': isActive ? 1 : 0,
      };
}

class Expense {
  const Expense({
    this.id,
    required this.amount,
    this.categoryCode,
    required this.spentAt,
    this.note,
    this.purchaseId,
  });

  final int? id;
  final Money amount;
  final String? categoryCode;
  final String spentAt;
  final String? note;
  final int? purchaseId;

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'] as int?,
        amount: Money(m['amount'] as int),
        categoryCode: m['category_code'] as String?,
        spentAt: m['spent_at'] as String,
        note: m['note'] as String?,
        purchaseId: m['purchase_id'] as int?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'amount': amount.minor,
        'category_code': categoryCode,
        'spent_at': spentAt,
        'note': note,
        'purchase_id': purchaseId,
      };
}

class Store {
  const Store({
    this.id,
    required this.name,
    required this.type,
    this.address,
    this.area,
    this.phone,
    this.notes,
    this.imagePath,
    this.delivers = false,
    this.deliveryFee,
    this.openingHours,
    this.isFavorite = false,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String type;
  final String? address;
  final String? area;
  final String? phone;
  final String? notes;
  final String? imagePath;
  final bool delivers;
  final Money? deliveryFee;
  final String? openingHours;
  final bool isFavorite;
  final String createdAt;

  factory Store.fromMap(Map<String, dynamic> m) => Store(
        id: m['id'] as int?,
        name: m['name'] as String,
        type: m['type'] as String,
        address: m['address'] as String?,
        area: m['area'] as String?,
        phone: m['phone'] as String?,
        notes: m['notes'] as String?,
        imagePath: m['image_path'] as String?,
        delivers: (m['delivers'] as int? ?? 0) == 1,
        deliveryFee: m['delivery_fee'] != null ? Money(m['delivery_fee'] as int) : null,
        openingHours: m['opening_hours'] as String?,
        isFavorite: (m['is_favorite'] as int? ?? 0) == 1,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'type': type,
        'address': address,
        'area': area,
        'phone': phone,
        'notes': notes,
        'image_path': imagePath,
        'delivers': delivers ? 1 : 0,
        'delivery_fee': deliveryFee?.minor,
        'opening_hours': openingHours,
        'is_favorite': isFavorite ? 1 : 0,
        'created_at': createdAt,
      };
}

class Product {
  const Product({
    this.id,
    required this.nameAr,
    required this.nameEn,
    this.categoryId,
    required this.unit,
    this.defaultPrice,
    this.isSeed = false,
    required this.createdAt,
  });

  final int? id;
  final String nameAr;
  final String nameEn;
  final int? categoryId;
  final Unit unit;
  final Money? defaultPrice;
  final bool isSeed;
  final String createdAt;

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;

  factory Product.fromMap(Map<String, dynamic> m) => Product(
        id: m['id'] as int?,
        nameAr: m['name_ar'] as String,
        nameEn: m['name_en'] as String,
        categoryId: m['category_id'] as int?,
        unit: Unit.fromCode(m['unit'] as String?) ?? Unit.piece,
        defaultPrice: m['default_price'] != null ? Money(m['default_price'] as int) : null,
        isSeed: (m['is_seed'] as int? ?? 0) == 1,
        createdAt: m['created_at'] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name_ar': nameAr,
        'name_en': nameEn,
        'category_id': categoryId,
        'unit': unit.code,
        'default_price': defaultPrice?.minor,
        'is_seed': isSeed ? 1 : 0,
        'created_at': createdAt,
      };
}

class StoreProductPrice {
  const StoreProductPrice({
    this.id,
    required this.storeId,
    required this.productId,
    required this.price,
    required this.unit,
    required this.source,
    required this.recordedAt,
    this.storeName,
  });

  final int? id;
  final int storeId;
  final int productId;
  final Money price;
  final Unit unit;
  final String source; // manual, invoice
  final String recordedAt;
  final String? storeName;

  factory StoreProductPrice.fromMap(Map<String, dynamic> m) => StoreProductPrice(
        id: m['id'] as int?,
        storeId: m['store_id'] as int,
        productId: m['product_id'] as int,
        price: Money(m['price'] as int),
        unit: Unit.fromCode(m['unit'] as String?) ?? Unit.piece,
        source: m['source'] as String,
        recordedAt: m['recorded_at'] as String,
        storeName: m['store_name'] as String?,
      );
}

class InventoryItem {
  const InventoryItem({
    this.id,
    this.productId,
    required this.name,
    this.categoryId,
    required this.quantity,
    required this.unit,
    this.purchasePrice,
    this.purchaseDate,
    this.expiryDate,
    this.lowThreshold,
    this.imagePath,
    this.notes,
  });

  final int? id;
  final int? productId;
  final String name;
  final int? categoryId;
  final double quantity;
  final Unit unit;
  final Money? purchasePrice;
  final String? purchaseDate;
  final String? expiryDate;
  final double? lowThreshold;
  final String? imagePath;
  final String? notes;

  bool get isLowStock => lowThreshold != null && quantity <= lowThreshold!;

  bool isExpiringSoon([DateTime? now]) {
    if (expiryDate == null || expiryDate!.isEmpty) return false;
    final exp = DateTime.tryParse(expiryDate!);
    if (exp == null) return false;
    final ref = now ?? DateTime.now();
    final diff = exp.difference(DateTime(ref.year, ref.month, ref.day)).inDays;
    return diff >= 0 && diff <= 5;
  }

  bool isExpired([DateTime? now]) {
    if (expiryDate == null || expiryDate!.isEmpty) return false;
    final exp = DateTime.tryParse(expiryDate!);
    if (exp == null) return false;
    final ref = now ?? DateTime.now();
    return exp.isBefore(DateTime(ref.year, ref.month, ref.day));
  }

  factory InventoryItem.fromMap(Map<String, dynamic> m) => InventoryItem(
        id: m['id'] as int?,
        productId: m['product_id'] as int?,
        name: m['name'] as String,
        categoryId: m['category_id'] as int?,
        quantity: (m['quantity'] as num).toDouble(),
        unit: Unit.fromCode(m['unit'] as String?) ?? Unit.piece,
        purchasePrice: m['purchase_price'] != null ? Money(m['purchase_price'] as int) : null,
        purchaseDate: m['purchase_date'] as String?,
        expiryDate: m['expiry_date'] as String?,
        lowThreshold: (m['low_threshold'] as num?)?.toDouble(),
        imagePath: m['image_path'] as String?,
        notes: m['notes'] as String?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'product_id': productId,
        'name': name,
        'category_id': categoryId,
        'quantity': quantity,
        'unit': unit.code,
        'purchase_price': purchasePrice?.minor,
        'purchase_date': purchaseDate,
        'expiry_date': expiryDate,
        'low_threshold': lowThreshold,
        'image_path': imagePath,
        'notes': notes,
      };
}

class RecipeIngredient {
  const RecipeIngredient({
    this.id,
    required this.recipeId,
    this.productId,
    required this.nameAr,
    required this.nameEn,
    required this.quantity,
    required this.unit,
    this.optional = false,
  });

  final int? id;
  final int recipeId;
  final int? productId;
  final String nameAr;
  final String nameEn;
  final double quantity;
  final Unit unit;
  final bool optional;

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;

  factory RecipeIngredient.fromMap(Map<String, dynamic> m) => RecipeIngredient(
        id: m['id'] as int?,
        recipeId: m['recipe_id'] as int,
        productId: m['product_id'] as int?,
        nameAr: m['name_ar'] as String,
        nameEn: m['name_en'] as String,
        quantity: (m['quantity'] as num).toDouble(),
        unit: Unit.fromCode(m['unit'] as String?) ?? Unit.piece,
        optional: (m['optional'] as int? ?? 0) == 1,
      );
}

class RecipeStep {
  const RecipeStep({
    this.id,
    required this.recipeId,
    required this.stepNo,
    required this.textAr,
    required this.textEn,
  });

  final int? id;
  final int recipeId;
  final int stepNo;
  final String textAr;
  final String textEn;

  String localizedText(String lang) => lang == 'ar' ? textAr : textEn;

  factory RecipeStep.fromMap(Map<String, dynamic> m) => RecipeStep(
        id: m['id'] as int?,
        recipeId: m['recipe_id'] as int,
        stepNo: m['step_no'] as int,
        textAr: m['text_ar'] as String,
        textEn: m['text_en'] as String,
      );
}

class Recipe {
  const Recipe({
    this.id,
    this.code,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    required this.category,
    required this.cuisine,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.difficulty,
    required this.servings,
    this.calories,
    this.tags,
    this.equipment,
    this.imageAsset,
    this.isSeed = false,
    this.isUser = false,
    this.isFavorite = false,
    this.ingredients = const [],
    this.steps = const [],
    this.estimatedCost = Money.zero,
  });

  final int? id;
  final String? code;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String category;
  final String cuisine; // egyptian_arab, western_world
  final int prepMinutes;
  final int cookMinutes;
  final String difficulty; // easy, medium, hard
  final int servings;
  final int? calories;
  final String? tags;
  final String? equipment;
  final String? imageAsset;
  final bool isSeed;
  final bool isUser;
  final bool isFavorite;
  final List<RecipeIngredient> ingredients;
  final List<RecipeStep> steps;
  final Money estimatedCost;

  String localizedName(String lang) => lang == 'ar' ? nameAr : nameEn;
  String? localizedDesc(String lang) => lang == 'ar' ? descriptionAr : descriptionEn;
  int get totalMinutes => prepMinutes + cookMinutes;

  factory Recipe.fromMap(Map<String, dynamic> m, {bool isFavorite = false}) => Recipe(
        id: m['id'] as int?,
        code: m['code'] as String?,
        nameAr: m['name_ar'] as String,
        nameEn: m['name_en'] as String,
        descriptionAr: m['description_ar'] as String?,
        descriptionEn: m['description_en'] as String?,
        category: m['category'] as String,
        cuisine: m['cuisine'] as String,
        prepMinutes: m['prep_minutes'] as int,
        cookMinutes: m['cook_minutes'] as int,
        difficulty: m['difficulty'] as String,
        servings: m['servings'] as int,
        calories: m['calories'] as int?,
        tags: m['tags'] as String?,
        equipment: m['equipment'] as String?,
        imageAsset: m['image_asset'] as String?,
        isSeed: (m['is_seed'] as int? ?? 0) == 1,
        isUser: (m['is_user'] as int? ?? 0) == 1,
        isFavorite: isFavorite,
      );
}

class MealPlan {
  const MealPlan({
    this.id,
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.servings,
    required this.createdAt,
    this.isActive = true,
  });

  final int? id;
  final String period;
  final String startDate;
  final String endDate;
  final int servings;
  final String createdAt;
  final bool isActive;

  factory MealPlan.fromMap(Map<String, dynamic> m) => MealPlan(
        id: m['id'] as int?,
        period: m['period'] as String,
        startDate: m['start_date'] as String,
        endDate: m['end_date'] as String,
        servings: m['servings'] as int,
        createdAt: m['created_at'] as String,
        isActive: (m['is_active'] as int? ?? 1) == 1,
      );
}

class MealPlanItem {
  const MealPlanItem({
    this.id,
    required this.planId,
    this.recipeId,
    this.customTitle,
    required this.day,
    required this.mealType,
    required this.servings,
    required this.estCost,
    this.reason,
    this.cooked = false,
    this.recipeNameAr,
    this.recipeNameEn,
  });

  final int? id;
  final int planId;
  final int? recipeId;
  final String? customTitle;
  final String day;
  final String mealType; // breakfast, lunch, dinner, snack
  final int servings;
  final Money estCost;
  final String? reason;
  final bool cooked;
  final String? recipeNameAr;
  final String? recipeNameEn;

  String displayTitle(String lang) {
    if (lang == 'ar' && recipeNameAr != null) return recipeNameAr!;
    if (lang != 'ar' && recipeNameEn != null) return recipeNameEn!;
    return customTitle ?? recipeNameAr ?? recipeNameEn ?? '-';
  }

  factory MealPlanItem.fromMap(Map<String, dynamic> m) => MealPlanItem(
        id: m['id'] as int?,
        planId: m['plan_id'] as int,
        recipeId: m['recipe_id'] as int?,
        customTitle: m['custom_title'] as String?,
        day: m['day'] as String,
        mealType: m['meal_type'] as String,
        servings: m['servings'] as int,
        estCost: Money(m['est_cost'] as int? ?? 0),
        reason: m['reason'] as String?,
        cooked: (m['cooked'] as int? ?? 0) == 1,
        recipeNameAr: m['recipe_name_ar'] as String?,
        recipeNameEn: m['recipe_name_en'] as String?,
      );
}

class ShoppingList {
  const ShoppingList({
    this.id,
    this.planId,
    required this.title,
    required this.createdAt,
    this.isActive = true,
  });

  final int? id;
  final int? planId;
  final String title;
  final String createdAt;
  final bool isActive;

  factory ShoppingList.fromMap(Map<String, dynamic> m) => ShoppingList(
        id: m['id'] as int?,
        planId: m['plan_id'] as int?,
        title: m['title'] as String,
        createdAt: m['created_at'] as String,
        isActive: (m['is_active'] as int? ?? 1) == 1,
      );
}

class ShoppingListItem {
  const ShoppingListItem({
    this.id,
    required this.listId,
    this.productId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.estPrice,
    this.suggestedStoreId,
    this.suggestedStoreName,
    this.isBought = false,
    this.isManual = false,
  });

  final int? id;
  final int listId;
  final int? productId;
  final String name;
  final double quantity;
  final Unit unit;
  final Money estPrice;
  final int? suggestedStoreId;
  final String? suggestedStoreName;
  final bool isBought;
  final bool isManual;

  factory ShoppingListItem.fromMap(Map<String, dynamic> m) => ShoppingListItem(
        id: m['id'] as int?,
        listId: m['list_id'] as int,
        productId: m['product_id'] as int?,
        name: m['name'] as String,
        quantity: (m['quantity'] as num).toDouble(),
        unit: Unit.fromCode(m['unit'] as String?) ?? Unit.piece,
        estPrice: Money(m['est_price'] as int? ?? 0),
        suggestedStoreId: m['suggested_store_id'] as int?,
        suggestedStoreName: m['suggested_store_name'] as String?,
        isBought: (m['is_bought'] as int? ?? 0) == 1,
        isManual: (m['is_manual'] as int? ?? 0) == 1,
      );
}

class AppNotification {
  const AppNotification({
    this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
  });

  final int? id;
  final String type;
  final String title;
  final String body;
  final String createdAt;
  final bool isRead;

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as int?,
        type: m['type'] as String,
        title: m['title'] as String,
        body: m['body'] as String,
        createdAt: m['created_at'] as String,
        isRead: (m['is_read'] as int? ?? 0) == 1,
      );
}
