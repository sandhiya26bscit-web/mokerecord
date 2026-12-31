import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  english('en', 'English', 'English'),
  tamil('ta', 'Tamil', 'தமிழ்'),
  hindi('hi', 'Hindi', 'हिन्दी');

  const AppLanguage(this.code, this.englishName, this.nativeName);

  final String code;
  final String englishName;
  final String nativeName;

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (lang) => lang.code == code,
      orElse: () => AppLanguage.english,
    );
  }
}

class LanguageStorage {
  const LanguageStorage();

  static const storageKey = 'app_language_v1';

  Future<AppLanguage> loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return AppLanguage.fromCode(prefs.getString(storageKey));
  }

  Future<void> saveLanguage(AppLanguage language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, language.code);
  }
}

class LanguageController extends ChangeNotifier {
  LanguageController({
    AppLanguage initialLanguage = AppLanguage.english,
    this.storage = const LanguageStorage(),
  }) : _language = initialLanguage;

  final LanguageStorage storage;
  AppLanguage _language;

  AppLanguage get language => _language;
  AppStrings get strings => AppStrings.forLanguage(_language);

  Future<void> loadSaved() async {
    final saved = await storage.loadLanguage();
    if (saved != _language) {
      _language = saved;
      notifyListeners();
    }
  }

  Future<void> setLanguage(AppLanguage next) async {
    if (next == _language) return;
    _language = next;
    notifyListeners();
    await storage.saveLanguage(next);
  }
}

class AppLanguageScope extends InheritedNotifier<LanguageController> {
  const AppLanguageScope({
    super.key,
    required LanguageController controller,
    required super.child,
  }) : super(notifier: controller);

  static LanguageController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppLanguageScope>()
        ?.notifier;
  }

  static LanguageController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No AppLanguageScope found in context');
    return controller!;
  }
}

class AppStrings {
  const AppStrings._({
    required this.language,
    required this.appTitle,
    required this.navHome,
    required this.navCalculate,
    required this.navRent,
    required this.navHistory,
    required this.navGuide,
    required this.dashboardSubtitle,
    required this.readyToPlan,
    required this.heroTitle,
    required this.startCalculation,
    required this.rainwaterCalculatorTitle,
    required this.calculatorLabel,
    required this.rentCalculatorTitle,
    required this.enterRentalDetails,
    required this.monthlyRentLabel,
    required this.monthsLabel,
    required this.advanceLabel,
    required this.feesLabel,
    required this.feesHelper,
    required this.calculateTotal,
    required this.costSummary,
    required this.totalLabel,
    required this.agreementsTitle,
    required this.agreementsSubtitle,
    required this.vaultTitle,
    required this.vaultSubtitle,
    required this.inspectionsTitle,
    required this.inspectionsSubtitle,
    required this.expensesTitle,
    required this.expensesSubtitle,
    required this.budgetTitle,
    required this.budgetSubtitle,
    required this.complaintsTitle,
    required this.complaintsSubtitle,
    required this.repairsTitle,
    required this.repairsSubtitle,
    required this.checklistTitle,
    required this.checklistSubtitle,
    required this.paymentsTitle,
    required this.paymentsSubtitle,
    required this.utilitiesTitle,
    required this.utilitiesSubtitle,
    required this.compareTitle,
    required this.compareSubtitle,
    required this.safetyTitle,
    required this.safetySubtitle,
    required this.libraryTitle,
    required this.librarySubtitle,
    required this.timelineTitle,
    required this.timelineSubtitle,
    required this.feedbackTitle,
    required this.feedbackSubtitle,
    required this.analyticsTitle,
    required this.analyticsSubtitle,
    required this.pdfExportTitle,
    required this.pdfExportSubtitle,
    required this.historyTitle,
    required this.guideTitle,
    required this.harvestingTipsTitle,
    required this.harvestingTipsSubtitle,
    required this.languageTitle,
    required this.languageSubtitle,
    required this.chooseLanguageHint,
    required this.previewSampleLabel,
    required this.readingHistoryTitle,
    required this.readingHistorySubtitle,
    required this.recommendationsTitle,
    required this.recommendationsSubtitle,
    required this.privacySecurityTitle,
    required this.privacySecuritySubtitle,
    required this.backupRestoreTitle,
    required this.backupRestoreSubtitle,
    required this.roofAreaLabel,
    required this.annualRainfallLabel,
    required this.roofSurfaceLabel,
    required this.calculatePotentialLabel,
    required this.estimatedCollectionLabel,
  });

  final AppLanguage language;
  final String appTitle;
  final String navHome;
  final String navCalculate;
  final String navRent;
  final String navHistory;
  final String navGuide;
  final String dashboardSubtitle;
  final String readyToPlan;
  final String heroTitle;
  final String startCalculation;
  final String rainwaterCalculatorTitle;
  final String calculatorLabel;
  final String rentCalculatorTitle;
  final String enterRentalDetails;
  final String monthlyRentLabel;
  final String monthsLabel;
  final String advanceLabel;
  final String feesLabel;
  final String feesHelper;
  final String calculateTotal;
  final String costSummary;
  final String totalLabel;
  final String agreementsTitle;
  final String agreementsSubtitle;
  final String vaultTitle;
  final String vaultSubtitle;
  final String inspectionsTitle;
  final String inspectionsSubtitle;
  final String expensesTitle;
  final String expensesSubtitle;
  final String budgetTitle;
  final String budgetSubtitle;
  final String complaintsTitle;
  final String complaintsSubtitle;
  final String repairsTitle;
  final String repairsSubtitle;
  final String checklistTitle;
  final String checklistSubtitle;
  final String paymentsTitle;
  final String paymentsSubtitle;
  final String utilitiesTitle;
  final String utilitiesSubtitle;
  final String compareTitle;
  final String compareSubtitle;
  final String safetyTitle;
  final String safetySubtitle;
  final String libraryTitle;
  final String librarySubtitle;
  final String timelineTitle;
  final String timelineSubtitle;
  final String feedbackTitle;
  final String feedbackSubtitle;
  final String analyticsTitle;
  final String analyticsSubtitle;
  final String pdfExportTitle;
  final String pdfExportSubtitle;
  final String historyTitle;
  final String guideTitle;
  final String harvestingTipsTitle;
  final String harvestingTipsSubtitle;
  final String languageTitle;
  final String languageSubtitle;
  final String chooseLanguageHint;
  final String previewSampleLabel;
  final String readingHistoryTitle;
  final String readingHistorySubtitle;
  final String recommendationsTitle;
  final String recommendationsSubtitle;
  final String privacySecurityTitle;
  final String privacySecuritySubtitle;
  final String backupRestoreTitle;
  final String backupRestoreSubtitle;
  final String roofAreaLabel;
  final String annualRainfallLabel;
  final String roofSurfaceLabel;
  final String calculatePotentialLabel;
  final String estimatedCollectionLabel;

  static AppStrings of(BuildContext context) {
    final controller = AppLanguageScope.maybeOf(context);
    return controller?.strings ?? english;
  }

  static AppStrings forLanguage(AppLanguage language) => switch (language) {
        AppLanguage.english => english,
        AppLanguage.tamil => tamil,
        AppLanguage.hindi => hindi,
      };

  static const english = AppStrings._(
    language: AppLanguage.english,
    appTitle: 'RainWater',
    navHome: 'Home',
    navCalculate: 'Calculate',
    navRent: 'Rent',
    navHistory: 'History',
    navGuide: 'Guide',
    dashboardSubtitle: 'Collection planner',
    readyToPlan: 'READY TO PLAN?',
    heroTitle: 'Estimate your rainwater potential',
    startCalculation: 'Start calculation',
    rainwaterCalculatorTitle: 'Rainwater calculator',
    calculatorLabel: 'Calculator',
    rentCalculatorTitle: 'Rent Calculator',
    enterRentalDetails: 'Enter rental details',
    monthlyRentLabel: 'Monthly rent',
    monthsLabel: 'Months',
    advanceLabel: 'Advance',
    feesLabel: 'Fees',
    feesHelper: 'Maintenance, brokerage, or other fees',
    calculateTotal: 'Calculate Total',
    costSummary: 'Cost Summary',
    totalLabel: 'Total',
    agreementsTitle: 'Agreement expiry & alerts',
    agreementsSubtitle: 'Track lease end dates and renewal alerts',
    vaultTitle: 'Document vault',
    vaultSubtitle: 'Store documents, track expiry & renewal alerts',
    inspectionsTitle: 'House inspections',
    inspectionsSubtitle: 'Log move-in/out photos and damage notes',
    expensesTitle: 'Shared expenses & split',
    expensesSubtitle: 'Track roommate bills and settle balances',
    budgetTitle: 'Rental budget planner',
    budgetSubtitle: 'Estimate monthly and annual housing costs',
    complaintsTitle: 'Complaints & tracking',
    complaintsSubtitle: 'Submit maintenance issues and track status',
    repairsTitle: 'Repairs & pending tasks',
    repairsSubtitle: 'Log repair costs and upcoming fixes',
    checklistTitle: 'Agreement checklist & sign',
    checklistSubtitle: 'Verify lease clauses and sign digitally',
    paymentsTitle: 'Payment calendar & reminders',
    paymentsSubtitle: 'Track rent due dates and alerts',
    utilitiesTitle: 'Utility bills & history',
    utilitiesSubtitle: 'Track electricity, water, gas, and payments',
    compareTitle: 'Compare properties',
    compareSubtitle: 'Compare rent, deposits, and facilities',
    safetyTitle: 'Emergency & rental safety',
    safetySubtitle: 'Quick helplines, contacts, and safety checks',
    libraryTitle: 'Rental library (FAQs & guides)',
    librarySubtitle: 'Search FAQs, move-in guides, and tenant tips',
    timelineTitle: 'Rental timeline',
    timelineSubtitle: 'Chronological feed of payments and activities',
    feedbackTitle: 'Ratings, feedback & suggestions',
    feedbackSubtitle: 'Rate stays and submit improvement suggestions',
    analyticsTitle: 'Expense analytics & charts',
    analyticsSubtitle: 'Monthly spend trends and category breakdown',
    pdfExportTitle: 'PDF export & reports',
    pdfExportSubtitle: 'Export rental records and reports as PDF',
    historyTitle: 'History',
    guideTitle: 'Water & Safety Guide',
    harvestingTipsTitle: 'Harvesting tips',
    harvestingTipsSubtitle:
        'Keep roof gutters clean and inspect first-flush filters regularly.',
    languageTitle: 'Language / மொழி / भाषा',
    languageSubtitle: 'Choose English, Tamil, or Hindi',
    chooseLanguageHint: 'Select your preferred app language',
    previewSampleLabel: 'Live Preview',
    readingHistoryTitle: 'Recently viewed & reading history',
    readingHistorySubtitle: 'Revisit recently viewed topics, FAQs, and guides',
    recommendationsTitle: 'Personalized learning picks',
    recommendationsSubtitle:
        'Tailored guides & FAQs from your topics and rental activity',
    privacySecurityTitle: 'App lock & privacy',
    privacySecuritySubtitle:
        'Configure biometric/PIN lock, timeout, and privacy controls',
    backupRestoreTitle: 'Backup & restore',
    backupRestoreSubtitle:
        'Back up and restore all rental records, library, and settings',
    roofAreaLabel: 'Roof catchment area (m²)',
    annualRainfallLabel: 'Annual rainfall (mm)',
    roofSurfaceLabel: 'Roof surface',
    calculatePotentialLabel: 'Calculate Potential',
    estimatedCollectionLabel: 'Estimated Annual Collection',
  );

  static const tamil = AppStrings._(
    language: AppLanguage.tamil,
    appTitle: 'ரெயின்வாட்டர்',
    navHome: 'முகப்பு',
    navCalculate: 'கணக்கிடு',
    navRent: 'வாடகை',
    navHistory: 'வரலாறு',
    navGuide: 'வழிகாட்டி',
    dashboardSubtitle: 'சேகரிப்பு திட்டமிடுபவர்',
    readyToPlan: 'திட்டமிட தயாரா?',
    heroTitle: 'மழைநீர் சேமிப்பு திறனை கணக்கிடுங்கள்',
    startCalculation: 'கணக்கீட்டைத் தொடங்கு',
    rainwaterCalculatorTitle: 'மழைநீர் கணக்கிடும் கருவி',
    calculatorLabel: 'கணக்கீடு',
    rentCalculatorTitle: 'வாடகை கணக்கிடும் கருவி',
    enterRentalDetails: 'வாடகை விவரங்களை உள்ளிடவும்',
    monthlyRentLabel: 'மாத வாடகை',
    monthsLabel: 'மாதங்கள்',
    advanceLabel: 'முன்பணம்',
    feesLabel: 'கட்டணங்கள்',
    feesHelper: 'பராமரிப்பு, தரகு அல்லது பிற கட்டணங்கள்',
    calculateTotal: 'மொத்தத்தை கணக்கிடு',
    costSummary: 'செலவு சுருக்கம்',
    totalLabel: 'மொத்தம்',
    agreementsTitle: 'ஒப்பந்த காலாவதி & எச்சரிக்கைகள்',
    agreementsSubtitle: 'குத்தகை முடிவு தேதி & புதுப்பித்தல் நினைவூட்டல்கள்',
    vaultTitle: 'ஆவணப் பெட்டகம்',
    vaultSubtitle: 'ஆவணங்கள், காலாவதி & புதுப்பித்தல் எச்சரிக்கைகள்',
    inspectionsTitle: 'வீடு ஆய்வு அறிக்கைகள்',
    inspectionsSubtitle: 'புகைப்படங்கள் & சேத குறிப்புகளை பதிவு செய்க',
    expensesTitle: 'பகிரப்பட்ட செலவுகள் & பகிர்வு',
    expensesSubtitle: 'அறைத் தோழர் பில்கள் & நிலுவைகளை சரிசெய்யவும்',
    budgetTitle: 'வாடகை பட்ஜெட் திட்டம்',
    budgetSubtitle: 'மாதாந்திர மற்றும் வருடாந்திர செலவு மதிப்பீடு',
    complaintsTitle: 'புகார்கள் & நிலை கண்காணிப்பு',
    complaintsSubtitle: 'பராமரிப்பு புகார்கள் மற்றும் நிலையை கண்காணிக்கவும்',
    repairsTitle: 'பழுதுபார்ப்பு & நிலுவை பணிகள்',
    repairsSubtitle: 'பழுதுபார்ப்பு செலவுகள் மற்றும் பணிகளை பதிவு செய்க',
    checklistTitle: 'ஒப்பந்த சரிபார்ப்பு & கையொப்பம்',
    checklistSubtitle: 'விதிகளை சரிபார்த்து டிஜிட்டல் கையொப்பமிடவும்',
    paymentsTitle: 'கட்டண நாட்காட்டி & நினைவூட்டல்',
    paymentsSubtitle: 'வாடகை செலுத்தும் தேதிகள் மற்றும் எச்சரிக்கைகள்',
    utilitiesTitle: 'மின்சாரம், தண்ணீர் பில்கள் & வரலாறு',
    utilitiesSubtitle: 'மின், நீர், எரிவாயு பில்கள் மற்றும் கட்டண வரலாறு',
    compareTitle: 'வீடுகளை ஒப்பிடு',
    compareSubtitle: 'வாடகை, முன்பணம் மற்றும் வசதிகளை ஒப்பிடவும்',
    safetyTitle: 'அவசர தொடர்புகள் & வாடகை பாதுகாப்பு',
    safetySubtitle: 'அவசர எண்கள், தொடர்புகள் & பாதுகாப்பு வழிகாட்டி',
    libraryTitle: 'வாடகை நூலகம் (கேள்விகள் & வழிகாட்டி)',
    librarySubtitle: 'கேள்விகள் மற்றும் வாடகை வழிகாட்டிகளை தேடுங்கள்',
    timelineTitle: 'வாடகை காலவரிசை',
    timelineSubtitle: 'கட்டணங்கள் மற்றும் செயல்பாடுகளின் வரிசை',
    feedbackTitle: 'மதிப்பீடு, கருத்து & பரிந்துரைகள்',
    feedbackSubtitle: 'மதிப்பீடுகள் மற்றும் மேம்பாட்டு ஆலோசனைகள்',
    analyticsTitle: 'செலவு பகுப்பாய்வு & வரைபடங்கள்',
    analyticsSubtitle: 'மாதாந்திர செலவு போக்கு மற்றும் வகை சுருக்கம்',
    pdfExportTitle: 'PDF ஏற்றுமதி & அறிக்கைகள்',
    pdfExportSubtitle: 'வாடகை பதிவுகள் மற்றும் அறிக்கைகளை PDF ஆக சேமி',
    historyTitle: 'வரலாறு',
    guideTitle: 'நீர் & பாதுகாப்பு வழிகாட்டி',
    harvestingTipsTitle: 'மழைநீர் சேகரிப்பு குறிப்புகள்',
    harvestingTipsSubtitle:
        'கூரை வடிகால்களை சுத்தமாக வைத்து வடிகட்டிகளை தவறாமல் பரிசோதிக்கவும்.',
    languageTitle: 'மொழி / Language / भाषा',
    languageSubtitle: 'தமிழ், English அல்லது हिन्दी தேர்வு செய்யவும்',
    chooseLanguageHint: 'உங்கள் விருப்பமான மொழியைத் தேர்ந்தெடுக்கவும்',
    previewSampleLabel: 'நேரடி முன்னோட்டம்',
    readingHistoryTitle: 'சமீபத்தில் பார்த்தவை & வாசிப்பு வரலாறு',
    readingHistorySubtitle: 'சமீபத்தில் படித்த தலைப்புகள் மற்றும் வழிகாட்டிகள்',
    recommendationsTitle: 'தனிப்பயனாக்கப்பட்ட கற்றல் பரிந்துரைகள்',
    recommendationsSubtitle:
        'உங்கள் தலைப்புகள் & செயல்பாட்டின் அடிப்படையில் வழிகாட்டிகள்',
    privacySecurityTitle: 'செயலி பூட்டு & தனியுரிமை',
    privacySecuritySubtitle:
        'பயோமெட்ரிக்/PIN பூட்டு மற்றும் தனியுரிமை அமைப்புகள்',
    backupRestoreTitle: 'காப்புப்பிரதி & மீட்டமைப்பு',
    backupRestoreSubtitle:
        'அனைத்து வாடகை பதிவுகள் மற்றும் அமைப்புகளை காப்புப்பிரதி செய்',
    roofAreaLabel: 'கூரை பரப்பளவு (m²)',
    annualRainfallLabel: 'ஆண்டு மழையளவு (mm)',
    roofSurfaceLabel: 'கூரை வகை',
    calculatePotentialLabel: 'திறனை கணக்கிடு',
    estimatedCollectionLabel: 'மதிப்பிடப்பட்ட ஆண்டு சேகரிப்பு',
  );

  static const hindi = AppStrings._(
    language: AppLanguage.hindi,
    appTitle: 'रेनवाटर',
    navHome: 'होम',
    navCalculate: 'गणना',
    navRent: 'किराया',
    navHistory: 'इतिहास',
    navGuide: 'मार्गदर्शिका',
    dashboardSubtitle: 'जल संग्रहण योजनाकार',
    readyToPlan: 'योजना बनाने के लिए तैयार?',
    heroTitle: 'अपनी वर्षा जल क्षमता का अनुमान लगाएं',
    startCalculation: 'गणना शुरू करें',
    rainwaterCalculatorTitle: 'वर्षा जल कैलकुलेटर',
    calculatorLabel: 'कैलकुलेटर',
    rentCalculatorTitle: 'किराया कैलकुलेटर',
    enterRentalDetails: 'किराया विवरण दर्ज करें',
    monthlyRentLabel: 'मासिक किराया',
    monthsLabel: 'महीने',
    advanceLabel: 'अग्रिम राशि',
    feesLabel: 'शुल्क',
    feesHelper: 'रखरखाव, ब्रोकरेज या अन्य शुल्क',
    calculateTotal: 'कुल गणना करें',
    costSummary: 'लागत सारांश',
    totalLabel: 'कुल',
    agreementsTitle: 'समझौता समाप्ति और अलर्ट',
    agreementsSubtitle: 'लीज समाप्ति तिथि और नवीनीकरण अलर्ट ट्रैक करें',
    vaultTitle: 'दस्तावेज़ वॉल्ट',
    vaultSubtitle: 'दस्तावेज़ सहेजें, समाप्ति और नवीनीकरण अलर्ट देखें',
    inspectionsTitle: 'घर निरीक्षण रिपोर्ट',
    inspectionsSubtitle: 'फोटो और क्षति नोट्स दर्ज करें',
    expensesTitle: 'साझा खर्च और बिल विभाजन',
    expensesSubtitle: 'रूममेट बिल और बकाया हिसाब ट्रैक करें',
    budgetTitle: 'किराया बजट योजनाकार',
    budgetSubtitle: 'मासिक और वार्षिक आवास खर्च अनुमान',
    complaintsTitle: 'शिकायतें और स्थिति ट्रैकिंग',
    complaintsSubtitle: 'रखरखाव समस्याएं दर्ज करें और स्थिति देखें',
    repairsTitle: 'मरम्मत और लंबित कार्य',
    repairsSubtitle: 'मरम्मत लागत और आगामी कार्य लॉग करें',
    checklistTitle: 'समझौता चेकलिस्ट और हस्ताक्षर',
    checklistSubtitle: 'नियम सत्यापित करें और डिजिटल हस्ताक्षर करें',
    paymentsTitle: 'भुगतान कैलेंडर और रिमाइंडर',
    paymentsSubtitle: 'किराया देय तिथियां और अलर्ट ट्रैक करें',
    utilitiesTitle: 'यूटिलिटी बिल और भुगतान इतिहास',
    utilitiesSubtitle: 'बिजली, पानी, गैस बिल और भुगतान ट्रैक करें',
    compareTitle: 'संपत्तियों की तुलना करें',
    compareSubtitle: 'किराया, जमा और सुविधाओं की तुलना करें',
    safetyTitle: 'आपातकालीन संपर्क और सुरक्षा',
    safetySubtitle: 'हेल्पलाइन, संपर्क और किराया सुरक्षा जांच',
    libraryTitle: 'किराया पुस्तकालय (FAQ और गाइड)',
    librarySubtitle: 'अक्सर पूछे जाने वाले प्रश्न और किराया गाइड खोजें',
    timelineTitle: 'किराया टाइमलाइन',
    timelineSubtitle: 'भुगतान और गतिविधियों की कालानुक्रमिक सूची',
    feedbackTitle: 'रेटिंग, फीडबैक और सुझाव',
    feedbackSubtitle: 'अनुभव रेट करें और सुधार के सुझाव साझा करें',
    analyticsTitle: 'व्यय विश्लेषण और मासिक चार्ट',
    analyticsSubtitle: 'मासिक खर्च रुझान और श्रेणी विवरण',
    pdfExportTitle: 'PDF निर्यात और रिपोर्ट',
    pdfExportSubtitle: 'किराया रिकॉर्ड और रिपोर्ट PDF के रूप में सहेजें',
    historyTitle: 'इतिहास',
    guideTitle: 'जल और सुरक्षा मार्गदर्शिका',
    harvestingTipsTitle: 'वर्षा जल संचयन सुझाव',
    harvestingTipsSubtitle:
        'छत के गटर साफ रखें और फर्स्ट-फ्लश फिल्टर की नियमित जांच करें।',
    languageTitle: 'भाषा / Language / மொழி',
    languageSubtitle: 'English, தமிழ் या हिन्दी चुनें',
    chooseLanguageHint: 'अपनी पसंदीदा ऐप भाषा चुनें',
    previewSampleLabel: 'लाइव पूर्वावलोकन',
    readingHistoryTitle: 'हाल ही में देखे गए विषय और पठन इतिहास',
    readingHistorySubtitle: 'हाल ही में पढ़े गए विषय, FAQ और गाइड देखें',
    recommendationsTitle: 'व्यक्तिगत शिक्षण सुझाव',
    recommendationsSubtitle:
        'आपके पसंदीदा विषयों और गतिविधि के आधार पर गाइड व FAQ',
    privacySecurityTitle: 'ऐप लॉक और गोपनीयता',
    privacySecuritySubtitle:
        'बायोमेट्रिक/पिन लॉक, ऑटो-लॉक और गोपनीयता नियंत्रण सेट करें',
    backupRestoreTitle: 'बैकअप और रिस्टोर',
    backupRestoreSubtitle:
        'सभी किराया रिकॉर्ड, लाइब्रेरी और सेटिंग्स का बैकअप व रिस्टोर करें',
    roofAreaLabel: 'छत का क्षेत्रफल (m²)',
    annualRainfallLabel: 'वार्षिक वर्षा (mm)',
    roofSurfaceLabel: 'छत की सतह',
    calculatePotentialLabel: 'क्षमता की गणना करें',
    estimatedCollectionLabel: 'अनुमानित वार्षिक जल संग्रहण',
  );
}
