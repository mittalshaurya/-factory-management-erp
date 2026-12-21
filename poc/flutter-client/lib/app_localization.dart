import 'package:flutter/material.dart';

class AppLocaleController extends ChangeNotifier {
  Locale _locale = const Locale('en');
  Locale get locale => _locale;

  void setLocale(Locale value) {
    if (value.languageCode != 'en' && value.languageCode != 'hi') return;
    final next = Locale(value.languageCode);
    if (next == _locale) return;
    _locale = next;
    notifyListeners();
  }
}

class AppLocaleScope extends InheritedWidget {
  const AppLocaleScope({required this.controller, required super.child, super.key});
  final AppLocaleController controller;

  static AppLocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    assert(scope != null, 'AppLocaleScope is missing from the widget tree.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(AppLocaleScope oldWidget) => controller != oldWidget.controller;
}

String appText(Locale locale, String english, String hindi) =>
    locale.languageCode == 'hi' ? hindi : english;

String localizedText(Locale locale, String english) =>
    locale.languageCode == 'hi' ? (_hindi[english] ?? english) : english;

String tr(BuildContext context, String english) =>
    localizedText(Localizations.localeOf(context), english);

class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppLocaleScope.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => PopupMenuButton<Locale>(
        tooltip: tr(context, 'Change language'),
        onSelected: controller.setLocale,
        itemBuilder: (_) => const <PopupMenuEntry<Locale>>[
          PopupMenuItem(value: Locale('en'), child: Text('English')),
          PopupMenuItem(value: Locale('hi'), child: Text('हिन्दी')),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(controller.locale.languageCode == 'hi' ? 'हिन्दी' : 'EN'),
        ),
      ),
    );
  }
}

const Map<String, String> _hindi = <String, String>{
  "Select an employee.": "कर्मचारी चुनें।",
  "QR scanner and print tools": "QR स्कैनर और प्रिंट टूल",
  "Create employee logins, disable or enable access, and reset passwords.": "कर्मचारी लॉगिन बनाएँ, पहुँच सक्रिय या निष्क्रिय करें और पासवर्ड रीसेट करें।",
  "Employee, account and today’s attendance totals.": "कर्मचारी, खाते और आज की उपस्थिति का सारांश।",
  'Employee': 'कर्मचारी',
  'Estimated payable amount': 'अनुमानित देय राशि',
  'As of': 'दिनांक',
  'Calculation: daily wage × (Present days + Paid Leave days + 0.5 × Half Day count). Absent days contribute zero. This is only a preview; it does not process payments or statutory payroll.': 'गणना: दैनिक वेतन × (उपस्थित दिन + सवेतन अवकाश + आधे दिन की संख्या का 0.5 गुना)। अनुपस्थित दिनों का योगदान शून्य है। यह केवल पूर्वावलोकन है; इससे भुगतान या वैधानिक पेरोल संसाधित नहीं होता।',

  'Recent scans': 'हाल के स्कैन',
  'Factory ERP': 'फैक्टरी ERP',
  'Administration': 'प्रशासन',
  'Proof-of-concept tools': 'प्रूफ-ऑफ़-कॉन्सेप्ट टूल',
  'Change your password': 'अपना पासवर्ड बदलें',
  'Your account must use a new password before you can continue. Use at least 14 characters.': 'जारी रखने से पहले आपको नया पासवर्ड सेट करना होगा। कम से कम 14 अक्षरों का उपयोग करें।',
  'Enable account': 'खाता सक्रिय करें',
  'Disable account': 'खाता निष्क्रिय करें',
  'Restore employee': 'कर्मचारी बहाल करें',
  'Archive employee': 'कर्मचारी संग्रहित करें',
  'Enter the employee name.': 'कर्मचारी का नाम दर्ज करें।',
  'Enter the designation.': 'पद दर्ज करें।',
  'Enter a valid email address.': 'मान्य ईमेल पता दर्ज करें।',
  'Employee & User Management · Client POC': 'कर्मचारी एवं उपयोगकर्ता प्रबंधन · क्लाइंट POC',
  'Employee & User Management': 'कर्मचारी एवं उपयोगकर्ता प्रबंधन',
  'Employee directory': 'कर्मचारी सूची',
  'Change language': 'भाषा बदलें',
  'Add employee': 'कर्मचारी जोड़ें',
  'Search name or employee code': 'नाम या कर्मचारी कोड खोजें',
  'Search': 'खोजें',
  'Show archived employees': 'संग्रहित कर्मचारियों को दिखाएँ',
  'records': 'रिकॉर्ड',
  'Retry': 'पुनः प्रयास करें',
  'No employees match this search.': 'इस खोज से कोई कर्मचारी नहीं मिला।',
  'Restore employee?': 'कर्मचारी बहाल करें?',
  'Archive employee?': 'कर्मचारी संग्रहित करें?',
  'This restores the employee record. Login access and old QR codes remain disabled and must be managed separately.': 'इससे कर्मचारी रिकॉर्ड बहाल होगा। लॉगिन और पुराने QR कोड निष्क्रिय रहेंगे; उन्हें अलग से प्रबंधित करना होगा।',
  'Cancel': 'रद्द करें',
  'Restore': 'बहाल करें',
  'Archive': 'संग्रहित करें',
  'My profile': 'मेरी प्रोफ़ाइल',
  'Employee profile': 'कर्मचारी प्रोफ़ाइल',
  'Daily-wage preview': 'दैनिक वेतन पूर्वावलोकन',
  'Employee QR': 'कर्मचारी QR',
  'Edit employee': 'कर्मचारी संपादित करें',
  'No employee profile found.': 'कर्मचारी प्रोफ़ाइल नहीं मिली।',
  'Daily-wage history': 'दैनिक वेतन इतिहास',
  'Employee code': 'कर्मचारी कोड',
  'Full name': 'पूरा नाम',
  'Designation': 'पद',
  'Department': 'विभाग',
  'Select a department.': 'विभाग चुनें।',
  'Joining date': 'जॉइनिंग तारीख',
  'Phone (optional)': 'फ़ोन (वैकल्पिक)',
  'Email (optional)': 'ईमेल (वैकल्पिक)',
  'Address (optional)': 'पता (वैकल्पिक)',
  'Daily wage update (optional)': 'दैनिक वेतन संशोधन (वैकल्पिक)',
  'Initial daily wage (optional)': 'प्रारंभिक दैनिक वेतन (वैकल्पिक)',
  'Daily wage in ₹': '₹ में दैनिक वेतन',
  'Leave blank to keep current wage': 'वर्तमान वेतन रखने के लिए खाली छोड़ें',
  'Leave blank if not set yet': 'अभी तय न होने पर खाली छोड़ें',
  'Wage effective from': 'वेतन लागू होने की तारीख',
  'Save changes': 'बदलाव सहेजें',
  'Create employee': 'कर्मचारी बनाएँ',
  'Enable account?': 'खाता सक्रिय करें?',
  'Disable account?': 'खाता निष्क्रिय करें?',
  'The user will be able to sign in again.': 'उपयोगकर्ता फिर से साइन इन कर सकेगा।',
  'The user will be signed out and will no longer be able to access the ERP.': 'उपयोगकर्ता साइन आउट हो जाएगा और ERP का उपयोग नहीं कर सकेगा।',
  'Enable': 'सक्रिय करें',
  'Disable': 'निष्क्रिय करें',
  'Account administration': 'खाता प्रबंधन',
  'Refresh': 'रीफ़्रेश',
  'Create employee login': 'कर्मचारी लॉगिन बनाएँ',
  'No user accounts found.': 'कोई उपयोगकर्ता खाता नहीं मिला।',
  'Enabled': 'सक्रिय',
  'Disabled': 'निष्क्रिय',
  'No employee': 'कोई कर्मचारी नहीं',
  'Reset password': 'पासवर्ड रीसेट करें',
  'Create login': 'लॉगिन बनाएँ',
  'Active employee': 'सक्रिय कर्मचारी',
  'Username': 'उपयोगकर्ता नाम',
  'Enter a username.': 'उपयोगकर्ता नाम दर्ज करें।',
  'Initial password (14+ characters)': 'प्रारंभिक पासवर्ड (14+ अक्षर)',
  'Use at least 14 characters.': 'कम से कम 14 अक्षरों का उपयोग करें।',
  'New employee accounts use the EMPLOYEE role and must change this password at first sign-in.': 'नए कर्मचारी खातों में EMPLOYEE भूमिका होगी और पहले साइन-इन पर पासवर्ड बदलना होगा।',
  'Create account': 'खाता बनाएँ',
  'Reset account password': 'खाते का पासवर्ड रीसेट करें',
  'New temporary password': 'नया अस्थायी पासवर्ड',
  'Attendance register': 'उपस्थिति रजिस्टर',
  'Previous month': 'पिछला महीना',
  'Next month': 'अगला महीना',
  'No attendance records for this month.': 'इस महीने का कोई उपस्थिति रिकॉर्ड नहीं है।',
  'Correct attendance': 'उपस्थिति सुधारें',
  'Record attendance': 'उपस्थिति दर्ज करें',
  'My attendance': 'मेरी उपस्थिति',
  'No attendance entries for this month.': 'इस महीने की कोई उपस्थिति प्रविष्टि नहीं है।',
  'Attendance cannot be earlier than the joining date.': 'उपस्थिति की तारीख जॉइनिंग तारीख से पहले नहीं हो सकती।',
  'Attendance date': 'उपस्थिति की तारीख',
  'Attendance status': 'उपस्थिति की स्थिति',
  'Note (optional)': 'टिप्पणी (वैकल्पिक)',
  'Only past and current dates on or after the employee joining date are accepted. The API checks this again.': 'केवल कर्मचारी की जॉइनिंग तारीख से लेकर आज तक की तारीखें स्वीकार की जाती हैं। API भी इसकी जाँच करता है।',
  'Corrections update the existing entry and are audit-recorded by the server.': 'सुधार मौजूदा प्रविष्टि को अपडेट करते हैं और सर्वर में उनका ऑडिट रिकॉर्ड बनता है।',
  'Save correction': 'सुधार सहेजें',
  'Save attendance': 'उपस्थिति सहेजें',
  'Preview month': 'महीने का पूर्वावलोकन',
  'Select an employee to calculate a wage preview.': 'वेतन पूर्वावलोकन के लिए कर्मचारी चुनें।',
  'Present': 'उपस्थित',
  'Absent': 'अनुपस्थित',
  'Paid Leave': 'सवेतन अवकाश',
  'Half Day': 'आधा दिन',
  'Revoke employee QR?': 'कर्मचारी का QR रद्द करें?',
  'The current QR will stop resolving and cannot be used to identify this employee.': 'मौजूदा QR का उपयोग कर्मचारी की पहचान के लिए नहीं किया जा सकेगा।',
  'Revoke QR': 'QR रद्द करें',
  'Opaque identifier only. Employee access is verified by the ERP API.': 'इसमें केवल गुप्त पहचान कोड है। कर्मचारी की पहुँच ERP API से सत्यापित होती है।',
  'No active QR is currently issued.': 'अभी कोई सक्रिय QR जारी नहीं है।',
  'Issue QR': 'QR जारी करें',
  'Print employee QR': 'कर्मचारी QR प्रिंट करें',
  'Reissue QR': 'QR दोबारा जारी करें',
  'Admin summary': 'प्रशासक सारांश',
  'Refresh summary': 'सारांश रीफ़्रेश करें',
  'No summary is available.': 'कोई सारांश उपलब्ध नहीं है।',
  'Active employees': 'सक्रिय कर्मचारी',
  'Archived employees': 'संग्रहित कर्मचारी',
  'Enabled accounts': 'सक्रिय खाते',
  "Today's attendance": 'आज की उपस्थिति',
  'Attendance counts are for the factory business date. This summary is read from the secured API.': 'उपस्थिति की गणना फैक्टरी की कार्य-तारीख के अनुसार है। यह सारांश सुरक्षित API से लिया गया है।',
  'QR & POC tools': 'QR और POC टूल',
  'Android phone camera': 'Android फ़ोन कैमरा',
  'External USB handheld scanner': 'बाहरी USB हैंडहेल्ड स्कैनर',
  'Camera capture is a separate Android scanning path.': 'कैमरे से स्कैन करना Android का अलग तरीका है।',
  'Windows input uses a focused text field and USB HID keyboard-wedge input.': 'Windows पर स्कैन के लिए चुने गए टेक्स्ट फ़ील्ड और USB HID कीबोर्ड इनपुट का उपयोग होता है।',
  'The code path is implemented. Physical scanner configuration and device verification are intentionally deferred.': 'कोड तैयार है। भौतिक स्कैनर की सेटिंग और डिवाइस जाँच जानबूझकर बाद के लिए रखी गई है।',
  'No scans in this session.': 'इस सत्र में कोई स्कैन नहीं हुआ।',
  'Factory API address': 'फैक्टरी API पता',
  'Enter the factory API address.': 'फैक्टरी API पता दर्ज करें।',
  'Password': 'पासवर्ड',
  'Enter your username.': 'अपना उपयोगकर्ता नाम दर्ज करें।',
  'Enter your password.': 'अपना पासवर्ड दर्ज करें।',
  'Sign in': 'साइन इन करें',
  'Use HTTPS for a factory-network API address. Plain HTTP is accepted only for local development on this device.': 'फैक्टरी नेटवर्क API पते के लिए HTTPS का उपयोग करें। साधारण HTTP केवल इस डिवाइस पर स्थानीय विकास के लिए स्वीकार है।',
  'Current password': 'वर्तमान पासवर्ड',
  'Enter your current password.': 'अपना वर्तमान पासवर्ड दर्ज करें।',
  'New password': 'नया पासवर्ड',
  'Confirm new password': 'नए पासवर्ड की पुष्टि करें',
  'The passwords do not match.': 'दोनों पासवर्ड मेल नहीं खाते।',
  'Update password': 'पासवर्ड अपडेट करें',
  'Role': 'भूमिका',
  'Welcome': 'स्वागत है',
  'Sign out': 'साइन आउट',
  'My employee profile': 'मेरी कर्मचारी प्रोफ़ाइल',
  'View the employee record linked to this login.': 'इस लॉगिन से जुड़ा कर्मचारी रिकॉर्ड देखें।',
  'View your monthly attendance history.': 'अपना मासिक उपस्थिति इतिहास देखें।',
  'Record attendance and correct existing entries.': 'उपस्थिति दर्ज करें और मौजूदा प्रविष्टियाँ सुधारें।',
  'View attendance records by month.': 'महीने के अनुसार उपस्थिति रिकॉर्ड देखें।',
  'Preview monthly attendance-based wages; no payments are processed.': 'मासिक उपस्थिति के आधार पर वेतन देखें; कोई भुगतान नहीं किया जाता।',
  'Employee, account and today\'s attendance totals.': 'कर्मचारी, खाते और आज की उपस्थिति का सारांश।',
  'Search and view active or archived employee records.': 'सक्रिय या संग्रहित कर्मचारी रिकॉर्ड खोजें और देखें।',
  'Resolve employee QR codes and open the print tools.': 'कर्मचारी QR की जाँच करें और प्रिंट टूल खोलें।',
  'This POC reads employee data from the secured API. Client devices do not connect directly to PostgreSQL.': 'यह POC कर्मचारी डेटा सुरक्षित API से पढ़ता है। क्लाइंट डिवाइस सीधे PostgreSQL से नहीं जुड़ते।',
  'Sample data only. No employee data, login credentials or production tokens are stored.': 'केवल नमूना डेटा। कर्मचारी डेटा, लॉगिन पासवर्ड या प्रोडक्शन टोकन संग्रहीत नहीं होते।',

  'Masters & Warehouse': 'मास्टर डेटा एवं वेयरहाउस',
  'Master Data & Warehouse Foundation': 'मास्टर डेटा एवं वेयरहाउस आधार',
  'Manage units, item masters, unit conversions and storage locations.': 'माप इकाइयाँ, वस्तु मास्टर, इकाई रूपांतरण और भंडारण स्थान प्रबंधित करें।',
  'Manage units, items, unit conversions and storage locations. No stock quantities or movements are recorded here.': 'माप इकाइयाँ, वस्तुएँ, इकाई रूपांतरण और भंडारण स्थान प्रबंधित करें। यहाँ स्टॉक मात्रा या आवागमन दर्ज नहीं होता।',
  'Units': 'माप इकाइयाँ',
  'Items': 'वस्तुएँ',
  'Locations': 'स्थान',
  'Add unit': 'माप इकाई जोड़ें',
  'Edit unit': 'माप इकाई संपादित करें',
  'Unit code': 'इकाई कोड',
  'Display name': 'प्रदर्शित नाम',
  'Decimal places': 'दशमलव स्थान',
  'Active': 'सक्रिय',
  'Inactive': 'निष्क्रिय',
  'Enter a unit code.': 'इकाई कोड दर्ज करें।',
  'Enter a unit name.': 'इकाई का नाम दर्ज करें।',
  'Save': 'सहेजें',
  'Cancel': 'रद्द करें',
  'No units have been configured.': 'अभी कोई माप इकाई निर्धारित नहीं है।',
  'Units could not be loaded.': 'माप इकाइयाँ लोड नहीं हो सकीं।',
  'Add item': 'वस्तु जोड़ें',
  'Edit item': 'वस्तु संपादित करें',
  'Item code': 'वस्तु कोड',
  'Item name': 'वस्तु का नाम',
  'Category (descriptive)': 'श्रेणी (वर्णनात्मक)',
  'Base unit': 'आधार इकाई',
  'Specification notes': 'विशिष्टता संबंधी टिप्पणियाँ',
  'Create an active unit before adding an item.': 'वस्तु जोड़ने से पहले एक सक्रिय माप इकाई बनाएँ।',
  'Enter an item code.': 'वस्तु कोड दर्ज करें।',
  'Enter an item name.': 'वस्तु का नाम दर्ज करें।',
  'Select an active base unit.': 'एक सक्रिय आधार इकाई चुनें।',
  'No item masters have been configured.': 'अभी कोई वस्तु मास्टर निर्धारित नहीं है।',
  'Items could not be loaded.': 'वस्तुएँ लोड नहीं हो सकीं।',
  'Item actions': 'वस्तु के विकल्प',
  'Unit conversions': 'इकाई रूपांतरण',
  'Add conversion': 'रूपांतरण जोड़ें',
  'Conversions to base unit': 'आधार इकाई में रूपांतरण',
  'Enter a positive factor with up to six decimal places.': 'छह दशमलव स्थानों तक का धनात्मक गुणक दर्ज करें।',
  'Select a unit.': 'एक इकाई चुनें।',
  'Base unit conversion is fixed at 1.000000.': 'आधार इकाई का रूपांतरण 1.000000 पर स्थिर है।',
  'Fixed': 'स्थिर',
  'to base unit': 'आधार इकाई में',
  'The base-unit conversion is fixed and cannot be edited or removed. Alternate conversions are item-specific.': 'आधार इकाई का रूपांतरण स्थिर है और इसे संपादित या हटाया नहीं जा सकता। अन्य रूपांतरण प्रत्येक वस्तु के लिए अलग हैं।',
  'There are no unused active units available for this item.': 'इस वस्तु के लिए कोई अप्रयुक्त सक्रिय इकाई उपलब्ध नहीं है।',
  'Conversions could not be loaded.': 'रूपांतरण लोड नहीं हो सके।',
  'Location type (descriptive)': 'स्थान का प्रकार (वर्णनात्मक)',
  'Parent location (optional)': 'मूल स्थान (वैकल्पिक)',
  'No parent location': 'कोई मूल स्थान नहीं',
  'Description (optional)': 'विवरण (वैकल्पिक)',
  'Add location': 'स्थान जोड़ें',
  'Edit location': 'स्थान संपादित करें',
  'Location code': 'स्थान कोड',
  'Location name': 'स्थान का नाम',
  'Enter a location code.': 'स्थान कोड दर्ज करें।',
  'Enter a location name.': 'स्थान का नाम दर्ज करें।',
  'Enter a location type.': 'स्थान का प्रकार दर्ज करें।',
  'No storage locations have been configured.': 'अभी कोई भंडारण स्थान निर्धारित नहीं है।',
  'Locations could not be loaded.': 'स्थान लोड नहीं हो सके।',
};
