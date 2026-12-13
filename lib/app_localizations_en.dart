// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TAWFEERI | توفيري';

  @override
  String get appShortName => 'TAWFEERI';

  @override
  String get appTagline => 'Plan Better. Eat Smarter. Save More.';

  @override
  String get poweredBy => 'Built by ZERODEV';

  @override
  String get navHome => 'Home';

  @override
  String get navMeals => 'Meals';

  @override
  String get navShopping => 'Shopping';

  @override
  String get navInventory => 'Inventory';

  @override
  String get navAccount => 'Account';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get getStarted => 'Get Started';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get add => 'Add';

  @override
  String get confirm => 'Confirm';

  @override
  String get close => 'Close';

  @override
  String get search => 'Search';

  @override
  String get filter => 'Filter';

  @override
  String get all => 'All';

  @override
  String get none => 'None';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get optional => 'Optional';

  @override
  String get requiredField => 'This field is required';

  @override
  String get invalidNumber => 'Enter a valid number';

  @override
  String get noDataYet => 'No data yet';

  @override
  String get errorGeneric => 'Something went wrong, please try again';

  @override
  String get savedSuccess => 'Saved successfully';

  @override
  String get deletedSuccess => 'Deleted successfully';

  @override
  String get onboardingTitle1 => 'Organize Your Food Budget';

  @override
  String get onboardingDesc1 =>
      'Set daily, weekly, or monthly budgets and track your spending accurately, 100% offline.';

  @override
  String get onboardingTitle2 => 'Plan Family Meals';

  @override
  String get onboardingDesc2 =>
      'Get smart local meal suggestions tailored to your budget, household size, and home inventory.';

  @override
  String get onboardingTitle3 => 'Buy Only What You Need';

  @override
  String get onboardingDesc3 =>
      'Automatic shopping lists deduct what you already have at home and compare local store prices.';

  @override
  String get homeGreeting => 'Welcome to TAWFEERI';

  @override
  String get homeSubtitle => 'Your food budget & meals overview';

  @override
  String get currentBudget => 'Current Budget';

  @override
  String get spentSoFar => 'Spent So Far';

  @override
  String get remainingBudget => 'Remaining';

  @override
  String get householdCount => 'Household';

  @override
  String get nextMeal => 'Next Meal';

  @override
  String get todayMeals => 'Today\'s Meals';

  @override
  String get inventoryStatus => 'Home Inventory';

  @override
  String get shoppingListSummary => 'Shopping List';

  @override
  String get productAlerts => 'Product Alerts';

  @override
  String get quickAddExpense => 'Add Expense';

  @override
  String get quickGeneratePlan => 'Generate Plan';

  @override
  String get whatCanICook => 'What can I cook today?';

  @override
  String get expensesChart => 'Expenses Chart';

  @override
  String get noBudgetSet => 'No active budget set';

  @override
  String get setBudgetNow => 'Set Budget';

  @override
  String get budgetExceededAlert => 'Budget exceeded!';

  @override
  String get budgetNearAlert => 'Approaching budget limit';

  @override
  String itemsCount(int count) {
    return '$count items';
  }

  @override
  String servingsCount(int count) {
    return '$count servings';
  }

  @override
  String membersCount(int count) {
    return '$count members';
  }

  @override
  String get householdTitle => 'Household Management';

  @override
  String get addMember => 'Add Member';

  @override
  String get editMember => 'Edit Member';

  @override
  String get memberName => 'Name';

  @override
  String get ageGroup => 'Age Group';

  @override
  String get ageChild => 'Child';

  @override
  String get ageTeen => 'Teen';

  @override
  String get ageAdult => 'Adult';

  @override
  String get ageSenior => 'Senior';

  @override
  String get portionFactor => 'Portion Factor';

  @override
  String get allergies => 'Food Allergies';

  @override
  String get foodPreferences => 'Food Preferences';

  @override
  String get prefLike => 'Likes';

  @override
  String get prefDislike => 'Dislikes';

  @override
  String get prefAllergy => 'Allergy';

  @override
  String get budgetTitle => 'Budget & Expenses';

  @override
  String get periodDaily => 'Daily';

  @override
  String get periodWeekly => 'Weekly';

  @override
  String get periodMonthly => 'Monthly';

  @override
  String get budgetAmount => 'Budget Amount';

  @override
  String get avgDailySpend => 'Avg Daily Spend';

  @override
  String get weeklySpend => 'Weekly Spend';

  @override
  String get budgetHistory => 'Budget History';

  @override
  String get addExpense => 'Add Expense';

  @override
  String get editExpense => 'Edit Expense';

  @override
  String get expenseAmount => 'Amount';

  @override
  String get expenseNote => 'Note';

  @override
  String get expenseCategory => 'Category';

  @override
  String get expenseDate => 'Date';

  @override
  String get paymentMethod => 'Payment Method';

  @override
  String get cash => 'Cash';

  @override
  String get card => 'Card';

  @override
  String get wallet => 'Mobile Wallet';

  @override
  String get analyticsTitle => 'Expense Analytics';

  @override
  String get plannedVsActual => 'Planned vs Actual';

  @override
  String get topPurchased => 'Top Purchased';

  @override
  String get avgMealCost => 'Avg Meal Cost';

  @override
  String get mealPlannerTitle => 'Meal Planner';

  @override
  String get generatePlan => 'Auto-Generate Plan';

  @override
  String get addMealManual => 'Add Meal Manually';

  @override
  String get replaceMeal => 'Replace Meal';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get estCost => 'Est. Cost';

  @override
  String get estPriceEditable => 'Estimated price — editable';

  @override
  String get markCooked => 'Mark Cooked & Deduct Ingredients';

  @override
  String get cookedDone => 'Cooked';

  @override
  String get whySuggested => 'Why Suggested';

  @override
  String get planHistory => 'Past Plans';

  @override
  String get noMealPlanYet =>
      'No active meal plan. Tap Generate Plan to start.';

  @override
  String get inventoryTitle => 'Home Inventory';

  @override
  String get addInventoryItem => 'Add Inventory Item';

  @override
  String get editInventoryItem => 'Edit Item';

  @override
  String get productName => 'Product Name';

  @override
  String get category => 'Category';

  @override
  String get quantity => 'Quantity';

  @override
  String get unit => 'Unit';

  @override
  String get purchasePrice => 'Purchase Price';

  @override
  String get purchaseDate => 'Purchase Date';

  @override
  String get expiryDate => 'Expiry Date';

  @override
  String get lowThreshold => 'Low Stock Threshold';

  @override
  String get notes => 'Notes';

  @override
  String get expiringSoon => 'Expiring Soon';

  @override
  String get expired => 'Expired';

  @override
  String get lowStock => 'Low Stock';

  @override
  String get unitKg => 'kg';

  @override
  String get unitG => 'g';

  @override
  String get unitL => 'L';

  @override
  String get unitMl => 'mL';

  @override
  String get unitPiece => 'piece';

  @override
  String get unitPack => 'pack';

  @override
  String get unitBag => 'bag';

  @override
  String get storesTitle => 'Stores & Prices';

  @override
  String get addStore => 'Add Store';

  @override
  String get editStore => 'Edit Store';

  @override
  String get storeName => 'Store Name';

  @override
  String get storeType => 'Store Type';

  @override
  String get storeAddress => 'Address';

  @override
  String get storeArea => 'Area';

  @override
  String get storePhone => 'Phone';

  @override
  String get delivers => 'Offers Delivery';

  @override
  String get deliveryFee => 'Estimated Delivery Fee';

  @override
  String get openingHours => 'Opening Hours';

  @override
  String get favoriteStore => 'Favorite Store';

  @override
  String get storeSupermarket => 'Supermarket';

  @override
  String get storeGrocery => 'Grocery';

  @override
  String get storeProduce => 'Produce';

  @override
  String get storeButcher => 'Butcher';

  @override
  String get storePoultry => 'Poultry';

  @override
  String get storeFish => 'Fish Market';

  @override
  String get storeBakery => 'Bakery';

  @override
  String get comparePrices => 'Compare Prices';

  @override
  String get recordStorePrice => 'Record Store Price';

  @override
  String get priceSourceManual => 'Manual';

  @override
  String get priceSourceInvoice => 'Invoice';

  @override
  String get priceSourceEstimated => 'Estimated';

  @override
  String get productsTitle => 'Products & Prices';

  @override
  String get addProduct => 'Add New Product';

  @override
  String get nameAr => 'Arabic Name';

  @override
  String get nameEn => 'English Name';

  @override
  String get defaultEstPrice => 'Default Estimated Price';

  @override
  String get recipesTitle => 'Recipe Library';

  @override
  String get recipeDetail => 'Recipe Details';

  @override
  String get addRecipe => 'Add Recipe';

  @override
  String get editRecipe => 'Edit Recipe';

  @override
  String get cuisineAll => 'All';

  @override
  String get cuisineEgyptian => 'Egyptian & Arab';

  @override
  String get cuisineWestern => 'Western & World';

  @override
  String get difficultyEasy => 'Easy';

  @override
  String get difficultyMedium => 'Medium';

  @override
  String get difficultyHard => 'Hard';

  @override
  String get prepTime => 'Prep';

  @override
  String get cookTime => 'Cook';

  @override
  String get minutesShort => 'm';

  @override
  String get ingredients => 'Ingredients';

  @override
  String get steps => 'Preparation Steps';

  @override
  String get favorites => 'Favorites';

  @override
  String get searchRecipesHint => 'Search by recipe or ingredient...';

  @override
  String get smartCookTitle => 'What can I cook today?';

  @override
  String get smartCookSubtitle =>
      'Select available ingredients or use your home inventory';

  @override
  String get useHomeInventory => 'Use Home Inventory';

  @override
  String get availableIngredients => 'Available Ingredients';

  @override
  String get missingIngredients => 'Missing Ingredients';

  @override
  String get extraCost => 'Extra Cost';

  @override
  String get shoppingTitle => 'Shopping List';

  @override
  String get generateFromPlan => 'Generate from Meal Plan';

  @override
  String get addManualItem => 'Add Item Manually';

  @override
  String get suggestedStore => 'Suggested Store';

  @override
  String get shareList => 'Share List';

  @override
  String get bought => 'Bought';

  @override
  String get toBuy => 'To Buy';

  @override
  String get confirmPurchase => 'Record as Expense';

  @override
  String get invoiceScannerTitle => 'Invoice Scanner';

  @override
  String get pickFromCamera => 'Take Photo';

  @override
  String get pickFromGallery => 'Pick from Gallery';

  @override
  String get manualEntry => 'Manual Entry';

  @override
  String get ocrExtracting => 'Reading invoice locally...';

  @override
  String get ocrFallbackMsg =>
      'Could not extract clear text. You can enter items manually.';

  @override
  String get invoiceTotal => 'Invoice Total';

  @override
  String get updateStorePrices => 'Update product prices for selected store';

  @override
  String get saveInvoiceExpense => 'Save Invoice & Expense';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notifMealPlan => 'Meal Planning Reminder';

  @override
  String get notifExpiry => 'Expiry Alerts';

  @override
  String get notifLowStock => 'Low Stock Alerts';

  @override
  String get notifBudget => 'Budget Alerts';

  @override
  String get notifShopping => 'Shopping Reminder';

  @override
  String get markAllRead => 'Mark All Read';

  @override
  String get backupTitle => 'Backup & Restore';

  @override
  String get exportJson => 'Export Backup (JSON)';

  @override
  String get importJson => 'Restore Backup (JSON)';

  @override
  String get exportCsv => 'Export Expenses (CSV)';

  @override
  String get restoreConfirmTitle => 'Confirm Restore';

  @override
  String get restoreConfirmBody =>
      'Current data will be replaced with the backup data. Continue?';

  @override
  String get backupSuccess => 'Backup exported successfully';

  @override
  String get restoreSuccess => 'Data restored successfully';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get themeMode => 'Theme';

  @override
  String get themeSystem => 'System Default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get currency => 'Currency';

  @override
  String get currencyEgp => 'Egyptian Pound (EGP)';

  @override
  String get aboutTitle => 'About & Developer';

  @override
  String get aboutDescription =>
      'Your smart offline assistant for managing food budgets, planning meals, tracking home inventory, and optimizing grocery shopping.';

  @override
  String get developerLabel => 'Developer';

  @override
  String get developerName => 'Ammar ZERODEV';

  @override
  String get websiteLabel => 'Website';

  @override
  String get websiteUrl => 'https://zerodev.site';

  @override
  String get versionLabel => 'Version';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicyBody =>
      'TAWFEERI stores all your data locally on your device in an SQLite database. No data is ever sent to external servers, cloud services, or analytics.';

  @override
  String get licenses => 'Open Source Licenses';

  @override
  String get offlineBadge => '100% Offline First';

  @override
  String get egpShort => 'EGP';
}
