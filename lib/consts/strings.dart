import 'package:emart/l10n/tr.dart';

const appName = "Ordbek";
/// The version the build was made from, passed by the build itself
/// (--dart-define=APP_VERSION=...), never typed in by hand.
const String appVersion =
    String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

/// Which build this is. Empty for the shop's normal build; the preview build
/// passes `--dart-define=APP_CHANNEL=supabase-preview`, and the splash says so.
/// It exists so the two builds on his phone can never be confused.
const String appChannel =
    String.fromEnvironment('APP_CHANNEL', defaultValue: '');
bool get isPreviewBuild => appChannel.isNotEmpty;
const credits = "@Abdelrahman Moataz";
String get email => tr("Email");
const emailHint = "admin@admin.com";
String get password => tr("Password");
String get retypePassword => tr("Retype Password");
String get name => tr("Name");
const nameHint = "Abd elrahman";
const passwordHint = "******";
String get forgetPassword => tr("Forget Password");
String get login => tr("Log in");
String get signup => tr("Sign up");
String get createNewAccount => tr("or, create a new account");
String get loginWith => tr("Log in with");
String get privacyPolicy => tr("PrivacyPolicy");
String get loggedIn => tr("Logged in successfully");
String get loggedOut => tr("Logged out successfully");
String get termsAndCon => tr("Terms and Conditions");
String get alreadyHaveAnAccount => tr("Already have an Account? ");

//home Strings
String get home => tr("Home");
String get category => tr("Category");
String get cart => tr("Cart");
String get account => tr("Account");

//home screen strings
String get searchAnyThing => tr("Search anything...");
String get todayDeal => tr("TodayDeal");
String get flashSale => tr("Flash sale");
String get topSellers => tr("Top Sellers");
String get brand => tr("Brand");
String get topCategories => tr("Top categories");
const womenDress = "Women Dress";
const girlsWatches = "Girls Watches";
const mobilePhone = "Mobile Phone";
const boysGlasses = "Boys Glasses";
const tShirts = "TShirts";
const girlsDress = "Girls Dress";
String get featuredProduct => tr("Featured Product");
String get featuresCategories => tr("Featured Categories");

//categories screen
String get categories => tr("Categories");
const superMarket = "Super Market";
const pharmacy = "Pharmacy";
const restaurants = "Restaurants";
const stationery = "Stationery";
const bakerySweets = "bakery & sweets";
const ride = "Ride";
const trainTickets = "Train Tickets";

//item details strings
String get video => tr("Video");
String get review => tr("Reviews");
String get sellerPolicy => tr("Seller Policy");
String get returnPolicy => tr("Return Policy");
String get productsYouMayLike => tr("Products You also May Like");
String get supportPolicy => tr("Support Policy");

//profile Strings
String get logout => tr("Log out");
String get wishList => tr("My WishList");
String get orders => tr("My orders");
String get messages => tr("Messages");
String get oldPass => tr("Old Password");
String get newPass => tr("New Password");

//payment method string
const paypal = "PayPay";
const visa = "Visa";
const cash = "cash";

//checkout strings
String get cashOnDelivery => tr("Cash on Delivery");
String get paymentStatusUnpaid => tr("Unpaid");
