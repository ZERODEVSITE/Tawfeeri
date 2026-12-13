// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppL10nAr extends AppL10n {
  AppL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'توفيري | TAWFEERI';

  @override
  String get appShortName => 'توفيري';

  @override
  String get appTagline => 'نظّم أكلك، وفّر ميزانيتك';

  @override
  String get poweredBy => 'تطوير ZERODEV';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navMeals => 'الوجبات';

  @override
  String get navShopping => 'المشتريات';

  @override
  String get navInventory => 'المخزون';

  @override
  String get navAccount => 'حسابي';

  @override
  String get skip => 'تخطي';

  @override
  String get next => 'التالي';

  @override
  String get back => 'رجوع';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get add => 'إضافة';

  @override
  String get confirm => 'تأكيد';

  @override
  String get close => 'إغلاق';

  @override
  String get search => 'بحث';

  @override
  String get filter => 'تصفية';

  @override
  String get all => 'الكل';

  @override
  String get none => 'لا يوجد';

  @override
  String get yes => 'نعم';

  @override
  String get no => 'لا';

  @override
  String get optional => 'اختياري';

  @override
  String get requiredField => 'هذا الحقل مطلوب';

  @override
  String get invalidNumber => 'أدخل رقماً صحيحاً';

  @override
  String get noDataYet => 'لا توجد بيانات بعد';

  @override
  String get errorGeneric => 'حدث خطأ غير متوقع، يرجى المحاولة مرة أخرى';

  @override
  String get savedSuccess => 'تم الحفظ بنجاح';

  @override
  String get deletedSuccess => 'تم الحذف بنجاح';

  @override
  String get onboardingTitle1 => 'نظّم ميزانية الطعام';

  @override
  String get onboardingDesc1 =>
      'حدد ميزانيتك اليومية أو الأسبوعية أو الشهرية، وتابع مصروفاتك بدقة دون اتصال بالإنترنت.';

  @override
  String get onboardingTitle2 => 'خطط وجبات أسرتك';

  @override
  String get onboardingDesc2 =>
      'احصل على اقتراحات وجبات ذكية تناسب ميزانيتك وعدد أفراد أسرتك والمكونات المتوفرة في منزلك.';

  @override
  String get onboardingTitle3 => 'اشترِ ما تحتاجه فقط';

  @override
  String get onboardingDesc3 =>
      'قوائم مشتريات تلقائية تخصم مخزون المنزل وتقارن الأسعار بين المحلات القريبة منك.';

  @override
  String get homeGreeting => 'أهلاً بك في توفيري';

  @override
  String get homeSubtitle => 'ملخص ميزانيتك ووجباتك اليوم';

  @override
  String get currentBudget => 'الميزانية الحالية';

  @override
  String get spentSoFar => 'المصروف حتى الآن';

  @override
  String get remainingBudget => 'المتبقي';

  @override
  String get householdCount => 'أفراد الأسرة';

  @override
  String get nextMeal => 'الوجبة القادمة';

  @override
  String get todayMeals => 'جدول وجبات اليوم';

  @override
  String get inventoryStatus => 'حالة مخزون المنزل';

  @override
  String get shoppingListSummary => 'قائمة المشتريات';

  @override
  String get productAlerts => 'تنبيهات المنتجات';

  @override
  String get quickAddExpense => 'إضافة مصروف';

  @override
  String get quickGeneratePlan => 'توليد خطة وجبات';

  @override
  String get whatCanICook => 'ماذا يمكنني أن أطبخ اليوم؟';

  @override
  String get expensesChart => 'رسم بياني للمصروفات';

  @override
  String get noBudgetSet => 'لم يتم تحديد ميزانية نشطة';

  @override
  String get setBudgetNow => 'تحديد الميزانية';

  @override
  String get budgetExceededAlert => 'تم تجاوز الميزانية المحددة!';

  @override
  String get budgetNearAlert => 'اقتربت من استهلاك الميزانية';

  @override
  String itemsCount(int count) {
    return '$count عنصر';
  }

  @override
  String servingsCount(int count) {
    return '$count حصص';
  }

  @override
  String membersCount(int count) {
    return '$count أفراد';
  }

  @override
  String get householdTitle => 'إدارة أفراد الأسرة';

  @override
  String get addMember => 'إضافة فرد';

  @override
  String get editMember => 'تعديل بيانات الفرد';

  @override
  String get memberName => 'الاسم';

  @override
  String get ageGroup => 'الفئة العمرية';

  @override
  String get ageChild => 'طفل';

  @override
  String get ageTeen => 'مراهق';

  @override
  String get ageAdult => 'بالغ';

  @override
  String get ageSenior => 'كبير سن';

  @override
  String get portionFactor => 'معامل الحصة';

  @override
  String get allergies => 'الحساسية الغذائية';

  @override
  String get foodPreferences => 'التفضيلات الغذائية';

  @override
  String get prefLike => 'يفضل';

  @override
  String get prefDislike => 'لا يفضل';

  @override
  String get prefAllergy => 'حساسية';

  @override
  String get budgetTitle => 'إدارة الميزانية والمصروفات';

  @override
  String get periodDaily => 'يومية';

  @override
  String get periodWeekly => 'أسبوعية';

  @override
  String get periodMonthly => 'شهرية';

  @override
  String get budgetAmount => 'قيمة الميزانية';

  @override
  String get avgDailySpend => 'متوسط المصروف اليومي';

  @override
  String get weeklySpend => 'المصروف الأسبوعي';

  @override
  String get budgetHistory => 'سجل الميزانيات';

  @override
  String get addExpense => 'تسجيل مصروف';

  @override
  String get editExpense => 'تعديل مصروف';

  @override
  String get expenseAmount => 'المبلغ';

  @override
  String get expenseNote => 'ملاحظة';

  @override
  String get expenseCategory => 'التصنيف';

  @override
  String get expenseDate => 'التاريخ';

  @override
  String get paymentMethod => 'طريقة الدفع';

  @override
  String get cash => 'نقدي';

  @override
  String get card => 'بطاقة';

  @override
  String get wallet => 'محفظة إلكترونية';

  @override
  String get analyticsTitle => 'تحليلات المصروفات';

  @override
  String get plannedVsActual => 'المخطط مقابل الفعلي';

  @override
  String get topPurchased => 'أكثر المنتجات شراءً';

  @override
  String get avgMealCost => 'متوسط تكلفة الوجبة';

  @override
  String get mealPlannerTitle => 'مخطط الوجبات';

  @override
  String get generatePlan => 'توليد خطة تلقائية';

  @override
  String get addMealManual => 'إضافة وجبة يدوياً';

  @override
  String get replaceMeal => 'استبدال الوجبة';

  @override
  String get mealBreakfast => 'الإفطار';

  @override
  String get mealLunch => 'الغداء';

  @override
  String get mealDinner => 'العشاء';

  @override
  String get mealSnack => 'وجبة خفيفة';

  @override
  String get estCost => 'التكلفة التقديرية';

  @override
  String get estPriceEditable => 'سعر تقديري — قابل للتعديل';

  @override
  String get markCooked => 'تأكيد الطهي وخصم المكونات';

  @override
  String get cookedDone => 'تم الطهي';

  @override
  String get whySuggested => 'سبب الاقتراح';

  @override
  String get planHistory => 'الخطط السابقة';

  @override
  String get noMealPlanYet => 'لا توجد خطة وجبات نشطة. اضغط توليد خطة للبدء.';

  @override
  String get inventoryTitle => 'مخزون المنزل';

  @override
  String get addInventoryItem => 'إضافة منتج للمخزون';

  @override
  String get editInventoryItem => 'تعديل منتج';

  @override
  String get productName => 'اسم المنتج';

  @override
  String get category => 'التصنيف';

  @override
  String get quantity => 'الكمية';

  @override
  String get unit => 'الوحدة';

  @override
  String get purchasePrice => 'سعر الشراء';

  @override
  String get purchaseDate => 'تاريخ الشراء';

  @override
  String get expiryDate => 'تاريخ انتهاء الصلاحية';

  @override
  String get lowThreshold => 'حد التنبيه بانخفاض الكمية';

  @override
  String get notes => 'ملاحظات';

  @override
  String get expiringSoon => 'قرب انتهاء الصلاحية';

  @override
  String get expired => 'منتهي الصلاحية';

  @override
  String get lowStock => 'كمية منخفضة';

  @override
  String get unitKg => 'كيلوجرام';

  @override
  String get unitG => 'جرام';

  @override
  String get unitL => 'لتر';

  @override
  String get unitMl => 'ملليلتر';

  @override
  String get unitPiece => 'قطعة';

  @override
  String get unitPack => 'عبوة';

  @override
  String get unitBag => 'كيس';

  @override
  String get storesTitle => 'المحلات والأسعار';

  @override
  String get addStore => 'إضافة محل';

  @override
  String get editStore => 'تعديل بيانات المحل';

  @override
  String get storeName => 'اسم المحل';

  @override
  String get storeType => 'نوع المحل';

  @override
  String get storeAddress => 'العنوان';

  @override
  String get storeArea => 'المنطقة';

  @override
  String get storePhone => 'رقم الهاتف';

  @override
  String get delivers => 'يوفر توصيل';

  @override
  String get deliveryFee => 'رسوم التوصيل التقديرية';

  @override
  String get openingHours => 'مواعيد العمل';

  @override
  String get favoriteStore => 'محل مفضل';

  @override
  String get storeSupermarket => 'سوبر ماركت';

  @override
  String get storeGrocery => 'بقالة';

  @override
  String get storeProduce => 'خضار وفاكهة';

  @override
  String get storeButcher => 'جزارة';

  @override
  String get storePoultry => 'دواجن';

  @override
  String get storeFish => 'أسماك';

  @override
  String get storeBakery => 'مخبز';

  @override
  String get comparePrices => 'مقارنة الأسعار';

  @override
  String get recordStorePrice => 'تسجيل سعر في محل';

  @override
  String get priceSourceManual => 'مدخل يدوياً';

  @override
  String get priceSourceInvoice => 'من فاتورة';

  @override
  String get priceSourceEstimated => 'تقديري';

  @override
  String get productsTitle => 'دليل المنتجات والأسعار';

  @override
  String get addProduct => 'إضافة منتج جديد';

  @override
  String get nameAr => 'الاسم بالعربية';

  @override
  String get nameEn => 'الاسم بالإنجليزية';

  @override
  String get defaultEstPrice => 'السعر التقديري الافتراضي';

  @override
  String get recipesTitle => 'مكتبة الوصفات';

  @override
  String get recipeDetail => 'تفاصيل الوصفة';

  @override
  String get addRecipe => 'إضافة وصفة';

  @override
  String get editRecipe => 'تعديل وصفة';

  @override
  String get cuisineAll => 'الكل';

  @override
  String get cuisineEgyptian => 'مصرية وعربية';

  @override
  String get cuisineWestern => 'غربية وعالمية';

  @override
  String get difficultyEasy => 'سهل';

  @override
  String get difficultyMedium => 'متوسط';

  @override
  String get difficultyHard => 'صعب';

  @override
  String get prepTime => 'التحضير';

  @override
  String get cookTime => 'الطهي';

  @override
  String get minutesShort => 'د';

  @override
  String get ingredients => 'المكونات';

  @override
  String get steps => 'خطوات التحضير';

  @override
  String get favorites => 'المفضلة';

  @override
  String get searchRecipesHint => 'ابحث باسم الوصفة أو المكون...';

  @override
  String get smartCookTitle => 'ماذا يمكنني أن أطبخ اليوم؟';

  @override
  String get smartCookSubtitle =>
      'اختر المكونات المتوفرة لديك أو اعتمد على مخزون المنزل';

  @override
  String get useHomeInventory => 'استخدام مخزون المنزل';

  @override
  String get availableIngredients => 'المكونات المتوفرة';

  @override
  String get missingIngredients => 'المكونات الناقصة';

  @override
  String get extraCost => 'التكلفة الإضافية';

  @override
  String get shoppingTitle => 'قائمة المشتريات';

  @override
  String get generateFromPlan => 'توليد من خطة الوجبات';

  @override
  String get addManualItem => 'إضافة منتج يدوياً';

  @override
  String get suggestedStore => 'المحل المقترح';

  @override
  String get shareList => 'مشاركة القائمة';

  @override
  String get bought => 'تم الشراء';

  @override
  String get toBuy => 'مطلوب شراؤه';

  @override
  String get confirmPurchase => 'تسجيل كمصروف';

  @override
  String get invoiceScannerTitle => 'ماسح الفواتير';

  @override
  String get pickFromCamera => 'التقاط بالكاميرا';

  @override
  String get pickFromGallery => 'اختيار من المعرض';

  @override
  String get manualEntry => 'إدخال يدوي';

  @override
  String get ocrExtracting => 'جاري قراءة الفاتورة محلياً...';

  @override
  String get ocrFallbackMsg =>
      'لم يتم التعرف على نص واضح، يمكنك إدخال البيانات يدوياً.';

  @override
  String get invoiceTotal => 'إجمالي الفاتورة';

  @override
  String get updateStorePrices => 'تحديث أسعار المنتجات في المحل المختار';

  @override
  String get saveInvoiceExpense => 'حفظ الفاتورة والمصروف';

  @override
  String get notificationsTitle => 'التنبيهات والإشعارات';

  @override
  String get notifMealPlan => 'تذكير تخطيط الوجبات';

  @override
  String get notifExpiry => 'تنبيه قرب انتهاء الصلاحية';

  @override
  String get notifLowStock => 'تنبيه انخفاض المخزون';

  @override
  String get notifBudget => 'تنبيهات الميزانية';

  @override
  String get notifShopping => 'تذكير التسوق';

  @override
  String get markAllRead => 'تحديد الكل كمقروء';

  @override
  String get backupTitle => 'النسخ الاحتياطي والاستعادة';

  @override
  String get exportJson => 'تصدير نسخة احتياطية (JSON)';

  @override
  String get importJson => 'استعادة نسخة احتياطية (JSON)';

  @override
  String get exportCsv => 'تصدير المصروفات (CSV)';

  @override
  String get restoreConfirmTitle => 'تأكيد الاستعادة';

  @override
  String get restoreConfirmBody =>
      'سيتم استبدال البيانات الحالية ببيانات النسخة الاحتياطية. هل تريد المتابعة؟';

  @override
  String get backupSuccess => 'تم إنشاء النسخة الاحتياطية بنجاح';

  @override
  String get restoreSuccess => 'تمت استعادة البيانات بنجاح';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get themeMode => 'المظهر';

  @override
  String get themeSystem => 'تلقائي (حسب النظام)';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get currency => 'العملة';

  @override
  String get currencyEgp => 'جنيه مصري (EGP)';

  @override
  String get aboutTitle => 'عن التطبيق والمطور';

  @override
  String get aboutDescription =>
      'مساعدك الذكي لتنظيم ميزانية الطعام، وتخطيط الوجبات، وإدارة مخزون المنزل، وتوفير المشتريات — يعمل بالكامل دون اتصال بالإنترنت.';

  @override
  String get developerLabel => 'المطور';

  @override
  String get developerName => 'Ammar ZERODEV';

  @override
  String get websiteLabel => 'الموقع الإلكتروني';

  @override
  String get websiteUrl => 'https://zerodev.site';

  @override
  String get versionLabel => 'الإصدار';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get privacyPolicyBody =>
      'يحفظ تطبيق توفيري جميع بياناتك محلياً على جهازك فقط داخل قاعدة بيانات SQLite. لا يقوم التطبيق بإرسال أي بيانات إلى خوادم خارجية أو استخدام خدمات سحابية أو تحليلات.';

  @override
  String get licenses => 'التراخيص مفتوحة المصدر';

  @override
  String get offlineBadge => 'يعمل 100% بدون إنترنت';

  @override
  String get egpShort => 'ج.م';
}
