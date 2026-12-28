/// What the reader of the design register has to know of this app: where its kit lies, how it opens things, and what its old
/// look wore. The management app has a file of the same shape.
abstract final class ThisApp {
  static const String name = 'the shopping app';

  /// The parts new pages are built from. They are the new look and have no rows, except what they open themselves.
  static final RegExp kit =
      RegExp(r'^lib/(common/page|theme/experience|core/animations)/');

  /// Parts of the app that many pages share. They belong to none of them.
  static final RegExp shared = RegExp(r'^lib/(common|helper|main\.dart)');

  static final RegExp drawsNothing = RegExp(
      r'/(controllers|domain|data|models|enums|utill|localization|engine|services)/|^lib/(helper|utill|di_container|push_notification)|_texts\.dart$');

  /// The folders whose public widgets are pages.
  static final RegExp pages = RegExp(r'^lib/features/.*/screens?/');

  static const Set<String> frames = {
    'SplashScreen',
    'OnBoardingScreen',
    'DashBoardScreen',
    'LavkooNavBar',
    'MaintenanceScreen',
    'UpdateScreen',
    'NoInternetOrDataScreenWidget',
    'AroundTheScreen',
    'StripsOverTheScreen',
  };

  /// What a page is built in that takes the place of another one without being opened by a route.
  static const Set<String> pageShells = {};

  /// What it opens something with beside what Flutter has for that.
  static const Map<String, String> shows = {
    'GoRoute': 'page',
  };

  /// The methods that open something out of a variable, or lay something over the page, and what that is.
  static const Map<String, String> unnamed = {
    'lib/common/basewidget/show_custom_snakbar_widget.dart#showOverlaySnackBar':
        'a short message over the page; it draws the CustomToast of the design system',
    'lib/features/health/health_home_screen.dart#build':
        'the tools of the health page out of a list; each of them has its row by its name',
    'lib/features/health/health_home_screen.dart#_buildSliverGrid':
        'the tools of the health page out of a list; each of them has its row by its name',
    'lib/features/splash/screens/splash_screen.dart#_showLaunchOverlay':
        'the moving picture the app opens with, LavkooLaunch; it belongs to SplashScreen',
  };

  static String? get drawsSections => 'SectionRenderer';
  static String? get router => 'RouterHelper';

  static String familyOf(String folder) => folder;

  static final Map<String, RegExp> holds = {
    'fields': RegExp(
        r'\b(?:CustomTextFieldWidget|TextField|TextFormField|LavkooSearchField|TypeAheadField|PinCodeTextField)\('),
    'lists': RegExp(
        r'\b(?:ListView|GridView|SliverList|SliverGrid|MasonryGridView|PaginatedListView|LavkooProductList|LavkooProducts|LavkooRail|LavkooPager)\b'),
    'charts': RegExp(r'\b(?:LineChart|BarChart|PieChart|SfCartesianChart)\('),
  };

  /// What the old look wore and the new one does not. Found by reading the pages that were composed anew beside those that
  /// were not. What the new kit itself uses is no mark: its letters (`textBold`), white and black, a colour of a brand.
  static final Map<String, RegExp> marks = {
    'old letters':
        RegExp(r'\b(?:titillium\w+|title(?:Regular|Header)|robotoBold)\b'),
    'old sizes': RegExp(r'\bDimensions\.(?:fontSize|radius|iconSize)\w+'),
    'colours of the old theme': RegExp(
        r'\bTheme\.of\(\w+\)\s*\.(?:primaryColor|cardColor|hintColor|highlightColor|disabledColor|dividerColor|'
        r'canvasColor|scaffoldBackgroundColor|colorScheme)\w*|\bBrandColors\.on\w+'),
    'colours by hand':
        RegExp(r'\bColors\.(?!transparent|white\b|black\b|of\b)\w+'),
    'picture files':
        RegExp(r'\b(?:Image\.asset|CustomAssetImageWidget|Lottie\.\w+)\('),
    'plain waiting': RegExp(
        r'\b(?:CircularProgressIndicator|LinearProgressIndicator|CustomLoaderWidget|SpinKit\w+)\('),
    'plain dialogs': RegExp(r'\b(?:Alert|Simple)?Dialog\('),
    'plain controls': RegExp(
        r'\b(?:Checkbox|CheckboxListTile|Switch|Radio|RadioListTile|PopupMenuButton|DropdownButton\w*|ElevatedButton|'
        r'Slider|ListTile|AppBar|CustomAppBar|SfDateRangePicker|show(?:Date|Time)Picker)(?:\.(?:adaptive|icon))?(?:<\w+>)?\('),
    'old shadows': RegExp(r'\bThemeShadow\.'),
  };
}
