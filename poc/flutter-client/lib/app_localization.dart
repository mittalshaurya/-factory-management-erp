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

  // Quality PDI source form
  'Pre-Dispatch Inspection Report (PDI)': 'डिस्पैच-पूर्व निरीक्षण रिपोर्ट (PDI)',
  'Inspection date (YYYY-MM-DD)': 'निरीक्षण दिनांक (YYYY-MM-DD)',
  'Customer name': 'ग्राहक का नाम',
  'Product name': 'उत्पाद का नाम',
  'Production date (YYYY-MM-DD)': 'उत्पादन दिनांक (YYYY-MM-DD)',
  'Dispatch date (YYYY-MM-DD)': 'डिस्पैच दिनांक (YYYY-MM-DD)',
  'Invoice number': 'इनवॉइस नंबर',
  'Truck number': 'ट्रक नंबर',
  'Box quality checks': 'बॉक्स गुणवत्ता जाँच',
  'Truck checks': 'ट्रक जाँच',
  'Production defect counts': 'उत्पादन दोषों की संख्या',
  'Damaged boxes': 'क्षतिग्रस्त बॉक्स',
  'Mixed / dirty boxes': 'मिश्रित / गंदे बॉक्स',
  'Bird-dropping contamination': 'पक्षियों की बीट से दूषण',
  'Wet boxes': 'गीले बॉक्स',
  'Truck cleanliness': 'ट्रक की सफाई',
  'Truck condition': 'ट्रक की स्थिति',
  'Truck dryness': 'ट्रक का सूखापन',
  'Vehicle suitability': 'वाहन की उपयुक्तता',
  'Box height': 'बॉक्स की ऊँचाई',
  'Tarpaulin condition': 'तिरपाल की स्थिति',
  'Ropes / strapping condition': 'रस्सी / स्ट्रैपिंग की स्थिति',
  'Rope length': 'रस्सी की लंबाई',
  'Not assessed': 'जाँच नहीं की गई',
  'Pass': 'पास',
  'Fail': 'फेल',
  'Critical': 'क्रिटिकल',
  'Major': 'मेजर',
  'Minor': 'माइनर',
  'Printing defect count': 'प्रिंटिंग दोष की संख्या',
  'Low bursting strength count': 'कम बर्स्टिंग स्ट्रेंथ की संख्या',
  'Dimension variation count': 'आयाम में बदलाव की संख्या',
  'Delamination count': 'डिलैमिनेशन की संख्या',
  'Overlapping flaps count': 'फ्लैप ओवरलैप की संख्या',
  'Off register die cutting count': 'ऑफ-रजिस्टर डाई कटिंग की संख्या',
  'Mixed boxes count': 'मिश्रित बॉक्स की संख्या',
  'Improper creasing count': 'गलत क्रीज़िंग की संख्या',
  'Less flute height count': 'कम फ्लूट ऊँचाई की संख्या',
  'Partition plate dimension deviation count': 'पार्टिशन / प्लेट आयाम विचलन की संख्या',
  'Off centered printing count': 'ऑफ-सेंटर प्रिंटिंग की संख्या',
  'Colour or shade variation count': 'रंग / शेड में बदलाव की संख्या',
  'Transit scratching count': 'ट्रांजिट में खरोंच की संख्या',
  'Dirty boxes count': 'गंदे बॉक्स की संख्या',
  'Customer': 'ग्राहक',
  'Product': 'उत्पाद',
  'Production date': 'उत्पादन दिनांक',
  'Dispatch date': 'डिस्पैच दिनांक',
  'Truck': 'ट्रक',
  'Vehicle checks': 'वाहन जाँच',
  'Total': 'कुल',

  'Printing defect': 'प्रिंटिंग दोष',
  'Low bursting strength': 'कम बर्स्टिंग स्ट्रेंथ',
  'Dimension variation': 'आयाम में बदलाव',
  'Delamination': 'डिलैमिनेशन',
  'Overlapping flaps': 'फ्लैप ओवरलैप',
  'Off register die cutting': 'ऑफ-रजिस्टर डाई कटिंग',
  'Mixed boxes': 'मिश्रित बॉक्स',
  'Improper creasing': 'गलत क्रीज़िंग',
  'Less flute height': 'कम फ्लूट ऊँचाई',
  'Partition plate dimension deviation': 'पार्टिशन / प्लेट आयाम विचलन',
  'Off centered printing': 'ऑफ-सेंटर प्रिंटिंग',
  'Colour or shade variation': 'रंग / शेड में बदलाव',
  'Transit scratching': 'ट्रांजिट में खरोंच',
  'Dirty boxes': 'गंदे बॉक्स',
};
