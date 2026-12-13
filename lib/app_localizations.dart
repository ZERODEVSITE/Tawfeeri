import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'توفيري | TAWFEERI'**
  String get appTitle;

  /// No description provided for @appShortName.
  ///
  /// In ar, this message translates to:
  /// **'توفيري'**
  String get appShortName;

  /// No description provided for @appTagline.
  ///
  /// In ar, this message translates to:
  /// **'نظّم أكلك، وفّر ميزانيتك'**
  String get appTagline;

  /// No description provided for @poweredBy.
  ///
  /// In ar, this message translates to:
  /// **'تطوير ZERODEV'**
  String get poweredBy;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navMeals.
  ///
  /// In ar, this message translates to:
  /// **'الوجبات'**
  String get navMeals;

  /// No description provided for @navShopping.
  ///
  /// In ar, this message translates to:
  /// **'المشتريات'**
  String get navShopping;

  /// No description provided for @navInventory.
  ///
  /// In ar, this message translates to:
  /// **'المخزون'**
  String get navInventory;

  /// No description provided for @navAccount.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get navAccount;

  /// No description provided for @skip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get next;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @getStarted.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الآن'**
  String get getStarted;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @add.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get add;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @search.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get search;

  /// No description provided for @filter.
  ///
  /// In ar, this message translates to:
  /// **'تصفية'**
  String get filter;

  /// No description provided for @all.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get all;

  /// No description provided for @none.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد'**
  String get none;

  /// No description provided for @yes.
  ///
  /// In ar, this message translates to:
  /// **'نعم'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In ar, this message translates to:
  /// **'لا'**
  String get no;

  /// No description provided for @optional.
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get optional;

  /// No description provided for @requiredField.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get requiredField;

  /// No description provided for @invalidNumber.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقماً صحيحاً'**
  String get invalidNumber;

  /// No description provided for @noDataYet.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات بعد'**
  String get noDataYet;

  /// No description provided for @errorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ غير متوقع، يرجى المحاولة مرة أخرى'**
  String get errorGeneric;

  /// No description provided for @savedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ بنجاح'**
  String get savedSuccess;

  /// No description provided for @deletedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم الحذف بنجاح'**
  String get deletedSuccess;

  /// No description provided for @onboardingTitle1.
  ///
  /// In ar, this message translates to:
  /// **'نظّم ميزانية الطعام'**
  String get onboardingTitle1;

  /// No description provided for @onboardingDesc1.
  ///
  /// In ar, this message translates to:
  /// **'حدد ميزانيتك اليومية أو الأسبوعية أو الشهرية، وتابع مصروفاتك بدقة دون اتصال بالإنترنت.'**
  String get onboardingDesc1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In ar, this message translates to:
  /// **'خطط وجبات أسرتك'**
  String get onboardingTitle2;

  /// No description provided for @onboardingDesc2.
  ///
  /// In ar, this message translates to:
  /// **'احصل على اقتراحات وجبات ذكية تناسب ميزانيتك وعدد أفراد أسرتك والمكونات المتوفرة في منزلك.'**
  String get onboardingDesc2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In ar, this message translates to:
  /// **'اشترِ ما تحتاجه فقط'**
  String get onboardingTitle3;

  /// No description provided for @onboardingDesc3.
  ///
  /// In ar, this message translates to:
  /// **'قوائم مشتريات تلقائية تخصم مخزون المنزل وتقارن الأسعار بين المحلات القريبة منك.'**
  String get onboardingDesc3;

  /// No description provided for @homeGreeting.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بك في توفيري'**
  String get homeGreeting;

  /// No description provided for @homeSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'ملخص ميزانيتك ووجباتك اليوم'**
  String get homeSubtitle;

  /// No description provided for @currentBudget.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية الحالية'**
  String get currentBudget;

  /// No description provided for @spentSoFar.
  ///
  /// In ar, this message translates to:
  /// **'المصروف حتى الآن'**
  String get spentSoFar;

  /// No description provided for @remainingBudget.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get remainingBudget;

  /// No description provided for @householdCount.
  ///
  /// In ar, this message translates to:
  /// **'أفراد الأسرة'**
  String get householdCount;

  /// No description provided for @nextMeal.
  ///
  /// In ar, this message translates to:
  /// **'الوجبة القادمة'**
  String get nextMeal;

  /// No description provided for @todayMeals.
  ///
  /// In ar, this message translates to:
  /// **'جدول وجبات اليوم'**
  String get todayMeals;

  /// No description provided for @inventoryStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة مخزون المنزل'**
  String get inventoryStatus;

  /// No description provided for @shoppingListSummary.
  ///
  /// In ar, this message translates to:
  /// **'قائمة المشتريات'**
  String get shoppingListSummary;

  /// No description provided for @productAlerts.
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات المنتجات'**
  String get productAlerts;

  /// No description provided for @quickAddExpense.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مصروف'**
  String get quickAddExpense;

  /// No description provided for @quickGeneratePlan.
  ///
  /// In ar, this message translates to:
  /// **'توليد خطة وجبات'**
  String get quickGeneratePlan;

  /// No description provided for @whatCanICook.
  ///
  /// In ar, this message translates to:
  /// **'ماذا يمكنني أن أطبخ اليوم؟'**
  String get whatCanICook;

  /// No description provided for @expensesChart.
  ///
  /// In ar, this message translates to:
  /// **'رسم بياني للمصروفات'**
  String get expensesChart;

  /// No description provided for @noBudgetSet.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم تحديد ميزانية نشطة'**
  String get noBudgetSet;

  /// No description provided for @setBudgetNow.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الميزانية'**
  String get setBudgetNow;

  /// No description provided for @budgetExceededAlert.
  ///
  /// In ar, this message translates to:
  /// **'تم تجاوز الميزانية المحددة!'**
  String get budgetExceededAlert;

  /// No description provided for @budgetNearAlert.
  ///
  /// In ar, this message translates to:
  /// **'اقتربت من استهلاك الميزانية'**
  String get budgetNearAlert;

  /// No description provided for @itemsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} عنصر'**
  String itemsCount(int count);

  /// No description provided for @servingsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} حصص'**
  String servingsCount(int count);

  /// No description provided for @membersCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} أفراد'**
  String membersCount(int count);

  /// No description provided for @householdTitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة أفراد الأسرة'**
  String get householdTitle;

  /// No description provided for @addMember.
  ///
  /// In ar, this message translates to:
  /// **'إضافة فرد'**
  String get addMember;

  /// No description provided for @editMember.
  ///
  /// In ar, this message translates to:
  /// **'تعديل بيانات الفرد'**
  String get editMember;

  /// No description provided for @memberName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get memberName;

  /// No description provided for @ageGroup.
  ///
  /// In ar, this message translates to:
  /// **'الفئة العمرية'**
  String get ageGroup;

  /// No description provided for @ageChild.
  ///
  /// In ar, this message translates to:
  /// **'طفل'**
  String get ageChild;

  /// No description provided for @ageTeen.
  ///
  /// In ar, this message translates to:
  /// **'مراهق'**
  String get ageTeen;

  /// No description provided for @ageAdult.
  ///
  /// In ar, this message translates to:
  /// **'بالغ'**
  String get ageAdult;

  /// No description provided for @ageSenior.
  ///
  /// In ar, this message translates to:
  /// **'كبير سن'**
  String get ageSenior;

  /// No description provided for @portionFactor.
  ///
  /// In ar, this message translates to:
  /// **'معامل الحصة'**
  String get portionFactor;

  /// No description provided for @allergies.
  ///
  /// In ar, this message translates to:
  /// **'الحساسية الغذائية'**
  String get allergies;

  /// No description provided for @foodPreferences.
  ///
  /// In ar, this message translates to:
  /// **'التفضيلات الغذائية'**
  String get foodPreferences;

  /// No description provided for @prefLike.
  ///
  /// In ar, this message translates to:
  /// **'يفضل'**
  String get prefLike;

  /// No description provided for @prefDislike.
  ///
  /// In ar, this message translates to:
  /// **'لا يفضل'**
  String get prefDislike;

  /// No description provided for @prefAllergy.
  ///
  /// In ar, this message translates to:
  /// **'حساسية'**
  String get prefAllergy;

  /// No description provided for @budgetTitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الميزانية والمصروفات'**
  String get budgetTitle;

  /// No description provided for @periodDaily.
  ///
  /// In ar, this message translates to:
  /// **'يومية'**
  String get periodDaily;

  /// No description provided for @periodWeekly.
  ///
  /// In ar, this message translates to:
  /// **'أسبوعية'**
  String get periodWeekly;

  /// No description provided for @periodMonthly.
  ///
  /// In ar, this message translates to:
  /// **'شهرية'**
  String get periodMonthly;

  /// No description provided for @budgetAmount.
  ///
  /// In ar, this message translates to:
  /// **'قيمة الميزانية'**
  String get budgetAmount;

  /// No description provided for @avgDailySpend.
  ///
  /// In ar, this message translates to:
  /// **'متوسط المصروف اليومي'**
  String get avgDailySpend;

  /// No description provided for @weeklySpend.
  ///
  /// In ar, this message translates to:
  /// **'المصروف الأسبوعي'**
  String get weeklySpend;

  /// No description provided for @budgetHistory.
  ///
  /// In ar, this message translates to:
  /// **'سجل الميزانيات'**
  String get budgetHistory;

  /// No description provided for @addExpense.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل مصروف'**
  String get addExpense;

  /// No description provided for @editExpense.
  ///
  /// In ar, this message translates to:
  /// **'تعديل مصروف'**
  String get editExpense;

  /// No description provided for @expenseAmount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get expenseAmount;

  /// No description provided for @expenseNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get expenseNote;

  /// No description provided for @expenseCategory.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get expenseCategory;

  /// No description provided for @expenseDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get expenseDate;

  /// No description provided for @paymentMethod.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الدفع'**
  String get paymentMethod;

  /// No description provided for @cash.
  ///
  /// In ar, this message translates to:
  /// **'نقدي'**
  String get cash;

  /// No description provided for @card.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة'**
  String get card;

  /// No description provided for @wallet.
  ///
  /// In ar, this message translates to:
  /// **'محفظة إلكترونية'**
  String get wallet;

  /// No description provided for @analyticsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحليلات المصروفات'**
  String get analyticsTitle;

  /// No description provided for @plannedVsActual.
  ///
  /// In ar, this message translates to:
  /// **'المخطط مقابل الفعلي'**
  String get plannedVsActual;

  /// No description provided for @topPurchased.
  ///
  /// In ar, this message translates to:
  /// **'أكثر المنتجات شراءً'**
  String get topPurchased;

  /// No description provided for @avgMealCost.
  ///
  /// In ar, this message translates to:
  /// **'متوسط تكلفة الوجبة'**
  String get avgMealCost;

  /// No description provided for @mealPlannerTitle.
  ///
  /// In ar, this message translates to:
  /// **'مخطط الوجبات'**
  String get mealPlannerTitle;

  /// No description provided for @generatePlan.
  ///
  /// In ar, this message translates to:
  /// **'توليد خطة تلقائية'**
  String get generatePlan;

  /// No description provided for @addMealManual.
  ///
  /// In ar, this message translates to:
  /// **'إضافة وجبة يدوياً'**
  String get addMealManual;

  /// No description provided for @replaceMeal.
  ///
  /// In ar, this message translates to:
  /// **'استبدال الوجبة'**
  String get replaceMeal;

  /// No description provided for @mealBreakfast.
  ///
  /// In ar, this message translates to:
  /// **'الإفطار'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In ar, this message translates to:
  /// **'الغداء'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In ar, this message translates to:
  /// **'العشاء'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In ar, this message translates to:
  /// **'وجبة خفيفة'**
  String get mealSnack;

  /// No description provided for @estCost.
  ///
  /// In ar, this message translates to:
  /// **'التكلفة التقديرية'**
  String get estCost;

  /// No description provided for @estPriceEditable.
  ///
  /// In ar, this message translates to:
  /// **'سعر تقديري — قابل للتعديل'**
  String get estPriceEditable;

  /// No description provided for @markCooked.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الطهي وخصم المكونات'**
  String get markCooked;

  /// No description provided for @cookedDone.
  ///
  /// In ar, this message translates to:
  /// **'تم الطهي'**
  String get cookedDone;

  /// No description provided for @whySuggested.
  ///
  /// In ar, this message translates to:
  /// **'سبب الاقتراح'**
  String get whySuggested;

  /// No description provided for @planHistory.
  ///
  /// In ar, this message translates to:
  /// **'الخطط السابقة'**
  String get planHistory;

  /// No description provided for @noMealPlanYet.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد خطة وجبات نشطة. اضغط توليد خطة للبدء.'**
  String get noMealPlanYet;

  /// No description provided for @inventoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'مخزون المنزل'**
  String get inventoryTitle;

  /// No description provided for @addInventoryItem.
  ///
  /// In ar, this message translates to:
  /// **'إضافة منتج للمخزون'**
  String get addInventoryItem;

  /// No description provided for @editInventoryItem.
  ///
  /// In ar, this message translates to:
  /// **'تعديل منتج'**
  String get editInventoryItem;

  /// No description provided for @productName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المنتج'**
  String get productName;

  /// No description provided for @category.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get category;

  /// No description provided for @quantity.
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get quantity;

  /// No description provided for @unit.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة'**
  String get unit;

  /// No description provided for @purchasePrice.
  ///
  /// In ar, this message translates to:
  /// **'سعر الشراء'**
  String get purchasePrice;

  /// No description provided for @purchaseDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الشراء'**
  String get purchaseDate;

  /// No description provided for @expiryDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ انتهاء الصلاحية'**
  String get expiryDate;

  /// No description provided for @lowThreshold.
  ///
  /// In ar, this message translates to:
  /// **'حد التنبيه بانخفاض الكمية'**
  String get lowThreshold;

  /// No description provided for @notes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get notes;

  /// No description provided for @expiringSoon.
  ///
  /// In ar, this message translates to:
  /// **'قرب انتهاء الصلاحية'**
  String get expiringSoon;

  /// No description provided for @expired.
  ///
  /// In ar, this message translates to:
  /// **'منتهي الصلاحية'**
  String get expired;

  /// No description provided for @lowStock.
  ///
  /// In ar, this message translates to:
  /// **'كمية منخفضة'**
  String get lowStock;

  /// No description provided for @unitKg.
  ///
  /// In ar, this message translates to:
  /// **'كيلوجرام'**
  String get unitKg;

  /// No description provided for @unitG.
  ///
  /// In ar, this message translates to:
  /// **'جرام'**
  String get unitG;

  /// No description provided for @unitL.
  ///
  /// In ar, this message translates to:
  /// **'لتر'**
  String get unitL;

  /// No description provided for @unitMl.
  ///
  /// In ar, this message translates to:
  /// **'ملليلتر'**
  String get unitMl;

  /// No description provided for @unitPiece.
  ///
  /// In ar, this message translates to:
  /// **'قطعة'**
  String get unitPiece;

  /// No description provided for @unitPack.
  ///
  /// In ar, this message translates to:
  /// **'عبوة'**
  String get unitPack;

  /// No description provided for @unitBag.
  ///
  /// In ar, this message translates to:
  /// **'كيس'**
  String get unitBag;

  /// No description provided for @storesTitle.
  ///
  /// In ar, this message translates to:
  /// **'المحلات والأسعار'**
  String get storesTitle;

  /// No description provided for @addStore.
  ///
  /// In ar, this message translates to:
  /// **'إضافة محل'**
  String get addStore;

  /// No description provided for @editStore.
  ///
  /// In ar, this message translates to:
  /// **'تعديل بيانات المحل'**
  String get editStore;

  /// No description provided for @storeName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المحل'**
  String get storeName;

  /// No description provided for @storeType.
  ///
  /// In ar, this message translates to:
  /// **'نوع المحل'**
  String get storeType;

  /// No description provided for @storeAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get storeAddress;

  /// No description provided for @storeArea.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة'**
  String get storeArea;

  /// No description provided for @storePhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get storePhone;

  /// No description provided for @delivers.
  ///
  /// In ar, this message translates to:
  /// **'يوفر توصيل'**
  String get delivers;

  /// No description provided for @deliveryFee.
  ///
  /// In ar, this message translates to:
  /// **'رسوم التوصيل التقديرية'**
  String get deliveryFee;

  /// No description provided for @openingHours.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد العمل'**
  String get openingHours;

  /// No description provided for @favoriteStore.
  ///
  /// In ar, this message translates to:
  /// **'محل مفضل'**
  String get favoriteStore;

  /// No description provided for @storeSupermarket.
  ///
  /// In ar, this message translates to:
  /// **'سوبر ماركت'**
  String get storeSupermarket;

  /// No description provided for @storeGrocery.
  ///
  /// In ar, this message translates to:
  /// **'بقالة'**
  String get storeGrocery;

  /// No description provided for @storeProduce.
  ///
  /// In ar, this message translates to:
  /// **'خضار وفاكهة'**
  String get storeProduce;

  /// No description provided for @storeButcher.
  ///
  /// In ar, this message translates to:
  /// **'جزارة'**
  String get storeButcher;

  /// No description provided for @storePoultry.
  ///
  /// In ar, this message translates to:
  /// **'دواجن'**
  String get storePoultry;

  /// No description provided for @storeFish.
  ///
  /// In ar, this message translates to:
  /// **'أسماك'**
  String get storeFish;

  /// No description provided for @storeBakery.
  ///
  /// In ar, this message translates to:
  /// **'مخبز'**
  String get storeBakery;

  /// No description provided for @comparePrices.
  ///
  /// In ar, this message translates to:
  /// **'مقارنة الأسعار'**
  String get comparePrices;

  /// No description provided for @recordStorePrice.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل سعر في محل'**
  String get recordStorePrice;

  /// No description provided for @priceSourceManual.
  ///
  /// In ar, this message translates to:
  /// **'مدخل يدوياً'**
  String get priceSourceManual;

  /// No description provided for @priceSourceInvoice.
  ///
  /// In ar, this message translates to:
  /// **'من فاتورة'**
  String get priceSourceInvoice;

  /// No description provided for @priceSourceEstimated.
  ///
  /// In ar, this message translates to:
  /// **'تقديري'**
  String get priceSourceEstimated;

  /// No description provided for @productsTitle.
  ///
  /// In ar, this message translates to:
  /// **'دليل المنتجات والأسعار'**
  String get productsTitle;

  /// No description provided for @addProduct.
  ///
  /// In ar, this message translates to:
  /// **'إضافة منتج جديد'**
  String get addProduct;

  /// No description provided for @nameAr.
  ///
  /// In ar, this message translates to:
  /// **'الاسم بالعربية'**
  String get nameAr;

  /// No description provided for @nameEn.
  ///
  /// In ar, this message translates to:
  /// **'الاسم بالإنجليزية'**
  String get nameEn;

  /// No description provided for @defaultEstPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر التقديري الافتراضي'**
  String get defaultEstPrice;

  /// No description provided for @recipesTitle.
  ///
  /// In ar, this message translates to:
  /// **'مكتبة الوصفات'**
  String get recipesTitle;

  /// No description provided for @recipeDetail.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الوصفة'**
  String get recipeDetail;

  /// No description provided for @addRecipe.
  ///
  /// In ar, this message translates to:
  /// **'إضافة وصفة'**
  String get addRecipe;

  /// No description provided for @editRecipe.
  ///
  /// In ar, this message translates to:
  /// **'تعديل وصفة'**
  String get editRecipe;

  /// No description provided for @cuisineAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get cuisineAll;

  /// No description provided for @cuisineEgyptian.
  ///
  /// In ar, this message translates to:
  /// **'مصرية وعربية'**
  String get cuisineEgyptian;

  /// No description provided for @cuisineWestern.
  ///
  /// In ar, this message translates to:
  /// **'غربية وعالمية'**
  String get cuisineWestern;

  /// No description provided for @difficultyEasy.
  ///
  /// In ar, this message translates to:
  /// **'سهل'**
  String get difficultyEasy;

  /// No description provided for @difficultyMedium.
  ///
  /// In ar, this message translates to:
  /// **'متوسط'**
  String get difficultyMedium;

  /// No description provided for @difficultyHard.
  ///
  /// In ar, this message translates to:
  /// **'صعب'**
  String get difficultyHard;

  /// No description provided for @prepTime.
  ///
  /// In ar, this message translates to:
  /// **'التحضير'**
  String get prepTime;

  /// No description provided for @cookTime.
  ///
  /// In ar, this message translates to:
  /// **'الطهي'**
  String get cookTime;

  /// No description provided for @minutesShort.
  ///
  /// In ar, this message translates to:
  /// **'د'**
  String get minutesShort;

  /// No description provided for @ingredients.
  ///
  /// In ar, this message translates to:
  /// **'المكونات'**
  String get ingredients;

  /// No description provided for @steps.
  ///
  /// In ar, this message translates to:
  /// **'خطوات التحضير'**
  String get steps;

  /// No description provided for @favorites.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get favorites;

  /// No description provided for @searchRecipesHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باسم الوصفة أو المكون...'**
  String get searchRecipesHint;

  /// No description provided for @smartCookTitle.
  ///
  /// In ar, this message translates to:
  /// **'ماذا يمكنني أن أطبخ اليوم؟'**
  String get smartCookTitle;

  /// No description provided for @smartCookSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر المكونات المتوفرة لديك أو اعتمد على مخزون المنزل'**
  String get smartCookSubtitle;

  /// No description provided for @useHomeInventory.
  ///
  /// In ar, this message translates to:
  /// **'استخدام مخزون المنزل'**
  String get useHomeInventory;

  /// No description provided for @availableIngredients.
  ///
  /// In ar, this message translates to:
  /// **'المكونات المتوفرة'**
  String get availableIngredients;

  /// No description provided for @missingIngredients.
  ///
  /// In ar, this message translates to:
  /// **'المكونات الناقصة'**
  String get missingIngredients;

  /// No description provided for @extraCost.
  ///
  /// In ar, this message translates to:
  /// **'التكلفة الإضافية'**
  String get extraCost;

  /// No description provided for @shoppingTitle.
  ///
  /// In ar, this message translates to:
  /// **'قائمة المشتريات'**
  String get shoppingTitle;

  /// No description provided for @generateFromPlan.
  ///
  /// In ar, this message translates to:
  /// **'توليد من خطة الوجبات'**
  String get generateFromPlan;

  /// No description provided for @addManualItem.
  ///
  /// In ar, this message translates to:
  /// **'إضافة منتج يدوياً'**
  String get addManualItem;

  /// No description provided for @suggestedStore.
  ///
  /// In ar, this message translates to:
  /// **'المحل المقترح'**
  String get suggestedStore;

  /// No description provided for @shareList.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة القائمة'**
  String get shareList;

  /// No description provided for @bought.
  ///
  /// In ar, this message translates to:
  /// **'تم الشراء'**
  String get bought;

  /// No description provided for @toBuy.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب شراؤه'**
  String get toBuy;

  /// No description provided for @confirmPurchase.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل كمصروف'**
  String get confirmPurchase;

  /// No description provided for @invoiceScannerTitle.
  ///
  /// In ar, this message translates to:
  /// **'ماسح الفواتير'**
  String get invoiceScannerTitle;

  /// No description provided for @pickFromCamera.
  ///
  /// In ar, this message translates to:
  /// **'التقاط بالكاميرا'**
  String get pickFromCamera;

  /// No description provided for @pickFromGallery.
  ///
  /// In ar, this message translates to:
  /// **'اختيار من المعرض'**
  String get pickFromGallery;

  /// No description provided for @manualEntry.
  ///
  /// In ar, this message translates to:
  /// **'إدخال يدوي'**
  String get manualEntry;

  /// No description provided for @ocrExtracting.
  ///
  /// In ar, this message translates to:
  /// **'جاري قراءة الفاتورة محلياً...'**
  String get ocrExtracting;

  /// No description provided for @ocrFallbackMsg.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم التعرف على نص واضح، يمكنك إدخال البيانات يدوياً.'**
  String get ocrFallbackMsg;

  /// No description provided for @invoiceTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الفاتورة'**
  String get invoiceTotal;

  /// No description provided for @updateStorePrices.
  ///
  /// In ar, this message translates to:
  /// **'تحديث أسعار المنتجات في المحل المختار'**
  String get updateStorePrices;

  /// No description provided for @saveInvoiceExpense.
  ///
  /// In ar, this message translates to:
  /// **'حفظ الفاتورة والمصروف'**
  String get saveInvoiceExpense;

  /// No description provided for @notificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات والإشعارات'**
  String get notificationsTitle;

  /// No description provided for @notifMealPlan.
  ///
  /// In ar, this message translates to:
  /// **'تذكير تخطيط الوجبات'**
  String get notifMealPlan;

  /// No description provided for @notifExpiry.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه قرب انتهاء الصلاحية'**
  String get notifExpiry;

  /// No description provided for @notifLowStock.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه انخفاض المخزون'**
  String get notifLowStock;

  /// No description provided for @notifBudget.
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات الميزانية'**
  String get notifBudget;

  /// No description provided for @notifShopping.
  ///
  /// In ar, this message translates to:
  /// **'تذكير التسوق'**
  String get notifShopping;

  /// No description provided for @markAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get markAllRead;

  /// No description provided for @backupTitle.
  ///
  /// In ar, this message translates to:
  /// **'النسخ الاحتياطي والاستعادة'**
  String get backupTitle;

  /// No description provided for @exportJson.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة احتياطية (JSON)'**
  String get exportJson;

  /// No description provided for @importJson.
  ///
  /// In ar, this message translates to:
  /// **'استعادة نسخة احتياطية (JSON)'**
  String get importJson;

  /// No description provided for @exportCsv.
  ///
  /// In ar, this message translates to:
  /// **'تصدير المصروفات (CSV)'**
  String get exportCsv;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الاستعادة'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم استبدال البيانات الحالية ببيانات النسخة الاحتياطية. هل تريد المتابعة؟'**
  String get restoreConfirmBody;

  /// No description provided for @backupSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء النسخة الاحتياطية بنجاح'**
  String get backupSuccess;

  /// No description provided for @restoreSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت استعادة البيانات بنجاح'**
  String get restoreSuccess;

  /// No description provided for @settingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @themeMode.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get themeMode;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'تلقائي (حسب النظام)'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @currency.
  ///
  /// In ar, this message translates to:
  /// **'العملة'**
  String get currency;

  /// No description provided for @currencyEgp.
  ///
  /// In ar, this message translates to:
  /// **'جنيه مصري (EGP)'**
  String get currencyEgp;

  /// No description provided for @aboutTitle.
  ///
  /// In ar, this message translates to:
  /// **'عن التطبيق والمطور'**
  String get aboutTitle;

  /// No description provided for @aboutDescription.
  ///
  /// In ar, this message translates to:
  /// **'مساعدك الذكي لتنظيم ميزانية الطعام، وتخطيط الوجبات، وإدارة مخزون المنزل، وتوفير المشتريات — يعمل بالكامل دون اتصال بالإنترنت.'**
  String get aboutDescription;

  /// No description provided for @developerLabel.
  ///
  /// In ar, this message translates to:
  /// **'المطور'**
  String get developerLabel;

  /// No description provided for @developerName.
  ///
  /// In ar, this message translates to:
  /// **'Ammar ZERODEV'**
  String get developerName;

  /// No description provided for @websiteLabel.
  ///
  /// In ar, this message translates to:
  /// **'الموقع الإلكتروني'**
  String get websiteLabel;

  /// No description provided for @websiteUrl.
  ///
  /// In ar, this message translates to:
  /// **'https://zerodev.site'**
  String get websiteUrl;

  /// No description provided for @versionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار'**
  String get versionLabel;

  /// No description provided for @privacyPolicy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicyBody.
  ///
  /// In ar, this message translates to:
  /// **'يحفظ تطبيق توفيري جميع بياناتك محلياً على جهازك فقط داخل قاعدة بيانات SQLite. لا يقوم التطبيق بإرسال أي بيانات إلى خوادم خارجية أو استخدام خدمات سحابية أو تحليلات.'**
  String get privacyPolicyBody;

  /// No description provided for @licenses.
  ///
  /// In ar, this message translates to:
  /// **'التراخيص مفتوحة المصدر'**
  String get licenses;

  /// No description provided for @offlineBadge.
  ///
  /// In ar, this message translates to:
  /// **'يعمل 100% بدون إنترنت'**
  String get offlineBadge;

  /// No description provided for @egpShort.
  ///
  /// In ar, this message translates to:
  /// **'ج.م'**
  String get egpShort;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppL10nAr();
    case 'en':
      return AppL10nEn();
  }

  throw FlutterError(
      'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
