import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as material;

void main() => runApp(const FactoryErpApp());

// Keep the client bilingual without adding a runtime translation service or
// changing approved ERP data. Dynamic values and unknown labels remain intact.
const _hindiUi = <String, String>{
  'Machine reference': 'मशीन संदर्भ',
  'Shift reference': 'शिफ्ट संदर्भ',
  'Input quantity': 'इनपुट मात्रा',
  'Wastage quantity': 'अपव्यय मात्रा',
  'Defect reference': 'दोष संदर्भ',
  'Quality hold reference (optional)': 'गुणवत्ता होल्ड संदर्भ (वैकल्पिक)',
  'Affected quantity': 'प्रभावित मात्रा',
  'Pass number': 'चरण संख्या',
  'Quality disposition reference (optional)': 'गुणवत्ता निस्तारण संदर्भ (वैकल्पिक)',
  'Interval days (1–3650)': 'अंतराल दिन (1–3650)',
  'Schedule active': 'अनुसूची सक्रिय',

  'Production job-card ID': 'उत्पादन जॉब कार्ड ID',
  'Destination job-card ID': 'गंतव्य जॉब कार्ड ID',
  'Transfer quantity': 'स्थानांतरण मात्रा',
  'Unit': 'इकाई',
  'Reason': 'कारण',
  'Supplier code': 'आपूर्तिकर्ता कोड',
  'Supplier ID': 'आपूर्तिकर्ता ID',
  'Purchase order lines (one per line: category | item ID | description | unit ID | ordered quantity | unit rate | currency code)': 'खरीद ऑर्डर लाइनें (प्रति पंक्ति: श्रेणी | आइटम ID | विवरण | इकाई ID | ऑर्डर मात्रा | दर | मुद्रा कोड)',
  'Purchase order ID': 'खरीद ऑर्डर ID',
  'Supplier document number': 'आपूर्तिकर्ता दस्तावेज़ संख्या',
  'Receipt lines (one per line: purchase order line ID | received quantity)': 'प्राप्ति लाइनें (प्रति पंक्ति: खरीद ऑर्डर लाइन ID | प्राप्त मात्रा)',

  'Dispatch shipment ID': 'डिस्पैच शिपमेंट ID',
  'Box codes (one per line)': 'बॉक्स कोड (प्रति पंक्ति एक)',

  'Dispatch request reference': 'डिस्पैच अनुरोध संदर्भ',
  'Delivery outcome': 'डिलीवरी परिणाम',
  'Delivered quantity': 'डिलीवर की गई मात्रा',
  'Customer confirmer': 'ग्राहक पुष्टि करने वाला',
  'Customer findings': 'ग्राहक निष्कर्ष',
  'Customer return reference': 'ग्राहक वापसी संदर्भ',
  'Disposition (REDELIVER / CREDIT)': 'निस्तारण (REDELIVER / CREDIT)',
  'Accounted quantity': 'समायोजित मात्रा',
  'Reviewed evidence reference': 'समीक्षित साक्ष्य संदर्भ',

  'Batch reference': 'बैच संदर्भ',
  'Production job card reference': 'उत्पादन जॉब कार्ड संदर्भ',
  'Warehouse location ID': 'गोदाम स्थान ID',
  'Box count': 'बॉक्स संख्या',

  'Specification code': 'विनिर्देश कोड',
  'Specification name': 'विनिर्देश नाम',
  'Specification attributes (JSON)': 'विनिर्देश विशेषताएँ (JSON)',
  'Change reason': 'परिवर्तन का कारण',
  'Box specification ID': 'बॉक्स विनिर्देश ID',
  'Finished good item ID': 'तैयार माल आइटम ID',
  'Bill of materials (JSON)': 'सामग्री सूची (JSON)',

  'Warehouse inward ID': 'गोदाम आवक ID',
  'Inward disposition (ACCEPT / HOLD / REJECT)': 'आवक निस्तारण (ACCEPT / HOLD / REJECT)',
  'Accepted quantity': 'स्वीकृत मात्रा',
  'Warehouse finished box ID': 'गोदाम तैयार बॉक्स ID',
  'Finished box disposition (APPROVED / HELD / REJECTED)': 'तैयार बॉक्स निस्तारण (APPROVED / HELD / REJECTED)',
  'Warehouse customer return receipt ID': 'गोदाम ग्राहक वापसी प्राप्ति ID',
  'Customer return disposition (APPROVED / HELD / REJECTED)': 'ग्राहक वापसी निस्तारण (APPROVED / HELD / REJECTED)',

  'Machine ID': 'मशीन ID',
  'Schedule ID': 'अनुसूची ID',
  'Schedule title': 'अनुसूची शीर्षक',
  'Instructions': 'निर्देश',
  'Interval days': 'अंतराल (दिन)',
  'Next due date': 'अगली नियत तारीख',
  'Inspection result (PASS / FAIL)': 'निरीक्षण परिणाम (PASS / FAIL)',
  'Inspection notes': 'निरीक्षण टिप्पणी',

  'Sales order number': 'बिक्री ऑर्डर संख्या',
  'Sales group': 'बिक्री समूह',
  'Box specification version reference': 'बॉक्स विनिर्देश संस्करण संदर्भ',
  'Quantity unit reference': 'मात्रा इकाई संदर्भ',
  'Due date': 'नियत तारीख',
  'Planned shipment quantity': 'नियोजित शिपमेंट मात्रा',

  'Technician employee reference': 'तकनीशियन कर्मचारी संदर्भ',
  'Spare part reel reference': 'स्पेयर पार्ट रील संदर्भ',
  'Warehouse location reference': 'गोदाम स्थान संदर्भ',
  'FIFO override reason': 'FIFO ओवरराइड कारण',
  'Operational result (PASS / FAIL)': 'संचालन परिणाम (PASS / FAIL)',
  'Test note': 'परीक्षण टिप्पणी',

  'Customer category': 'ग्राहक श्रेणी',
  'Active': 'सक्रिय',
  'Inactive': 'निष्क्रिय',
  'Category': 'श्रेणी',

  'Challan date': 'चालान तारीख',

  'Customer name': 'ग्राहक का नाम',
  'Customer reference': 'ग्राहक संदर्भ',
  'Billing address': 'बिलिंग पता',
  'Delivery address': 'डिलीवरी पता',
  'Assigned technician': 'नियुक्त तकनीशियन',
  'Repair start date': 'मरम्मत प्रारंभ तिथि',
  'Repair job reference': 'मरम्मत कार्य संदर्भ',
  'Part reference': 'पुर्जा संदर्भ',
  'Quantity used': 'उपयोग की गई मात्रा',

  'Factory ERP': 'फैक्टरी ERP',
  'Sign in': 'साइन इन',
  'Sign-in integration pending verification': 'साइन-इन एकीकरण का सत्यापन बाकी है',
  'Authentication is not connected. Credentials will not be submitted or stored.': 'प्रमाणीकरण जुड़ा नहीं है। लॉगिन विवरण न भेजे जाएंगे, न सहेजे जाएंगे।',
  'Employee ID or username': 'कर्मचारी आईडी या उपयोगकर्ता नाम',
  'Available after authentication is connected.': 'प्रमाणीकरण जुड़ने के बाद उपलब्ध होगा।',
  'Password': 'पासवर्ड',
  'Credentials cannot be entered in this preview.': 'इस पूर्वावलोकन में लॉगिन विवरण दर्ज नहीं किए जा सकते।',
  'Close': 'बंद करें',
  'Continue': 'आगे बढ़ें',
  'Backend connection not verified': 'बैकएंड कनेक्शन सत्यापित नहीं है',
  'Connection status': 'कनेक्शन स्थिति',
  'FACTORY WORKSPACE': 'फैक्टरी कार्यक्षेत्र',
  'Good day.': 'नमस्कार।',
  'Choose a department workspace to continue.': 'आगे बढ़ने के लिए विभाग का कार्यक्षेत्र चुनें।',
  'MY OPERATIONS': 'मेरे कार्य',
  'Assigned work': 'सौंपे गए कार्य',
  'Tasks assigned to the signed-in employee.': 'साइन-इन कर्मचारी को सौंपे गए कार्य।',
  'Pending actions': 'लंबित कार्रवाइयाँ',
  'Actions awaiting the employee or department.': 'कर्मचारी या विभाग की प्रतीक्षा में कार्रवाइयाँ।',
  'Recent activity': 'हाल की गतिविधियाँ',
  'Recent records and updates the employee can access.': 'कर्मचारी के लिए उपलब्ध हाल के रिकॉर्ड और अपडेट।',
  'Available after sign-in and permission checks.': 'साइन-इन और अनुमति जाँच के बाद उपलब्ध होगा।',
  'WORKSPACES': 'कार्यस्थल',
  'This is the frontend workspace shell. Live data, sign-in and write actions remain unavailable. All departments are visible for preview only; after sign-in, server-provided role and department permissions will determine workspace and action access. This preview does not grant access.': 'यह केवल फ्रंटएंड कार्यक्षेत्र का पूर्वावलोकन है। लाइव डेटा, साइन-इन और रिकॉर्ड बदलने की कार्रवाइयाँ उपलब्ध नहीं हैं। सभी विभाग केवल पूर्वावलोकन के लिए दिखते हैं; साइन-इन के बाद सर्वर की भूमिका और विभाग अनुमतियाँ पहुँच तय करेंगी। यह पूर्वावलोकन पहुँच प्रदान नहीं करता।',
  'My Operations': 'मेरे कार्य',
  'Sales': 'बिक्री',
  'Purchases': 'खरीद',
  'Warehouse': 'गोदाम',
  'Production': 'उत्पादन',
  'Quality': 'गुणवत्ता',
  'Maintenance': 'रखरखाव',
  'Dispatch': 'डिस्पैच',
  'Employees & Users': 'कर्मचारी और उपयोगकर्ता',
  'Management Insights': 'प्रबंधन जानकारी',
  'Home': 'होम',
  'Modules': 'मॉड्यूल',
  'Your assigned work and pending actions.': 'आपको सौंपे गए कार्य और लंबित कार्रवाइयाँ।',
  'Customer orders and sales workflows.': 'ग्राहक ऑर्डर और बिक्री प्रक्रियाएँ।',
  'Purchase orders and goods receipts.': 'खरीद ऑर्डर और माल प्राप्ति।',
  'Stock, locations, movements and allocation.': 'स्टॉक, स्थान, आवागमन और आवंटन।',
  'Job cards, stages and work in progress.': 'जॉब कार्ड, चरण और प्रगतिरत कार्य।',
  'Inspections, findings and dispositions.': 'निरीक्षण, निष्कर्ष और निस्तारण।',
  'Repairs, parts and machine readiness.': 'मरम्मत, पुर्जे और मशीन की तैयारी।',
  'Shipment preparation and dispatch checks.': 'शिपमेंट तैयारी और डिस्पैच जाँच।',
  'Employee records, attendance and account administration.': 'कर्मचारी रिकॉर्ड, उपस्थिति और खाता प्रबंधन।',
  'Authorised operational summaries.': 'अधिकृत संचालन सारांश।',
  'Backend integration pending verification': 'बैकएंड एकीकरण का सत्यापन बाकी है',
  'Live department data and all write actions remain unavailable until the API and permissions are verified.': 'API और अनुमतियों का सत्यापन होने तक विभागीय लाइव डेटा और रिकॉर्ड बदलने की कार्रवाइयाँ उपलब्ध नहीं होंगी।',
  'New draft': 'नया ड्राफ्ट',
  'Discard': 'रद्द करें',
  'Review draft': 'ड्राफ्ट की समीक्षा करें',
  'Review loading draft': 'लोडिंग ड्राफ्ट की समीक्षा करें',
  'Not submitted': 'जमा नहीं किया गया',
  'This is a preview only. No ERP record has been created.': 'यह केवल पूर्वावलोकन है। ERP में कोई रिकॉर्ड नहीं बनाया गया है।',
  'Done': 'पूर्ण',
  'Clear filters': 'फ़िल्टर हटाएँ',
  'Page guide': 'पृष्ठ मार्गदर्शिका',
  'Hide page guide': 'मार्गदर्शिका छिपाएँ',
  'Page structure': 'पृष्ठ संरचना',
  'Page details': 'पृष्ठ विवरण',
  'Search item or source reference': 'आइटम या स्रोत संदर्भ खोजें',
  'Movement type': 'आवागमन का प्रकार',
  'All movements': 'सभी आवागमन',
  'Inward': 'आवक',
  'Issue': 'जारी',
  'Stock movement ledger': 'स्टॉक आवागमन लेजर',
  'No stock movements loaded': 'स्टॉक आवागमन लोड नहीं हुआ',
  'Stock Overview': 'स्टॉक अवलोकन',
  'Stock Ledger': 'स्टॉक लेजर',
  'Inward & Issue': 'आवक और जारी',
  'Material Inward': 'सामग्री आवक',
  'Material Issue': 'सामग्री जारी',
  'Transfers': 'स्थानांतरण',
  'Reservations': 'आरक्षण',
  'Finished Box Allocation': 'तैयार बॉक्स आवंटन',
  'Finished Box Storage': 'तैयार बॉक्स भंडारण',
  'Customer Return Receipts': 'ग्राहक वापसी प्राप्ति',
  'Overview': 'अवलोकन',
  'Suppliers': 'आपूर्तिकर्ता',
  'Purchase Orders': 'खरीद ऑर्डर',
  'Goods Receipts': 'माल प्राप्ति',
  'Customers': 'ग्राहक',
  'Box Specifications': 'बॉक्स विनिर्देश',
  'Production Mappings': 'उत्पादन मैपिंग',
  'Customer Orders': 'ग्राहक ऑर्डर',
  'Dispatch Requests': 'डिस्पैच अनुरोध',
  'Customer Delivery Confirmations': 'ग्राहक डिलीवरी पुष्टि',
  'Customer Returns': 'ग्राहक वापसी',
  'Customer Return Resolutions': 'ग्राहक वापसी समाधान',
  'Job Cards': 'जॉब कार्ड',
  'Stage Board': 'उत्पादन चरण बोर्ड',
  'WIP & Output': 'प्रगतिरत कार्य और उत्पादन',
  'Work in Progress': 'प्रगतिरत कार्य',
  'Corrugated WIP': 'नालीदार बोर्ड WIP',
  'Production Output': 'उत्पादन मात्रा',
  'Rework': 'पुनःकार्य',
  'Inward Inspections': 'आवक निरीक्षण',
  'Finished Box Inspections': 'तैयार बॉक्स निरीक्षण',
  'Customer Return Inspections': 'ग्राहक वापसी निरीक्षण',
  'Inspection Reports': 'निरीक्षण रिपोर्ट',
  'Findings': 'निष्कर्ष',
  'Dispositions': 'निस्तारण',
  'Special Attention': 'विशेष ध्यान',
  'Breakdowns': 'मशीन खराबी',
  'Repair Jobs': 'मरम्मत कार्य',
  'Parts Usage': 'पुर्जों का उपयोग',
  'Operational Tests': 'संचालन परीक्षण',
  'Preventive Schedules': 'निवारक रखरखाव अनुसूची',
  'Preventive Inspections': 'निवारक निरीक्षण',
  'Shipment Queue': 'शिपमेंट कतार',
  'Pre-dispatch Inspection': 'डिस्पैच-पूर्व निरीक्षण',
  'Loading & Challan': 'लोडिंग और चालान',
  'Loading Manifest': 'लोडिंग सूची',
  'Challan Register': 'चालान रजिस्टर',
  'Transport Updates': 'परिवहन अपडेट',
  'Delivery Confirmation': 'डिलीवरी पुष्टि',
  'Employee Register': 'कर्मचारी रजिस्टर',
  'User Accounts': 'उपयोगकर्ता खाते',
  'Attendance': 'उपस्थिति',
  'QR & Documents': 'QR और दस्तावेज़',
  'Employee QR Codes': 'कर्मचारी QR कोड',
  'Employee Documents': 'कर्मचारी दस्तावेज़',
  'Production Summary': 'उत्पादन सारांश',
  'No records to display': 'दिखाने के लिए कोई रिकॉर्ड नहीं',
  'No customer orders to display': 'दिखाने के लिए कोई ग्राहक ऑर्डर नहीं',
  'No purchasing records to display': 'दिखाने के लिए कोई खरीद रिकॉर्ड नहीं',
  'No warehouse records to display': 'दिखाने के लिए कोई गोदाम रिकॉर्ड नहीं',
  'No production records to display': 'दिखाने के लिए कोई उत्पादन रिकॉर्ड नहीं',
  'No quality records to display': 'दिखाने के लिए कोई गुणवत्ता रिकॉर्ड नहीं',
  'No maintenance records to display': 'दिखाने के लिए कोई रखरखाव रिकॉर्ड नहीं',
  'No dispatch records to display': 'दिखाने के लिए कोई डिस्पैच रिकॉर्ड नहीं',
  'No attendance records loaded': 'उपस्थिति रिकॉर्ड लोड नहीं हुए',
  'No employee documents loaded': 'कर्मचारी दस्तावेज़ लोड नहीं हुए',
  'No inspection reports loaded': 'निरीक्षण रिपोर्ट लोड नहीं हुई',
  'No report data loaded': 'रिपोर्ट डेटा लोड नहीं हुआ',
  'Search': 'खोजें',
  'Status filter': 'स्थिति फ़िल्टर',
  'Enter status': 'स्थिति दर्ज करें',
  'Date': 'तारीख',
  'Quantity': 'मात्रा',
  'Notes': 'टिप्पणियाँ',
  'Remarks': 'टिप्पणी',
  'Reference': 'संदर्भ',
  'Description': 'विवरण',
  'Customer': 'ग्राहक',
  'Supplier': 'आपूर्तिकर्ता',
  'Employee': 'कर्मचारी',
  'Department': 'विभाग',
  'Status': 'स्थिति',
  'Location': 'स्थान',
  'Item / material': 'आइटम / सामग्री',
  'Part / material': 'पुर्जा / सामग्री',
  'Add part': 'पुर्जा जोड़ें',
  'Add material line': 'सामग्री पंक्ति जोड़ें',
  'Remove line': 'पंक्ति हटाएँ',
  'Order lines': 'ऑर्डर पंक्तियाँ',
  'Parts used': 'उपयोग किए गए पुर्जे',
  'Loading record': 'लोडिंग रिकॉर्ड',
  'Challan details': 'चालान विवरण',
  'Loading manifest': 'लोडिंग सूची',
  'No shipment manifest loaded': 'शिपमेंट सूची लोड नहीं हुई',
  'Inspection reports': 'निरीक्षण रिपोर्ट',
  'New report draft': 'नई रिपोर्ट का ड्राफ्ट',
  'New inspection report draft': 'नई निरीक्षण रिपोर्ट का ड्राफ्ट',
  'Report structure': 'रिपोर्ट संरचना',
  'Attendance register': 'उपस्थिति रजिस्टर',
  'Employee QR identity': 'कर्मचारी QR पहचान',
  'Employee document register': 'कर्मचारी दस्तावेज़ रजिस्टर',
  'Management overview': 'प्रबंधन अवलोकन',
  'Trend and breakdown': 'रुझान और विवरण',
  'Report detail': 'रिपोर्ट विवरण',
  'No authorised report rows loaded': 'कोई अधिकृत रिपोर्ट पंक्ति लोड नहीं हुई',
  'No stage records loaded': 'चरण रिकॉर्ड लोड नहीं हुए',
  'Production stage board': 'उत्पादन चरण बोर्ड',
  'Corrugation': 'नालीदार शीट निर्माण',
  'Printing': 'प्रिंटिंग',
  'Slotting': 'स्लॉटिंग',
  'Gluing': 'ग्लूइंग',
  'Stage hand-off': 'चरण हस्तांतरण',
  'Backend connection pending': 'बैकएंड कनेक्शन लंबित है',
  'Local draft only': 'केवल स्थानीय ड्राफ्ट',
  'Review inspection report': 'निरीक्षण रिपोर्ट की समीक्षा करें',
  'No inspection record or quality disposition has been created.': 'कोई निरीक्षण रिकॉर्ड या गुणवत्ता निस्तारण नहीं बनाया गया है।',
  'New loading & challan draft': 'नया लोडिंग और चालान ड्राफ्ट',
  'New loading draft': 'नया लोडिंग ड्राफ्ट',
  'New customer order draft': 'नया ग्राहक ऑर्डर ड्राफ्ट',
  'Supplier name': 'आपूर्तिकर्ता का नाम',
  'Phone': 'फ़ोन',
  'Email': 'ईमेल',
  'Address': 'पता',
  'Required delivery date': 'आवश्यक डिलीवरी तारीख',
  'Order date': 'ऑर्डर तारीख',
  'Expected delivery date': 'अपेक्षित डिलीवरी तारीख',
  'Inspection date': 'निरीक्षण तारीख',
  'Inspector': 'निरीक्षक',
  'Delivery destination': 'डिलीवरी स्थान',
  'Requested quantity': 'अनुरोधित मात्रा',
  'Sales order reference': 'बिक्री ऑर्डर संदर्भ',
  'Purchase order reference': 'खरीद ऑर्डर संदर्भ',
  'Breakdown reference': 'खराबी संदर्भ',
  'Machine / asset': 'मशीन / संपत्ति',
  'Technician': 'तकनीशियन',
  'Repair activity': 'मरम्मत गतिविधि',
  'Repair notes': 'मरम्मत टिप्पणी',
  'Challan reference': 'चालान संदर्भ',
  'Shipment reference': 'शिपमेंट संदर्भ',
  'Vehicle / transport reference': 'वाहन / परिवहन संदर्भ',
  'Loaded quantity': 'लोड की गई मात्रा',
  'Received by': 'प्राप्तकर्ता',
  'Recorded date': 'रिकॉर्ड तारीख',
  'Select date': 'तारीख चुनें',
  'Search employee': 'कर्मचारी खोजें',
  'Search job card or report reference': 'जॉब कार्ड या रिपोर्ट संदर्भ खोजें',
  'Search ${widget.title}': '${widget.title} खोजें',
  'Attendance status': 'उपस्थिति स्थिति',
  'All statuses': 'सभी स्थितियाँ',
  'Present': 'उपस्थित',
  'Absent': 'अनुपस्थित',
  'Inspection type': 'निरीक्षण प्रकार',
  'Awaiting integration': 'एकीकरण की प्रतीक्षा',
  'Employee name': 'कर्मचारी का नाम',
  'Employee reference': 'कर्मचारी संदर्भ',
  'Contact person': 'संपर्क व्यक्ति',
  'Order reference': 'ऑर्डर संदर्भ',
  'Product specification': 'उत्पाद विनिर्देश',
  'Order quantity': 'ऑर्डर मात्रा',
  'Requested dispatch date': 'अनुरोधित डिस्पैच तारीख',
  'Received item': 'प्राप्त आइटम',
  'Received quantity': 'प्राप्त मात्रा',
  'Movement reference': 'आवागमन संदर्भ',
  'Source reference': 'स्रोत संदर्भ',
  'Source location': 'स्रोत स्थान',
  'Destination location': 'गंतव्य स्थान',
  'Demand reference': 'मांग संदर्भ',
  'Finished item': 'तैयार आइटम',
  'Job card reference': 'जॉब कार्ड संदर्भ',
  'Planned quantity': 'नियोजित मात्रा',
  'Production stage': 'उत्पादन चरण',
  'Assigned line / machine': 'आवंटित लाइन / मशीन',
  'Output quantity': 'उत्पादन मात्रा',
  'WIP quantity': 'प्रगतिरत मात्रा',
  'Rework quantity': 'पुनःकार्य मात्रा',
  'Rework reason': 'पुनःकार्य कारण',
  'Inspection report reference': 'निरीक्षण रिपोर्ट संदर्भ',
  'Finding description': 'निष्कर्ष विवरण',
  'Severity / priority': 'गंभीरता / प्राथमिकता',
  'Disposition decision': 'निस्तारण निर्णय',
  'Decision notes': 'निर्णय टिप्पणी',
  'Reported date': 'रिपोर्ट की तारीख',
  'Breakdown description': 'खराबी का विवरण',
  'Reported by': 'रिपोर्ट करने वाला',
  'Test performed': 'किया गया परीक्षण',
  'Outcome': 'परिणाम',
  'Transport status': 'परिवहन स्थिति',
  'Delivery date': 'डिलीवरी तारीख',
  'Employee ID': 'कर्मचारी आईडी',
  'Username': 'उपयोगकर्ता नाम',
  'Account status': 'खाता स्थिति',
  'Designation': 'पदनाम',
  'Document type': 'दस्तावेज़ प्रकार',
  'Expiry date': 'समाप्ति तारीख',
  'Issue date': 'जारी करने की तारीख',
  'Report summary': 'रिपोर्ट सारांश',
  'Evidence reference': 'साक्ष्य संदर्भ',
  'Transporter details': 'ट्रांसपोर्टर विवरण',
  'Read only': 'केवल पढ़ने के लिए',
  'Choose month': 'महीना चुनें',
  'Records for the selected month will appear after API integration.': 'चयनित महीने के रिकॉर्ड API एकीकरण के बाद दिखाई देंगे।',
  'QR & documents': 'QR और दस्तावेज़',
  'Employee identity reference and document register.': 'कर्मचारी पहचान संदर्भ और दस्तावेज़ रजिस्टर।',
  'QR unavailable': 'QR उपलब्ध नहीं',
  'Select an employee after the employee register is connected.': 'कर्मचारी रजिस्टर जुड़ने के बाद कर्मचारी चुनें।',
  'Document references, issue dates and expiry review.': 'दस्तावेज़ संदर्भ, जारी तारीखें और समाप्ति समीक्षा।',
  'Document metadata will appear after secure API access is connected.': 'सुरक्षित API पहुँच जुड़ने के बाद दस्तावेज़ विवरण दिखाई देंगे।',
  'Loading & challan': 'लोडिंग और चालान',
  'Record physical loading and the corresponding shipment challan.': 'वास्तविक लोडिंग और संबंधित शिपमेंट चालान दर्ज करें।',
  'Manifest lines will be populated from the verified shipment allocation.': 'मैनिफेस्ट पंक्तियाँ सत्यापित शिपमेंट आवंटन से आएँगी।',
  'Inspection report register, context and linked findings.': 'निरीक्षण रिपोर्ट रजिस्टर, संदर्भ और जुड़े निष्कर्ष।',
  'Reports will appear when the Quality service is connected.': 'गुणवत्ता सेवा जुड़ने पर रिपोर्ट दिखाई देंगी।',
  'Report information will be shown here after API integration.': 'API एकीकरण के बाद रिपोर्ट की जानकारी यहाँ दिखाई जाएगी।',
  'Chronological stock movements with source-document traceability.': 'स्रोत दस्तावेज़ के संदर्भ सहित क्रमवार स्टॉक आवागमन।',
  'The ledger will show verified Warehouse movements once connected.': 'कनेक्शन के बाद लेजर सत्यापित गोदाम आवागमन दिखाएगा।',
  'Inward & issue': 'आवक और जारी',
  'Choose the movement type to view its dedicated entry layout.': 'संबंधित प्रविष्टि देखने के लिए आवागमन प्रकार चुनें।',
  'Separate queues for each approved production stage.': 'प्रत्येक स्वीकृत उत्पादन चरण के लिए अलग कतारें।',
  'Queue data appears after API integration.': 'API एकीकरण के बाद कतार डेटा दिखाई देगा।',
  'Job cards will move through the approved stage sequence. Completion, quantity recording and hand-off actions will be enabled when server rules are connected.': 'जॉब कार्ड स्वीकृत चरण क्रम से आगे बढ़ेंगे। सर्वर नियम जुड़ने पर पूर्णता, मात्रा रिकॉर्डिंग और हस्तांतरण कार्रवाइयाँ सक्षम होंगी।',
  'This workspace is a frontend shell. No transaction is submitted and no production record is created.': 'यह केवल फ्रंटएंड कार्यक्षेत्र है। कोई लेन-देन जमा नहीं होता और उत्पादन रिकॉर्ड नहीं बनता।',
  'Breakdowns, repairs and machine readiness.': 'मशीन खराबियाँ, मरम्मत और मशीन की तैयारी।',
  'Receipt date': 'प्राप्ति तारीख',
  'Item': 'आइटम',
  'Transfer reference': 'स्थानांतरण संदर्भ',
  'Required date': 'आवश्यक तारीख',
  'Dispatch request': 'डिस्पैच अनुरोध',
  'Sales order': 'बिक्री ऑर्डर',
  'Allocation remarks': 'आवंटन टिप्पणी',
  'Production notes': 'उत्पादन टिप्पणी',
  'Stage notes': 'चरण टिप्पणी',
  'Stage': 'चरण',
  'Disposition / follow-up': 'निस्तारण / अनुवर्ती कार्रवाई',
  'Result summary': 'परिणाम सारांश',
  'Observed date': 'देखने की तारीख',
  'Finding reference': 'निष्कर्ष संदर्भ',
  'Recorded by': 'दर्ज करने वाला',
  'Decision date': 'निर्णय तारीख',
  'Inspection reference': 'निरीक्षण संदर्भ',
  'Reason for attention': 'विशेष ध्यान का कारण',
  'Reviewer': 'समीक्षक',
  'Review notes': 'समीक्षा टिप्पणी',
  'Priority': 'प्राथमिकता',
  'Test date': 'परीक्षण तारीख',
  'Tested by': 'परीक्षण करने वाला',
  'Allocated quantity': 'आवंटित मात्रा',
  'Planned dispatch date': 'नियोजित डिस्पैच तारीख',
  'Shipment notes': 'शिपमेंट टिप्पणी',
  'Inspection outcome': 'निरीक्षण परिणाम',
  'Loading date': 'लोडिंग तारीख',
  'Update date': 'अपडेट तारीख',
  'Confirmation notes': 'पुष्टि टिप्पणी',
  'Contact details': 'संपर्क विवरण',
  'Assigned role': 'आवंटित भूमिका',
  'Attendance date': 'उपस्थिति तारीख',
  'Check-in': 'आगमन',
  'Check-out': 'प्रस्थान',
  'Document reference': 'दस्तावेज़ संदर्भ',
  'Reporting period': 'रिपोर्टिंग अवधि',
  'Summary notes': 'सारांश टिप्पणी',
  'Inventory Summary': 'इन्वेंटरी सारांश',
  'Sales & Dispatch': 'बिक्री और डिस्पैच',
  'Customer / order reference': 'ग्राहक / ऑर्डर संदर्भ',
  'Dispatch status': 'डिस्पैच स्थिति',
  'People & Attendance': 'कर्मचारी और उपस्थिति',
  'Browse authorised workspaces.': 'अधिकृत कार्यस्थल देखें।',
  'Language': 'भाषा',
  'An authenticated account summary was loaded from the ERP API.': 'ERP API से प्रमाणित खाते का सारांश प्राप्त हुआ।',
  'No live backend health check has been run by this client yet.': 'इस क्लाइंट ने अभी तक बैकएंड की लाइव स्थिति जाँच नहीं की है।',
  'Stock balances are derived from the movement ledger.': 'स्टॉक शेष आवागमन लेजर से निकाला जाता है।',
  'ADMIN': 'प्रशासक',
  'EMPLOYEE': 'कर्मचारी',
  'CEO': 'मुख्य कार्यकारी अधिकारी',
  'SALES_MANAGER': 'बिक्री प्रबंधक',
  'PURCHASE_MANAGER': 'खरीद प्रबंधक',
  'WAREHOUSE_MANAGER': 'गोदाम प्रबंधक',
  'QUALITY_MANAGER': 'गुणवत्ता प्रबंधक',
  'MAINTENANCE_TECHNICIAN': 'रखरखाव तकनीशियन',
  'DISPATCH_APPROVER': 'डिस्पैच अनुमोदक',
  'New material inward draft': 'नई सामग्री आवक ड्राफ्ट',
  'New material issue draft': 'नई सामग्री जारी ड्राफ्ट',
  'Review inward draft': 'आवक ड्राफ्ट की समीक्षा करें',
  'Review issue draft': 'जारी ड्राफ्ट की समीक्षा करें',
  'No stock movement has been recorded.': 'कोई स्टॉक आवागमन दर्ज नहीं किया गया है।',
  'Material inward entry': 'सामग्री आवक प्रविष्टि',
  'Material issue entry': 'सामग्री जारी प्रविष्टि',
  'Inward record': 'आवक रिकॉर्ड',
  'Issue record': 'जारी रिकॉर्ड',
  'Receipt details and source references will be shown here.': 'प्राप्ति विवरण और स्रोत संदर्भ यहाँ दिखेंगे।',
  'Issue purpose and authorised reference will be shown here.': 'जारी करने का उद्देश्य और अधिकृत संदर्भ यहाँ दिखेंगे।',
  'Receipt reference': 'प्राप्ति संदर्भ',
  'Issue reference': 'जारी संदर्भ',
  'Warehouse location': 'गोदाम स्थान',
  'Source / supplier reference': 'स्रोत / आपूर्तिकर्ता संदर्भ',
  'Issue destination / department': 'जारी करने का गंतव्य / विभाग',
  'Access not available': 'पहुँच उपलब्ध नहीं',
  'This page is hidden because the authenticated account does not have the required permission. Ask an administrator to review the account access.': 'यह पृष्ठ छिपा है क्योंकि प्रमाणित खाते के पास आवश्यक अनुमति नहीं है। खाते की पहुँच की समीक्षा के लिए प्रशासक से संपर्क करें।',
};

InputDecoration _localizedDecoration(BuildContext context, InputDecoration decoration) {
  final locale = Localizations.localeOf(context);
  return decoration.copyWith(
    labelText: decoration.labelText == null ? null : _translateUi(decoration.labelText!, locale),
    hintText: decoration.hintText == null ? null : _translateUi(decoration.hintText!, locale),
    helperText: decoration.helperText == null ? null : _translateUi(decoration.helperText!, locale),
  );
}

String _translateUi(String value, Locale locale) {
  if (locale.languageCode != 'hi') return value;
  final direct = _hindiUi[value];
  if (direct != null) return direct;
  if (value.startsWith('Search ')) {
    return 'खोजें ${_translateUi(value.substring(7), locale)}';
  }
  if (value.startsWith('New ')) {
    return 'नया ${_translateUi(value.substring(4), locale)}';
  }
  if (value.startsWith('Line ')) {
    return 'पंक्ति ${value.substring(5)}';
  }
  if (value.startsWith('This section is laid out for the ')) {
    return 'यह अनुभाग संबंधित कार्यक्षेत्र की जानकारी के लिए है। लाइव रिकॉर्ड, इतिहास और अनुमत कार्रवाइयाँ API एकीकरण के बाद उपलब्ध होंगी।';
  }
  if (value.startsWith('Charts and breakdowns will appear')) {
    return 'अधिकृत रिपोर्ट डेटा जुड़ने पर चार्ट और विवरण दिखाई देंगे।';
  }
  if (value.startsWith('Account ') && value.contains(' must change its password')) {
    final username = value.substring(8, value.indexOf(' must change its password'));
    return 'खाते $username को विभागीय कार्यस्थल उपयोग करने से पहले पासवर्ड बदलना होगा। इस पूर्वावलोकन में पासवर्ड-बदलाव API जुड़ी नहीं है।';
  }
  if (value.startsWith('Account ') && value.contains(' is authenticated as ')) {
    final separator = value.indexOf(' is authenticated as ');
    final username = value.substring(8, separator);
    final role = value.substring(separator + ' is authenticated as '.length, value.indexOf('. Workspaces'));
    return 'खाता $username प्रमाणित है। भूमिका: ${_translateUi(role, locale)}। कार्यस्थल और ड्राफ्ट नियंत्रण /api/auth/me से मिली अनुमतियों के अनुसार दिखते हैं। प्रत्येक अनुरोध पर API ही सुरक्षा लागू करती है।';
  }
  return value;
}

// Subclassing Flutter's Text keeps find.text semantics and existing styling
// while translating every plain-text widget consistently.
class Text extends material.Text {
  const Text(super.data, {
    super.key,
    super.style,
    super.textAlign,
    super.maxLines,
    super.overflow,
  });

  @override
  Widget build(BuildContext context) => material.Text(
    _translateUi(data!, Localizations.localeOf(context)),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}

const _modules = <_Module>[
  _Module('My Operations', Icons.dashboard_outlined, 'Your assigned work and pending actions.'),
  _Module('Sales', Icons.point_of_sale_outlined, 'Customer orders and sales workflows.', permissionPrefixes: ['sales:']),
  _Module('Purchases', Icons.shopping_cart_outlined, 'Purchase orders and goods receipts.', permissionPrefixes: ['purchases:']),
  _Module('Warehouse', Icons.warehouse_outlined, 'Stock, locations, movements and allocation.', permissionPrefixes: ['warehouse:']),
  _Module('Production', Icons.precision_manufacturing_outlined, 'Job cards, stages and work in progress.', permissionPrefixes: ['production:']),
  _Module('Quality', Icons.verified_outlined, 'Inspections, findings and dispositions.', permissionPrefixes: ['quality:']),
  _Module('Maintenance', Icons.handyman_outlined, 'Breakdowns, repairs and machine readiness.', permissionPrefixes: ['maintenance:']),
  _Module('Dispatch', Icons.local_shipping_outlined, 'Shipment preparation and dispatch checks.', permissionPrefixes: ['dispatch:']),
  _Module('Employees & Users', Icons.badge_outlined, 'Employee records, attendance and account administration.', permissionPrefixes: ['employee:', 'accounts:', 'attendance:', 'wage:', 'qr:', 'audit:']),
  _Module('Management Insights', Icons.insights_outlined, 'Authorised operational summaries.', permissionPrefixes: ['admin:dashboard:']),
];

class ErpAccountSummary {
  const ErpAccountSummary({
    required this.accountId,
    required this.employeeId,
    required this.username,
    required this.role,
    required this.permissions,
    required this.passwordChangeRequired,
  });

  final String accountId;
  final String? employeeId;
  final String username;
  final String role;
  final Set<String> permissions;
  final bool passwordChangeRequired;

  factory ErpAccountSummary.fromJson(Map<String, dynamic> json) {
    final permissions = json['permissions'];
    if (json['accountId'] is! String ||
        json['username'] is! String ||
        json['role'] is! String ||
        permissions is! List ||
        permissions.any((value) => value is! String) ||
        json['passwordChangeRequired'] is! bool) {
      throw const FormatException('Invalid /api/auth/me account summary.');
    }
    return ErpAccountSummary(
      accountId: json['accountId'] as String,
      employeeId: json['employeeId'] as String?,
      username: json['username'] as String,
      role: json['role'] as String,
      permissions: permissions.cast<String>().toSet(),
      passwordChangeRequired: json['passwordChangeRequired'] as bool,
    );
  }
}

class WorkspaceAccessPolicy {
  const WorkspaceAccessPolicy.preview() : account = null;
  const WorkspaceAccessPolicy.authenticated(this.account);

  final ErpAccountSummary? account;
  bool get isPreviewOnly => account == null;

  bool canViewModule(_Module module) {
    if (isPreviewOnly || module.name == 'My Operations') return true;
    if (account!.passwordChangeRequired) return false;
    return module.permissionPrefixes.any(
      (prefix) => account!.permissions.any((permission) => permission.startsWith(prefix)),
    );
  }

  bool canPerform(String permission) => account?.permissions.contains(permission) ?? false;

  String? _permissionPrefixForPage(String pageTitle) {
    if (pageTitle == 'Overview') return null;
    if (pageTitle == 'Employee Register') return 'employee:read';
    if (pageTitle == 'User Accounts') return 'accounts:manage';
    if (pageTitle == 'Attendance') return 'attendance:read';
    if (pageTitle == 'Employee QR Codes') return 'qr:manage';
    if (pageTitle == 'Employee Documents') return 'employee:read';
    if (pageTitle == 'Management Insights' ||
        pageTitle == 'Production Summary' ||
        pageTitle == 'Inventory Summary' ||
        pageTitle == 'Sales & Dispatch' ||
        pageTitle == 'People & Attendance') return 'admin:dashboard:';
    if (pageTitle == 'Suppliers' ||
        pageTitle == 'Purchase Orders' ||
        pageTitle == 'Goods Receipts') return 'purchases:';
    if (pageTitle == 'Stock Overview' ||
        pageTitle == 'Stock Ledger' ||
        pageTitle == 'Inward & Issue' ||
        pageTitle == 'Material Inward' ||
        pageTitle == 'Material Issue' ||
        pageTitle == 'Transfers' ||
        pageTitle == 'Reservations' ||
        pageTitle == 'Finished Box Storage' ||
        pageTitle == 'Finished Box Allocation' ||
        pageTitle == 'Customer Return Receipts') return 'warehouse:';
    if (pageTitle == 'Customers' || pageTitle == 'Customer Orders' || pageTitle == 'Dispatch Requests' ||
        pageTitle == 'Customer Delivery Confirmations' || pageTitle == 'Customer Returns' ||
        pageTitle == 'Customer Return Resolutions') return 'sales:';
    if (pageTitle == 'Box Specifications' || pageTitle == 'Production Mappings') return 'sales:specifications:';
    if (pageTitle == 'Job Cards' ||
        pageTitle == 'Stage Board' ||
        pageTitle == 'WIP & Output' ||
        pageTitle == 'Work in Progress' ||
        pageTitle == 'Corrugated WIP' ||
        pageTitle == 'Production Output' ||
        pageTitle == 'Rework') return 'production:';
    if (pageTitle == 'Inward Inspections' ||
        pageTitle == 'Finished Box Inspections' ||
        pageTitle == 'Customer Return Inspections' ||
        pageTitle == 'Inspection Reports' ||
        pageTitle == 'Findings' ||
        pageTitle == 'Dispositions' ||
        pageTitle == 'Special Attention') return 'quality:';
    if (pageTitle == 'Breakdowns' ||
        pageTitle == 'Repair Jobs' ||
        pageTitle == 'Parts Usage' ||
        pageTitle == 'Operational Tests' ||
        pageTitle == 'Preventive Schedules' ||
        pageTitle == 'Preventive Inspections') return 'maintenance:';
    if (pageTitle == 'Shipment Queue' ||
        pageTitle == 'Pre-dispatch Inspection' ||
        pageTitle == 'Loading & Challan' ||
        pageTitle == 'Loading Manifest' ||
        pageTitle == 'Challan Register' ||
        pageTitle == 'Transport Updates' ||
        pageTitle == 'Delivery Confirmation') return 'dispatch:';
    return null;
  }

  bool canViewPage(String pageTitle) {
    if (isPreviewOnly || pageTitle == 'Overview') return true;
    if (account!.passwordChangeRequired) return false;
    final required = _permissionPrefixForPage(pageTitle);
    if (required == null) return false;
    if (required == 'employee:read' || required == 'accounts:manage' ||
        required == 'attendance:read' || required == 'qr:manage') {
      return account!.permissions.contains(required) ||
          (required == 'attendance:read' && account!.permissions.contains('attendance:write')) ||
          (required == 'employee:read' && account!.permissions.contains('employee:write'));
    }
    return account!.permissions.any((permission) => permission.startsWith(required));
  }

  List<String> _draftPermissionsForPage(String pageTitle) {
    switch (pageTitle) {
      case 'Customers':
        return const ['sales:write'];
      case 'Box Specifications':
      case 'Production Mappings':
        return const ['sales:specifications:write'];
      case 'Customer Orders':
      case 'Dispatch Requests':
      case 'Customer Delivery Confirmations':
      case 'Customer Returns':
      case 'Customer Return Resolutions':
        return const ['sales:orders:write'];
      case 'Suppliers':
      case 'Purchase Orders':
      case 'Goods Receipts':
        return const ['purchases:write'];
      case 'Inward & Issue':
      case 'Material Inward':
      case 'Material Issue':
      case 'Transfers':
      case 'Reservations':
      case 'Finished Box Storage':
      case 'Finished Box Allocation':
      case 'Customer Return Receipts':
        return const ['warehouse:write'];
      case 'Job Cards':
        return const ['production:job-cards:manage'];
      case 'Stage Board':
        return const ['production:stage:record'];
      case 'WIP & Output':
      case 'Work in Progress':
      case 'Corrugated WIP':
      case 'Production Output':
        return const ['production:wip:issue'];
      case 'Rework':
        return const ['production:rework:record'];
      case 'Inward Inspections':
        return const ['quality:inward:inspect'];
      case 'Finished Box Inspections':
      case 'Customer Return Inspections':
        return const ['quality:finished-box:inspect'];
      case 'Inspection Reports':
      case 'Findings':
      case 'Dispositions':
        return const ['quality:report'];
      case 'Special Attention':
        return const ['quality:special-attention:review'];
      case 'Breakdowns':
        return const ['maintenance:report', 'maintenance:assign'];
      case 'Repair Jobs':
      case 'Parts Usage':
      case 'Operational Tests':
      case 'Preventive Inspections':
        return const ['maintenance:work'];
      case 'Preventive Schedules':
        return const ['maintenance:schedule:manage'];
      case 'Shipment Queue':
      case 'Loading & Challan':
      case 'Loading Manifest':
      case 'Challan Register':
      case 'Transport Updates':
        return const ['dispatch:write'];
      case 'Delivery Confirmation':
        return const ['dispatch:complete', 'dispatch:write'];
      case 'Pre-dispatch Inspection':
        return const ['dispatch:approve', 'dispatch:write'];
      case 'Employee Register':
        return const ['employee:write'];
      case 'User Accounts':
        return const ['accounts:manage'];
      case 'Attendance':
        return const ['attendance:write'];
      case 'QR & Documents':
        return const ['qr:manage'];
      default:
        return const [];
    }
  }

  bool canCreateDraftFor(String pageTitle) {
    if (isPreviewOnly) return true;
    if (account!.passwordChangeRequired) return false;
    return _draftPermissionsForPage(pageTitle)
        .any((permission) => account!.permissions.contains(permission));
  }
}

class WorkspaceAccessScope extends InheritedWidget {
  const WorkspaceAccessScope({required this.policy, required super.child, super.key});

  final WorkspaceAccessPolicy policy;

  static WorkspaceAccessPolicy of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkspaceAccessScope>()?.policy ??
      const WorkspaceAccessPolicy.preview();

  @override
  bool updateShouldNotify(WorkspaceAccessScope oldWidget) => policy.account != oldWidget.policy.account;
}

class FactoryErpApp extends StatefulWidget {
  const FactoryErpApp({super.key, this.accountSummary});

  // Supplied only after /api/auth/me has been validated by the API adapter.
  final ErpAccountSummary? accountSummary;

  @override
  State<FactoryErpApp> createState() => _FactoryErpAppState();
}

class _FactoryErpAppState extends State<FactoryErpApp> {
  Locale _locale = const Locale('en');

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF9BAE9A);
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF1C2422),
    );
    return MaterialApp(
      title: 'Factory ERP',
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('hi')],
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF111816),
        cardTheme: CardThemeData(
          color: const Color(0xFF202A27),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF35423D)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF111816),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: _WorkspacePage(locale: _locale, accountSummary: widget.accountSummary, onLocaleChanged: (locale) => setState(() => _locale = locale)),
    );
  }
}

class _Module {
  const _Module(this.name, this.icon, this.description, {this.permissionPrefixes = const []});
  final String name;
  final IconData icon;
  final String description;
  final List<String> permissionPrefixes;
}

class _WorkspacePage extends StatefulWidget {
  const _WorkspacePage({required this.locale, required this.accountSummary, required this.onLocaleChanged});

  final Locale locale;
  final ErpAccountSummary? accountSummary;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<_WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<_WorkspacePage> {
  int _selected = 0;

  List<MapEntry<int, _Module>> get _visibleModules {
    final policy = widget.accountSummary == null
        ? const WorkspaceAccessPolicy.preview()
        : WorkspaceAccessPolicy.authenticated(widget.accountSummary!);
    return [
      for (var index = 0; index < _modules.length; index++)
        if (policy.canViewModule(_modules[index])) MapEntry(index, _modules[index]),
    ];
  }

  @override
  void didUpdateWidget(covariant _WorkspacePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_visibleModules.any((entry) => entry.key == _selected)) {
      _selected = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final visibleModules = _visibleModules;
    final workspaceModules = visibleModules.where((entry) => entry.key != 0).toList();
    final selected = _modules[_selected];
    final quickModules = visibleModules.where((entry) => const [0, 4, 3].contains(entry.key)).toList();
    final bottomModules = [...quickModules, MapEntry(-1, _Module('Modules', Icons.menu_rounded, 'Browse authorised workspaces.'))];
    final bottomSelectedIndex = bottomModules.indexWhere((entry) => entry.key == _selected);


    return WorkspaceAccessScope(
      policy: widget.accountSummary == null
          ? const WorkspaceAccessPolicy.preview()
          : WorkspaceAccessPolicy.authenticated(widget.accountSummary!),
      child: Scaffold(
      appBar: AppBar(
        titleSpacing: 24,
        title: const Row(
          children: [
            Icon(Icons.grid_view_rounded, color: Color(0xFFB7C8B2)),
            SizedBox(width: 12),
            Text('Factory ERP', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Tooltip(
              message: _translateUi('Language', widget.locale),
              child: DropdownButton<Locale>(
                value: widget.locale,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: Locale('en'), child: Text('English')),
                  DropdownMenuItem(value: Locale('hi'), child: Text('हिन्दी')),
                ],
                onChanged: (locale) {
                  if (locale != null) widget.onLocaleChanged(locale);
                },
              ),
            ),
          ),
          if (widget.accountSummary == null)
            TextButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Sign in'),
                  content: SizedBox(
                    width: 420,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      _IntegrationStatusPanel(
                        title: 'Sign-in integration pending verification',
                        message: 'Authentication is not connected. Credentials will not be submitted or stored.',
                        icon: Icons.lock_outline,
                      ),
                      SizedBox(height: 18),
                      TextField(
                        enabled: false,
                        decoration: _localizedDecoration(context, InputDecoration(
                          labelText: 'Employee ID or username',
                          helperText: 'Available after authentication is connected.',
                          border: OutlineInputBorder(),
                        )),
                      ),
                      SizedBox(height: 12),
                      TextField(
                        enabled: false,
                        obscureText: true,
                        decoration: _localizedDecoration(context, InputDecoration(
                          labelText: 'Password',
                          helperText: 'Credentials cannot be entered in this preview.',
                          border: OutlineInputBorder(),
                        )),
                      ),
                    ]),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
                    FilledButton(onPressed: null, child: const Text('Continue')),
                  ],
                ),
              ),
              icon: const Icon(Icons.login_outlined),
              label: const Text('Sign in'),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Chip(
                avatar: const Icon(Icons.verified_user_outlined, size: 17),
                label: Text(widget.accountSummary!.username),
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(left: 8, right: 20),
            child: Center(child: _ConnectionBadge()),
          ),
        ],
      ),
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: visibleModules.indexWhere((entry) => entry.key == _selected).clamp(0, visibleModules.length - 1).toInt(),
              onDestinationSelected: (value) => setState(() => _selected = visibleModules[value].key),
              labelType: NavigationRailLabelType.all,
              backgroundColor: const Color(0xFF171F1C),
              destinations: [
                for (final entry in visibleModules)
                  NavigationRailDestination(
                    icon: Icon(entry.value.icon),
                    selectedIcon: Icon(entry.value.icon, color: const Color(0xFFC3D2BC)),
                    label: Text(entry.value.name),
                  ),
              ],
            ),
          Expanded(
            child: SafeArea(
              top: false,
              child: _selected == 0
                  ? _Overview(visibleModules: workspaceModules, accountSummary: widget.accountSummary, onOpen: (index) => setState(() => _selected = index))
                  : _selected == 4
                      ? const _ProductionWorkspace()
                      : _selected == 1
                          ? const _SalesWorkspace()
                          : _selected == 2
                              ? const _PurchasesWorkspace()
                              : _selected == 3
                                  ? const _WarehouseWorkspace()
                                  : _selected == 5
                                      ? const _QualityWorkspace()
                                      : _selected == 6
                                          ? const _MaintenanceWorkspace()
                                          : _selected == 7
                                              ? const _DispatchWorkspace()
                                              : _selected == 8
                                                  ? const _EmployeeWorkspace()
                                                  : _selected == 9
                                                      ? const _InsightsWorkspace()
                                                      : _ModulePlaceholder(module: selected),
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: bottomSelectedIndex < 0 ? bottomModules.length - 1 : bottomSelectedIndex,
              onDestinationSelected: (value) {
                final entry = bottomModules[value];
                if (entry.key == -1) {
                  showModalBottomSheet<void>(
                    context: context,
                    showDragHandle: true,
                    builder: (sheetContext) => SafeArea(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final moduleEntry in workspaceModules)
                            ListTile(
                              leading: Icon(moduleEntry.value.icon),
                              title: Text(moduleEntry.value.name),
                              subtitle: Text(moduleEntry.value.description),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                setState(() => _selected = moduleEntry.key);
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                } else {
                  setState(() => _selected = entry.key);
                }
              },
              destinations: [
                for (final entry in quickModules)
                  NavigationDestination(icon: Icon(entry.value.icon), label: _translateUi(entry.key == 0 ? 'Home' : entry.value.name, widget.locale)),
                NavigationDestination(icon: Icon(Icons.menu_rounded), label: _translateUi('Modules', widget.locale)),
              ],
            ),
      ),
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  _ConnectionBadge(authenticated: widget.accountSummary != null);

  @override
  Widget build(BuildContext context) => Tooltip(
    message: _translateUi(authenticated ? 'An authenticated account summary was loaded from the ERP API.' : 'No live backend health check has been run by this client yet.', Localizations.localeOf(context)),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF3A3020),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF78633A)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.info_outline, size: 16, color: Color(0xFFE2C68C)),
          SizedBox(width: 8),
          Text(authenticated ? 'Authenticated session' : 'Backend connection not verified', style: TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.visibleModules, required this.accountSummary, required this.onOpen});
  final List<MapEntry<int, _Module>> visibleModules;
  final ErpAccountSummary? accountSummary;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1250 ? 3 : width >= 700 ? 2 : 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
      children: [
        Text('FACTORY WORKSPACE', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 2.2, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 10),
        Text('Good day.', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('Choose a department workspace to continue.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 24),
        _BackendNotice(accountSummary: accountSummary),
        const SizedBox(height: 22),
        Text('MY OPERATIONS', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 1.8, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1050 ? 3 : constraints.maxWidth >= 650 ? 2 : 1;
          final items = const [
            ('Assigned work', 'Tasks assigned to the signed-in employee.', Icons.assignment_ind_outlined),
            ('Pending actions', 'Actions awaiting the employee or department.', Icons.pending_actions_outlined),
            ('Recent activity', 'Recent records and updates the employee can access.', Icons.history_outlined),
          ];
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns, mainAxisExtent: 132, crossAxisSpacing: 12, mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) => Card(child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(items[index].$3, color: const Color(0xFFB7C8B2)),
              const Spacer(),
              Text(items[index].$1, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('Available after sign-in and permission checks.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
            ]))),
          );
        }),
        const SizedBox(height: 26),
        Text('WORKSPACES', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: const Color(0xFF9BAE9A), letterSpacing: 1.8, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visibleModules.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 150,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemBuilder: (context, index) {
            final moduleIndex = visibleModules[index].key;
            final module = visibleModules[index].value;
            return _ModuleCard(module: module, onTap: () => onOpen(moduleIndex));
          },
        ),
      ],
    );
  }
}

class _BackendNotice extends StatelessWidget {
  const _BackendNotice({required this.accountSummary});

  final ErpAccountSummary? accountSummary;

  @override
  Widget build(BuildContext context) {
    final message = accountSummary == null
        ? 'This is the frontend workspace shell. Live data, sign-in and write actions remain unavailable. All departments are visible for preview only; after sign-in, server-provided role and department permissions will determine workspace and action access. This preview does not grant access.'
        : accountSummary!.passwordChangeRequired
            ? 'Account ${accountSummary!.username} must change its password before using department workspaces. The API change-password flow is not connected in this frontend preview.'
            : 'Account ${accountSummary!.username} is authenticated as ${accountSummary!.role}. Workspaces and draft controls are filtered using permissions returned by /api/auth/me. The API remains the security authority for every request.';
    return Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, color: Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Connection status', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 5),
              Text(accountSummary == null ? 'Backend connection not verified' : 'Account permissions loaded',
                style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 5),
              Text(message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFAFBCB5))),
            ]),
          ),
        ],
      ),
    ),
  );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, required this.onTap});
  final _Module module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF2B3932),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF46564C)),
              ),
              child: Icon(module.icon, color: const Color(0xFFC3D2BC), size: 22),
            ),
            const Spacer(),
            const Icon(Icons.arrow_outward_rounded, size: 17, color: Color(0xFF89968E)),
          ]),
          const Spacer(),
          Text(module.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(module.description, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        ]),
      ),
    ),
  );
}

class _WorkspacePageDefinition {
  const _WorkspacePageDefinition(this.label, this.icon, this.description);
  final String label;
  final IconData icon;
  final String description;
}

class _OverviewLink {
  const _OverviewLink(this.title, this.description, this.icon, this.pageIndex);
  final String title;
  final String description;
  final IconData icon;
  final int pageIndex;
}

class _DepartmentLayout extends StatelessWidget {
  const _DepartmentLayout({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.pages,
    required this.selectedPage,
    required this.onSelectPage,
    required this.child,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<_WorkspacePageDefinition> pages;
  final int selectedPage;
  final ValueChanged<int> onSelectPage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 1050;
    final policy = WorkspaceAccessScope.of(context);
    final visiblePages = [
      for (var i = 0; i < pages.length; i++)
        if (policy.canViewPage(pages[i].label)) MapEntry(i, pages[i]),
    ];
    final currentPage = visiblePages.any((entry) => entry.key == selectedPage)
        ? selectedPage
        : visiblePages.first.key;
    final selectedPageAllowed = selectedPage >= 0 &&
        selectedPage < pages.length &&
        policy.canViewPage(pages[selectedPage].label);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: const Color(0xFFB7C8B2), size: 22),
          const SizedBox(width: 10),
          Text(eyebrow, style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: const Color(0xFF9BAE9A), letterSpacing: 1.8, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(subtitle, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 22),
        if (compact)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final entry in visiblePages)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(entry.value.icon, size: 17),
                    label: Text(entry.value.label),
                    selected: currentPage == entry.key,
                    onSelected: (_) => onSelectPage(entry.key),
                  ),
                ),
            ]),
          ),
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!compact)
              SizedBox(
                width: 220,
                child: Card(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        for (final entry in visiblePages)
                          ListTile(
                            selected: currentPage == entry.key,
                            leading: Icon(entry.value.icon),
                            title: Text(entry.value.label),
                            subtitle: Text(entry.value.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                            onTap: () => onSelectPage(entry.key),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
            if (!compact) const SizedBox(width: 18),
            Expanded(child: SingleChildScrollView(child: selectedPageAllowed ? child : const _AccessRestrictedPanel())),
          ]),
        ),
      ]),
    );
  }
}

class _AccessRestrictedPanel extends StatelessWidget {
  const _AccessRestrictedPanel();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(28),
      child: _IntegrationStatusPanel(
        title: 'Access not available',
        message: 'This page is hidden because the authenticated account does not have the required permission. Ask an administrator to review the account access.',
        icon: Icons.lock_outline,
      ),
    ),
  );
}

class _DepartmentOverview extends StatelessWidget {
  _DepartmentOverview({required this.title, required this.description, required this.items, required this.onOpen});
  final String title;
  final String description;
  final List<_OverviewLink> items;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final policy = WorkspaceAccessScope.of(context);
    final visibleItems = items.where((item) => policy.canViewPage(item.title)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _IntegrationStatusPanel(
      title: 'Backend integration pending verification',
      message: 'Live department data and all write actions remain unavailable until the API and permissions are verified.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 24),
    Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 6),
    Text(description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFAFBCB5))),
    const SizedBox(height: 16),
    for (final item in visibleItems)
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          leading: Icon(item.icon, color: const Color(0xFFB7C8B2), size: 26),
          title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(item.description)),
          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
          onTap: () => onOpen(item.pageIndex),
        ),
      ),
    ]);
  }
}

class _ProcessFlowPanel extends StatelessWidget {
  const _ProcessFlowPanel({required this.title, required this.steps, required this.note});
  final String title;
  final List<String> steps;
  final String note;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF202C26), Color(0xFF19221E)],
        ),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: const Color(0xFF354A3D), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.account_tree_outlined, size: 18, color: Color(0xFFD0DEC9)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          const Icon(Icons.layers_outlined, size: 18, color: Color(0xFF89968E)),
        ]),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (var i = 0; i < steps.length; i++) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFF293630),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF46564C)),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 7, offset: Offset(0, 3))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: const Color(0xFF40574A), borderRadius: BorderRadius.circular(7)),
                    child: Text((i + 1).toString(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFD6E2D0))),
                  ),
                  const SizedBox(width: 8),
                  Text(steps[i], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ]),
              ),
              if (i < steps.length - 1)
                Icon(compact ? Icons.south : Icons.arrow_forward, size: 14, color: const Color(0xFF89968E)),
            ],
          ]);
        }),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFF151D19),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF35423D)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, size: 16, color: Color(0xFFB7C8B2)),
            const SizedBox(width: 8),
            Expanded(child: Text(note, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5)))),
          ]),
        ),
      ])),
    ),
  );
}
class _DepartmentRecordPage extends StatefulWidget {
  const _DepartmentRecordPage({required this.title, required this.description, required this.emptyTitle, required this.emptyMessage, required this.icon, required this.columns});
  final String title, description, emptyTitle, emptyMessage;
  final IconData icon;
  final List<String> columns;
  @override
  State<_DepartmentRecordPage> createState() => _DepartmentRecordPageState();
}

class _DepartmentRecordPageState extends State<_DepartmentRecordPage> {
  String _query = '';
  String _status = '';
  bool _guide = false;

  void _newDraft() {
    final fields = _pageFields[widget.title] ?? const ['Reference', 'Description', 'Date', 'Notes'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    final formKey = GlobalKey<FormState>();
    final lineItemLabel = widget.title == 'Repairs & Parts' ? 'Part / material' : 'Material / item';
    final lineSectionTitle = widget.title == 'Repairs & Parts' ? 'Parts used' : 'Order lines';
    final addLineLabel = widget.title == 'Repairs & Parts' ? 'Add part' : 'Add material line';
    final hasRepeatableLines = widget.title == 'Purchase Orders' || widget.title == 'Repairs & Parts';
    final purchaseLines = <Map<String, TextEditingController>>[];
    if (hasRepeatableLines) {
      purchaseLines.add({lineItemLabel: TextEditingController(), 'Quantity': TextEditingController(), 'Unit': TextEditingController()});
    }
    showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (context, refreshDialog) => AlertDialog(
      title: Text('New ${widget.title == 'Customer Orders' ? 'customer order' : widget.title.toLowerCase()} draft'),
      content: SizedBox(width: 560, child: SingleChildScrollView(child: Form(
        key: formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'Complete the fields and review the draft. It remains on this device session and is not sent to the ERP.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 16),
          for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
            controller: controllers[field],
            readOnly: field.toLowerCase().contains('date'),
            keyboardType: field.toLowerCase().contains('quantity') ||
                    field.toLowerCase().contains('qty') ||
                    field.toLowerCase().contains('count') ||
                    field.toLowerCase().contains('interval days')
              ? const TextInputType.numberWithOptions(decimal: true)
              : field.toLowerCase().contains('phone') ? TextInputType.phone
              : field.toLowerCase().contains('email') ? TextInputType.emailAddress
              : TextInputType.text,
            maxLines: field.toLowerCase().contains('note') ||
                    field.toLowerCase().contains('description') ||
                    field.toLowerCase().contains('address') ||
                    field.toLowerCase().contains('json') ||
                    field.toLowerCase().contains('one per line') ||
                    field.toLowerCase().contains('instructions') ||
                    field.toLowerCase().contains('findings') ||
                    field.toLowerCase().contains('reason')
                ? 4 : 1,
            onTap: field.toLowerCase().contains('date') ? () async {
              final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (picked != null) {
                controllers[field]!.text = picked.year.toString().padLeft(4, '0') + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
                refreshDialog(() {});
              }
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: field, hintText: field.toLowerCase().contains('date') ? 'Select date' : null, suffixIcon: field.toLowerCase().contains('date') ? const Icon(Icons.calendar_today_outlined, size: 18) : null, border: const OutlineInputBorder(), alignLabelWithHint: true)),
          )),
          if (hasRepeatableLines) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: Text(lineSectionTitle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            const SizedBox(height: 8),
            for (var lineIndex = 0; lineIndex < purchaseLines.length; lineIndex++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LayoutBuilder(builder: (context, constraints) {
                  final compact = constraints.maxWidth < 460;
                  final itemField = TextFormField(
                    controller: purchaseLines[lineIndex][lineItemLabel],
                    validator: (value) => (value?.trim().isNotEmpty ?? false) ? null : 'Required',
                    decoration: _localizedDecoration(context, InputDecoration(labelText: lineItemLabel, border: const OutlineInputBorder(), isDense: true)),
                  );
                  final quantityField = TextFormField(
                    controller: purchaseLines[lineIndex]['Quantity'],
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      final quantity = double.tryParse(value?.trim() ?? '');
                      if (quantity == null || quantity <= 0) return 'Enter a quantity greater than zero';
                      return null;
                    },
                    decoration: _localizedDecoration(context, InputDecoration(labelText: 'Quantity', border: OutlineInputBorder(), isDense: true)),
                  );
                  final unitField = TextFormField(
                    controller: purchaseLines[lineIndex]['Unit'],
                    validator: (value) => (value?.trim().isNotEmpty ?? false) ? null : 'Required',
                    decoration: _localizedDecoration(context, InputDecoration(labelText: 'Unit', border: OutlineInputBorder(), isDense: true)),
                  );
                  final removeButton = IconButton(
                    tooltip: _translateUi('Remove line', Localizations.localeOf(context)),
                    onPressed: purchaseLines.length == 1 ? null : () {
                      final removed = purchaseLines.removeAt(lineIndex);
                      for (final c in removed.values) { c.dispose(); }
                      refreshDialog(() {});
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                  );
                  if (compact) {
                    return Column(children: [
                      itemField,
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: quantityField),
                        const SizedBox(width: 8),
                        Expanded(child: unitField),
                        removeButton,
                      ]),
                    ]);
                  }
                  return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 3, child: itemField),
                    const SizedBox(width: 8),
                    Expanded(child: quantityField),
                    const SizedBox(width: 8),
                    Expanded(child: unitField),
                    removeButton,
                  ]);
                }),
              ),
            Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () {
              purchaseLines.add({lineItemLabel: TextEditingController(), 'Quantity': TextEditingController(), 'Unit': TextEditingController()});
              refreshDialog(() {});
            }, icon: const Icon(Icons.add), label: Text(addLineLabel))),
          ],
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton.icon(onPressed: () {
          if (!formKey.currentState!.validate()) return;
          final values = {for (final field in fields) field: controllers[field]!.text.trim()};
          final lineValues = [for (final line in purchaseLines) {for (final entry in line.entries) entry.key: entry.value.text.trim()}];
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review draft'),
            content: SizedBox(width: 520, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'This is a preview only. No ERP record has been created.', icon: Icons.visibility_outlined),
              const SizedBox(height: 14),
              if (hasRepeatableLines) ...[
                Text(lineSectionTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                for (var i = 0; i < lineValues.length; i++) Padding(padding: const EdgeInsets.only(top: 6, bottom: 10), child: Text('Line ' + (i + 1).toString() + ': ' + (lineValues[i][lineItemLabel]!.isEmpty ? '—' : lineValues[i][lineItemLabel]!) + ' | ' + (lineValues[i]['Quantity']!.isEmpty ? '—' : lineValues[i]['Quantity']!) + ' ' + (lineValues[i]['Unit']!.isEmpty ? '' : lineValues[i]['Unit']!))),
              ],
                            for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(field, style: Theme.of(previewContext).textTheme.labelMedium?.copyWith(color: const Color(0xFF9BAE9A))),
                const SizedBox(height: 3),
                Text(values[field]!.isEmpty ? '—' : values[field]!),
              ])),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, icon: const Icon(Icons.preview_outlined), label: const Text('Review draft')),
      ],
    ))).whenComplete(() { for (final c in controllers.values) { c.dispose(); } for (final line in purchaseLines) { for (final c in line.values) { c.dispose(); } } });
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _IntegrationStatusPanel(title: 'Backend connection pending', message: 'The screen and draft interface are available. Live records and server-side actions will be connected later.', icon: Icons.cloud_off_outlined),
    if (widget.title == 'Customer Orders') ...[
      const SizedBox(height: 14),
      const _ProcessFlowPanel(title: 'Order fulfilment hand-offs', steps: ['Sales order', 'Production', 'Quality', 'Finished goods', 'Dispatch request', 'Delivery confirmation'], note: 'Each department updates its own records; this screen does not perform downstream hand-offs.'),
    ],
    if (widget.title == 'Dispatch Requests' || widget.title == 'Shipment Queue') ...[
      const SizedBox(height: 14),
      const _ProcessFlowPanel(title: 'Dispatch execution sequence', steps: ['Sales request', 'Warehouse allocation', 'Quality PDI', 'Loading & challan', 'Transport', 'Delivery confirmation'], note: 'Warehouse owns stock allocation. Dispatch records shipment execution after the required hand-offs.'),
    ],
    if (widget.title == 'Pre-dispatch Inspection') ...[
      const SizedBox(height: 14),
      const _ProcessFlowPanel(title: 'Pre-dispatch Quality hand-off', steps: ['Shipment prepared', 'Quality PDI', 'Inspection outcome', 'Loading clearance'], note: 'Quality owns the inspection decision. Dispatch proceeds according to the approved inspection outcome.'),
    ],
    if (widget.title == 'Finished Box Allocation') ...[
      const SizedBox(height: 14),
      const _ProcessFlowPanel(title: 'Allocation ownership', steps: ['Sales dispatch request', 'Warehouse stock check', 'Finished box allocation', 'Dispatch hand-off'], note: 'Allocation is a Warehouse action and remains separate from Dispatch shipment execution.'),
    ],
    const SizedBox(height: 22),
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(widget.description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFAFBCB5))),
      ])),
      if (widget.title != 'Stock Overview' && WorkspaceAccessScope.of(context).canCreateDraftFor(widget.title)) FilledButton.icon(onPressed: _newDraft, icon: const Icon(Icons.add), label: const Text('New draft'))
      else Tooltip(message: _translateUi('Stock balances are derived from the movement ledger.', Localizations.localeOf(context)), child: const Chip(avatar: Icon(Icons.lock_outline, size: 16), label: Text('Read only'))),
    ]),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
      LayoutBuilder(builder: (context, constraints) {
        final search = TextField(onChanged: (v) => setState(() => _query = v), decoration: _localizedDecoration(context, InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search ${widget.title}', border: const OutlineInputBorder(), isDense: true)));
        final status = TextField(onChanged: (value) => setState(() => _status = value), decoration: _localizedDecoration(context, InputDecoration(labelText: 'Status filter', hintText: 'Enter status', border: OutlineInputBorder(), isDense: true)));
        if (constraints.maxWidth < 520) return Column(children: [search, const SizedBox(height: 10), status]);
        return Row(children: [Expanded(child: search), const SizedBox(width: 10), SizedBox(width: 180, child: status)]);
      }),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: Wrap(spacing: 8, children: [
        OutlinedButton.icon(onPressed: () => setState(() { _query = ''; _status = ''; }), icon: const Icon(Icons.filter_alt_off), label: const Text('Clear filters')),
        OutlinedButton.icon(onPressed: () => setState(() => _guide = !_guide), icon: const Icon(Icons.info_outline), label: Text(_guide ? 'Hide page guide' : 'Page guide')),
      ])),
      if (_query.trim().isNotEmpty || _status.trim().isNotEmpty) ...[
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: Wrap(spacing: 7, runSpacing: 7, children: [
          if (_query.trim().isNotEmpty)
            Chip(
              avatar: const Icon(Icons.search, size: 15),
              label: Text('Search: ' + _query.trim()),
              onDeleted: () => setState(() => _query = ''),
            ),
          if (_status.trim().isNotEmpty)
            Chip(
              avatar: const Icon(Icons.flag_outlined, size: 15),
              label: Text('Status: ' + _status.trim()),
              onDeleted: () => setState(() => _status = ''),
            ),
        ])),
      ],
      if (_guide) ...[
        const SizedBox(height: 12),
        Container(width: double.infinity, padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF18211E), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Page structure', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          for (final part in (_pageGuides[widget.title] ?? const ['Register','Record details','Activity and notes']))
            Padding(padding: const EdgeInsets.only(bottom: 5), child: Row(children: [const Icon(Icons.circle, size: 6, color: Color(0xFF9BAE9A)), const SizedBox(width: 8), Expanded(child: Text(part))])),
        ])),
      ],
      const SizedBox(height: 14),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (final col in widget.columns) Container(width: 142, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12), child: Text(col, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: const Color(0xFFB7C8B2), fontWeight: FontWeight.w700))),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 18),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF202C26), Color(0xFF151D19)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF46564C)),
          boxShadow: const [
            BoxShadow(color: Color(0x44000000), blurRadius: 18, offset: Offset(0, 8)),
            BoxShadow(color: Color(0x223D5948), blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
        child: Column(children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF40574A), Color(0xFF293630)],
              ),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFF5B705F)),
              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: Icon(widget.icon, size: 27, color: const Color(0xFFD0DEC9)),
          ),
          const SizedBox(height: 14),
          Text(widget.emptyTitle, textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Text(
              _query.isNotEmpty || _status.isNotEmpty
                  ? 'No local records match these filters. Live records are not connected.'
                  : widget.emptyMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFAFBCB5)),
            ),
          ),
          if (_query.isNotEmpty || _status.isNotEmpty) ...[
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: () => setState(() { _query = ''; _status = ''; }),
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Clear filters'),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 18),
    Text('Page details', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 10),
    for (final part in (_pageGuides[widget.title] ?? const ['Register and search', 'Record details', 'Activity and notes']))
      Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ExpansionTile(
          leading: const Icon(Icons.segment_outlined, color: Color(0xFFB7C8B2)),
          title: Text(part, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(_sectionDescription(widget.title, part)),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          children: [
            Align(alignment: Alignment.centerLeft, child: Text(
              'This section is laid out for the ${widget.title.toLowerCase()} workspace. Live records, history and permitted actions will appear here after API integration.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFAFBCB5)),
            )),
          ],
        ),
      ),
  ]);
}

String _sectionDescription(String page, String section) {
  if (section.toLowerCase().contains('status') || section.toLowerCase().contains('progress')) return 'Track current state and progress without changing the source workflow.';
  if (section.toLowerCase().contains('reference') || section.toLowerCase().contains('linkage')) return 'Keep the source document and related department reference visible.';
  if (section.toLowerCase().contains('quantity') || section.toLowerCase().contains('output')) return 'Present the quantities and units relevant to this record.';
  if (section.toLowerCase().contains('date') || section.toLowerCase().contains('period')) return 'Show the relevant dates and chronological history.';
  if (section.toLowerCase().contains('inspection') || section.toLowerCase().contains('finding')) return 'Keep inspection evidence, observations and follow-up distinct.';
  return 'Dedicated information area for this part of the ${page.toLowerCase()} workflow.';
}

const _pageFields = <String, List<String>>{
 'Customers':['Customer name','Customer category','Active'],
 'Box Specifications':['Specification code','Specification name','Specification attributes (JSON)','Change reason'],
 'Production Mappings':['Box specification ID','Finished good item ID','Bill of materials (JSON)','Change reason'],
 'Customer Orders':['Sales order number','Customer reference','Sales group','Box specification version reference','Quantity','Quantity unit reference','Due date','Notes'],
 'Dispatch Requests':['Sales order reference','Planned shipment quantity'],
 'Customer Delivery Confirmations':['Sales order reference','Dispatch request reference','Delivery outcome','Delivered quantity','Customer confirmer','Evidence reference','Customer findings'],
 'Customer Returns':['Sales order reference','Dispatch request reference','Requested quantity','Customer findings','Evidence reference'],
 'Customer Return Resolutions':['Customer return reference','Disposition (REDELIVER / CREDIT)','Accounted quantity','Reason','Reviewed evidence reference'],
 'Suppliers':['Supplier code','Supplier name','Contact person','Phone','Email','Address','Notes','Active'],
 'Purchase Orders':['Supplier ID','Order date','Expected delivery date','Notes','Purchase order lines (one per line: category | item ID | description | unit ID | ordered quantity | unit rate | currency code)'],
 'Goods Receipts':['Purchase order ID','Receipt date','Supplier document number','Notes','Receipt lines (one per line: purchase order line ID | received quantity)'],
 'Stock Overview':['Item / material','Location','Unit'],
 'Stock Ledger':['Movement reference','Movement type','Item','Quantity','Location','Source reference','Remarks'],
 'Inward & Issue':['Movement type','Item','Quantity','Location','Reference','Remarks'],
 'Material Inward':['Receipt reference','Supplier / source reference','Item / material','Quantity','Unit','Warehouse location','Remarks'],
 'Material Issue':['Issue reference','Destination / department','Item / material','Quantity','Unit','Warehouse location','Remarks'],
 'Transfers':['Item','Quantity','Source location','Destination location','Transfer reference','Remarks'],
 'Reservations':['Demand reference','Item','Quantity','Required date','Remarks'],
 'Finished Box Storage':['Batch reference','Production job card reference','Finished good item ID','Warehouse location ID','Box count'],
 'Finished Box Allocation':['Dispatch request','Sales order','Finished item','Quantity','Allocation remarks'],
 'Customer Return Receipts':['Customer return reference','Dispatch shipment ID','Box codes (one per line)'],
 'Job Cards':['Sales order reference','Job card reference','Product specification','Planned quantity','Required date','Production notes'],
 'Stage Board':['Job card reference','Production stage','Planned quantity','Assigned line / machine','Stage notes'],
 'WIP & Output':['Job card reference','Production stage','Output quantity','WIP quantity','Recorded date','Remarks'],
 'Work in Progress':['Job card reference','Current production stage','WIP quantity','Unit','Last movement date','Remarks'],
 'Corrugated WIP':['Production job-card ID','Destination job-card ID','Transfer quantity','Unit','Reason'],
 'Production Output':['Job card reference','Completed production stage','Output quantity','Unit','Recorded date','Production notes'],
 'Rework':['Job card reference','Stage','Rework quantity','Reason','Disposition / follow-up'],
 'Inward Inspections':['Warehouse inward ID','Inward disposition (ACCEPT / HOLD / REJECT)','Accepted quantity','Inspection notes'],
 'Finished Box Inspections':['Warehouse finished box ID','Finished box disposition (APPROVED / HELD / REJECTED)','Inspection notes'],
 'Customer Return Inspections':['Warehouse customer return receipt ID','Customer return disposition (APPROVED / HELD / REJECTED)','Inspection notes'],
 'Inspection Reports':['Job card reference','Inspection type','Inspection date','Inspector','Result summary','Remarks'],
 'Findings':['Inspection report reference','Finding description','Severity / priority','Observed date','Remarks'],
 'Dispositions':['Finding reference','Disposition decision','Decision notes','Recorded by','Decision date'],
 'Special Attention':['Job card reference','Inspection reference','Reason for attention','Reviewer','Review notes'],
 'Breakdowns':['Machine / asset','Reported date','Breakdown description','Reported by','Priority'],
 'Repair Jobs':['Breakdown reference','Technician employee reference'],
 'Parts Usage':['Breakdown reference','Spare part reel reference','Warehouse location reference','Quantity','Reason','FIFO override reason'],
 'Operational Tests':['Breakdown reference','Operational result (PASS / FAIL)','Test note'],
 'Preventive Schedules':['Machine ID','Schedule title','Instructions','Interval days','Next due date','Active'],
 'Preventive Inspections':['Schedule ID','Inspection result (PASS / FAIL)','Inspection notes'],
 'Shipment Queue':['Dispatch request','Sales order','Allocated quantity','Planned dispatch date','Shipment notes'],
 'Pre-dispatch Inspection':['Shipment reference','Inspection date','Inspection outcome','Inspector','Findings'],
 'Loading Manifest':['Shipment reference','Vehicle / transport reference','Loading date','Loaded quantity'],
 'Challan Register':['Shipment reference','Challan reference','Challan date','Vehicle / transport reference','Transporter details'],
 'Loading & Challan':['Shipment reference','Vehicle / transport reference','Loading date','Loaded quantity','Challan reference'],
 'Transport Updates':['Shipment reference','Transport status','Update date','Remarks'],
 'Delivery Confirmation':['Shipment reference','Delivery date','Received by','Confirmation notes'],
 'Employee Register':['Employee name','Employee reference','Department','Designation','Contact details'],
 'User Accounts':['Employee reference','Username','Account status','Assigned role'],
 'Attendance':['Employee reference','Attendance date','Attendance status','Check-in','Check-out','Remarks'],
 'QR & Documents':['Employee reference','Document type','Document reference','Issue date','Expiry date','Remarks'],
 'Production Summary':['Reporting period','Production stage','Summary notes'],
 'Inventory Summary':['Reporting period','Item / material','Location','Summary notes'],
 'Sales & Dispatch':['Reporting period','Customer / order reference','Dispatch status','Summary notes'],
 'People & Attendance':['Reporting period','Department','Summary notes'],
};

const _pageGuides = <String, List<String>>{
 'Customers':['Customer name (up to 150 characters)','Customer category: PARAS or OTHERS','Active / inactive status'],
 'Box Specifications':['Specification code and name','Versioned attributes','Change reason for each specification change'],
 'Production Mappings':['Box specification reference','Finished-good item reference','One or more raw-material BOM lines with quantity per finished box and unit code','Change reason; mapping changes remain controlled and audited'],
 'Customer Orders':['Optional sales order number','Customer master reference and sales group','Approved Box Specification version reference','Quantity, unit and due date','Order notes and status'],
 'Dispatch Requests':['Existing Sales order reference','Planned shipment quantity','Warehouse allocation and Dispatch hand-off status'],
 'Customer Delivery Confirmations':['Linked Sales order and Dispatch request','Outcome: DELIVERED, PARTIAL_DELIVERY, DISCREPANCY_REPORTED, FAILED or REFUSED','Delivered quantity, customer confirmer and evidence'],
 'Customer Returns':['Linked Sales order and Dispatch request','Requested return quantity','Customer findings and evidence reference'],
 'Customer Return Resolutions':['Linked customer return','Disposition: REDELIVER or CREDIT','Accounted quantity, reason and reviewed evidence'],
 'Suppliers':['Supplier code (up to 40 characters) and name','Contact person, phone and valid email','Address, notes and active / inactive status'],
 'Purchase Orders':['Existing supplier ID','Order date and optional expected delivery date','At least one line: category, optional item ID, description, unit ID and ordered quantity','Optional unit rate and three-letter currency code; no default price is assumed'],
 'Goods Receipts':['Existing purchase order ID','Receipt date and optional supplier document number','At least one line linked to a purchase order line ID','Received quantity per linked order line'],
 'Stock Overview':['Item and location balances','Reserved and available quantity','Unit of measure'],
 'Stock Ledger':['Chronological movement history','Source document reference','Inward, issue and transfer traceability'],
 'Inward & Issue':['Movement type and reference','Item and quantity','Location and remarks'],
 'Material Inward':['Supplier or source reference','Received material and quantity','Warehouse location and receipt notes'],
 'Material Issue':['Authorised destination','Issued material and quantity','Warehouse location and issue notes'],
 'Transfers':['Source and destination','Transferred items and quantities','Transfer status'],
 'Reservations':['Demand reference','Reserved quantity','Reservation status'],
 'Finished Box Storage':['Production job card reference','Finished-good item and warehouse location','Received batch box count','Individual box QR lookup after receipt'],
 'Finished Box Allocation':['Dispatch request linkage','Finished goods selection','Allocated quantity and status'],
 'Customer Return Receipts':['Existing Sales customer-return reference','Dispatch shipment reference','Scan or enter each physical returned box code','Quality inspection remains a separate Quality workflow'],
 'Job Cards':['Sales order linkage','Product specification','Planned production quantity','Due date and job status'],
 'Stage Board':['Corrugation','Printing','Slotting','Gluing','Stage progress and queue'],
 'WIP & Output':['Work in progress','Recorded output','Production stage history'],
 'Work in Progress':['Job card and current stage','Quantity held between stages','Last movement and traceability'],
 'Corrugated WIP':['Production job-card ID for the corrugated buffer lookup','Movement history: receipt, issue and reversal','Buffer transfer requires destination job-card ID, positive quantity, unit and reason'],
 'Production Output':['Completed job-card quantity','Production stage and unit','Recorded output date and reference'],
 'Rework':['Affected job and stage','Rework reason and quantity','Follow-up disposition'],
 'Inward Inspections':['Warehouse inward receipt reference','Accept, hold or reject disposition','Accepted quantity and inspection notes'],
 'Finished Box Inspections':['Individually identified Warehouse finished box','Approved, held or rejected disposition','Inspection notes; Warehouse applies stock disposition'],
 'Customer Return Inspections':['Warehouse customer-return receipt reference','Approved, held or rejected disposition','Inspection notes; distinct from dispatch delivery confirmation'],
 'Inspection Reports':['Inspection context','Inspector and date','Report result and references'],
 'Findings':['Finding description','Source inspection','Severity and follow-up'],
 'Dispositions':['Finding linkage','Disposition decision','Decision notes and ownership'],
 'Special Attention':['Reason for secondary review','Linked job / inspection','Review outcome'],
 'Breakdowns':['Machine and reported issue','Priority and report details','Repair linkage'],
 'Repair Jobs':['Linked breakdown','Assign an active Maintenance technician','Start repair against the assigned breakdown'],
 'Parts Usage':['Linked breakdown in repair progress','Warehouse spare-part reel and location','Quantity, reason and FIFO override reason where applicable'],
 'Operational Tests':['Linked breakdown','Operational pass / fail result','Technician test note'],
 'Preventive Schedules':['Registered machine reference','Schedule title and instructions','Interval from 1 to 3650 days','Next due date and active state'],
 'Preventive Inspections':['Linked preventive schedule','PASS / FAIL result','Inspection notes and history'],
 'Shipment Queue':['Dispatch request and order','Warehouse allocation status','Shipment preparation'],
 'Pre-dispatch Inspection':['Shipment linkage','Inspection result','Findings and clearance'],
 'Loading Manifest':['Warehouse allocation reference','Physical loaded quantity','Difference from allocated quantity'],
 'Challan Register':['Shipment and challan references','Document date and transporter','Document traceability'],
 'Loading & Challan':['Shipment and vehicle','Loaded quantity','Challan details'],
 'Transport Updates':['Shipment reference','Transport status history','Update notes'],
 'Delivery Confirmation':['Delivery reference','Receiver confirmation','Delivery date and notes'],
 'Employee Register':['Employee identity','Department and designation','Contact information'],
 'User Accounts':['Linked employee','Username and account status','Role assignment'],
 'Attendance':['Employee and date','Attendance status','Check-in and check-out'],
 'QR & Documents':['Employee document references','Document type and dates','Expiry review'],
 'Production Summary':['Reporting period','Production-stage summary','Output and WIP context'],
 'Inventory Summary':['Reporting period','Stock summary','Location context'],
 'Sales & Dispatch':['Reporting period','Sales order context','Dispatch progress'],
 'People & Attendance':['Reporting period','Department summary','Attendance context'],
};

class _InsightsReportPage extends StatefulWidget {
  const _InsightsReportPage({required this.title, required this.description, required this.icon});
  final String title, description;
  final IconData icon;
  @override
  State<_InsightsReportPage> createState() => _InsightsReportPageState();
}

class _InsightsReportPageState extends State<_InsightsReportPage> {
  DateTimeRange? _range;
  @override
  Widget build(BuildContext context) {
    final period = _range == null ? 'All available periods' : MaterialLocalizations.of(context).formatShortDate(_range!.start) + ' – ' + MaterialLocalizations.of(context).formatShortDate(_range!.end);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Management data not connected', message: 'Only summaries authorised for the signed-in role will be displayed. No figures are generated or assumed in this frontend.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 650;
        final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(widget.description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFFAFBCB5))),
        ]);
        final choosePeriod = OutlinedButton.icon(onPressed: () async {
          final picked = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDateRange: _range);
          if (picked != null) setState(() => _range = picked);
        }, icon: const Icon(Icons.date_range_outlined), label: Text(period));
        return narrow
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [heading, const SizedBox(height: 12), choosePeriod])
            : Row(children: [Expanded(child: heading), choosePeriod]);
      }),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, constraints) {
        final count = constraints.maxWidth >= 900 ? 3 : constraints.maxWidth >= 560 ? 2 : 1;
        return GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: count, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: count == 1 ? 4.2 : 2.4, children: [
          _AttendanceMetric(label: widget.title == 'Production Summary' ? 'Recorded output' : widget.title == 'Inventory Summary' ? 'Stock items' : widget.title == 'Sales & Dispatch' ? 'Orders' : 'Employees', value: '—'),
          _AttendanceMetric(label: widget.title == 'Production Summary' ? 'Work in progress' : widget.title == 'Inventory Summary' ? 'Reserved stock' : widget.title == 'Sales & Dispatch' ? 'Dispatches' : 'Attendance records', value: '—'),
          _AttendanceMetric(label: 'Last updated', value: '—'),
        ]);
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Trend and breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        Center(child: Column(children: [Icon(widget.icon, size: 36, color: const Color(0xFF89968E)), const SizedBox(height: 8), const Text('No report data loaded', style: TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 4), const Text('Charts and breakdowns will appear when authorised report data is connected.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))])),
        const SizedBox(height: 18),
      ]))),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Report detail', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Measure'), _AttendanceColumnLabel('Department / category'), _AttendanceColumnLabel('Period'), _AttendanceColumnLabel('Value'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 16),
        const Center(child: Text('No authorised report rows loaded', style: TextStyle(color: Color(0xFFAFBCB5)))),
        const SizedBox(height: 16),
      ]))),
    ]);
  }
}
class _InsightsWorkspace extends StatefulWidget {
  const _InsightsWorkspace();
  @override
  State<_InsightsWorkspace> createState() => _InsightsWorkspaceState();
}
class _InsightsWorkspaceState extends State<_InsightsWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Management overview'),
    _WorkspacePageDefinition('Production Summary', Icons.precision_manufacturing_outlined, 'Authorised production summaries'),
    _WorkspacePageDefinition('Inventory Summary', Icons.inventory_2_outlined, 'Authorised stock summaries'),
    _WorkspacePageDefinition('Sales & Dispatch', Icons.local_shipping_outlined, 'Order and shipment summaries'),
    _WorkspacePageDefinition('People & Attendance', Icons.groups_outlined, 'Authorised workforce summaries'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'MANAGEMENT', title: 'Management Insights',
    subtitle: 'Authorised operational summaries across departments.',
    icon: Icons.insights_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Management overview',
          description: 'Only summaries permitted by the signed-in user role will be available.',
          items: [
            _OverviewLink('Production Summary', 'Review authorised production performance information.', Icons.precision_manufacturing_outlined, 1),
            _OverviewLink('Inventory Summary', 'Review authorised inventory and stock summaries.', Icons.inventory_2_outlined, 2),
            _OverviewLink('Sales & Dispatch', 'Review authorised order and shipment summaries.', Icons.local_shipping_outlined, 3),
            _OverviewLink('People & Attendance', 'Review authorised workforce summaries.', Icons.groups_outlined, 4),
          ], onOpen: (value) => setState(() => _page = value))
      : _InsightsReportPage(title: _pages[_page].label, description: _pages[_page].description, icon: _pages[_page].icon),
  );
}



class _AttendancePage extends StatefulWidget {
  const _AttendancePage();
  @override
  State<_AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<_AttendancePage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String _status = 'All statuses';
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(_month);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Attendance data not connected', message: 'The attendance workspace is ready. Employee punches, corrections and summaries will load after API integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 650;
        final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Attendance register', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(monthLabel, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFAFBCB5))),
        ]);
        final chooseMonth = OutlinedButton.icon(onPressed: () async {
          final picked = await showDatePicker(context: context, initialDate: _month, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDatePickerMode: DatePickerMode.year);
          if (picked != null) setState(() => _month = DateTime(picked.year, picked.month));
        }, icon: const Icon(Icons.calendar_month_outlined), label: const Text('Choose month'));
        return narrow
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [heading, const SizedBox(height: 12), chooseMonth])
            : Row(children: [Expanded(child: heading), chooseMonth]);
      }),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, constraints) {
        final count = constraints.maxWidth > 900 ? 4 : constraints.maxWidth > 560 ? 2 : 1;
        return GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: count, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: count == 1 ? 4.0 : 2.2, children: const [
          _AttendanceMetric(label: 'Present', value: '—'),
          _AttendanceMetric(label: 'Absent', value: '—'),
          _AttendanceMetric(label: 'Not marked', value: '—'),
          _AttendanceMetric(label: 'Awaiting sync', value: '—'),
        ]);
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
        LayoutBuilder(builder: (context, constraints) {
          final search = TextField(onChanged: (value) => setState(() => _query = value), decoration: _localizedDecoration(context, InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search employee', border: OutlineInputBorder(), isDense: true)));
          final status = DropdownButtonFormField<String>(value: _status, decoration: _localizedDecoration(context, InputDecoration(labelText: 'Attendance status', border: OutlineInputBorder(), isDense: true)), items: const ['All statuses', 'Present', 'Absent'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _status = v ?? 'All statuses'));
          return constraints.maxWidth < 560
              ? Column(children: [search, const SizedBox(height: 10), status])
              : Row(children: [Expanded(child: search), const SizedBox(width: 10), SizedBox(width: 180, child: status)]);
        }),
        const SizedBox(height: 10),
        if (_query.isNotEmpty || _status != 'All statuses') ...[
          Align(alignment: Alignment.centerLeft, child: Wrap(spacing: 7, runSpacing: 7, children: [
            if (_query.trim().isNotEmpty)
              Chip(
                avatar: const Icon(Icons.search, size: 15),
                label: Text('Employee: ' + _query.trim()),
                onDeleted: () => setState(() => _query = ''),
              ),
            if (_status != 'All statuses')
              Chip(
                avatar: const Icon(Icons.flag_outlined, size: 15),
                label: Text(_status),
                onDeleted: () => setState(() => _status = 'All statuses'),
              ),
          ])),
          Align(alignment: Alignment.centerRight, child: TextButton.icon(
            onPressed: () => setState(() { _query = ''; _status = 'All statuses'; }),
            icon: const Icon(Icons.filter_alt_off), label: const Text('Clear filters'),
          )),
        ],
        const SizedBox(height: 14),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Employee'), _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Status'), _AttendanceColumnLabel('Check-in'), _AttendanceColumnLabel('Check-out'), _AttendanceColumnLabel('Recorded by'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 24),
        const Icon(Icons.calendar_today_outlined, size: 34, color: Color(0xFF89968E)),
        const SizedBox(height: 10),
        Text(_query.isNotEmpty || _status != 'All statuses' ? 'No matching attendance records' : 'No attendance records loaded', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Text(_query.isNotEmpty || _status != 'All statuses' ? 'Clear filters or adjust the search to see records.' : 'Records for the selected month will appear after API integration.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFAFBCB5))),
        const SizedBox(height: 20),
      ]))),
    ]);
  }
}

class _AttendanceMetric extends StatelessWidget {
  const _AttendanceMetric({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF293630), Color(0xFF1A241F)],
        ),
        border: Border.all(color: const Color(0xFF46564C)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 5))],
      ),
      child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Row(children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5)))),
          const Icon(Icons.stacked_bar_chart_outlined, size: 16, color: Color(0xFF829486)),
        ]),
        const SizedBox(height: 7),
        Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      ])),
    ),
  );
}

class _AttendanceColumnLabel extends StatelessWidget {
  const _AttendanceColumnLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => SizedBox(width: 132, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10), child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: const Color(0xFFB7C8B2), fontWeight: FontWeight.w700))));
}
class _EmployeeDocumentsPage extends StatelessWidget {
  const _EmployeeDocumentsPage({required this.showQr});
  final bool showQr;

  @override
  Widget build(BuildContext context) {
    final title = showQr ? 'Employee QR codes' : 'Employee documents';
    final qrCard = Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF202C26), Color(0xFF151D19)]),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.qr_code_2_outlined, color: Color(0xFFD0DEC9)),
            const SizedBox(width: 9),
            Expanded(child: Text('Employee QR identity', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 16),
          Center(child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(color: const Color(0xFF18211E), border: Border.all(color: const Color(0xFF46564C)), borderRadius: BorderRadius.circular(16)),
            child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.qr_code_2_outlined, size: 84, color: Color(0xFF89968E)),
              SizedBox(height: 8),
              Text('QR unavailable', style: TextStyle(color: Color(0xFFAFBCB5,))),
            ]),
          )),
          const SizedBox(height: 14),
          const Center(child: Text('Select an employee after the employee register is connected.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
        ]),
      ),
    );
    final documentCard = Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF202C26), Color(0xFF151D19)])),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.folder_open_outlined, color: Color(0xFFD0DEC9)),
            const SizedBox(width: 9),
            Expanded(child: Text('Employee document register', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 8),
          const Text('Document references, issue dates and expiry review.'),
          const SizedBox(height: 14),
          const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            _AttendanceColumnLabel('Document type'), _AttendanceColumnLabel('Reference'), _AttendanceColumnLabel('Issue date'), _AttendanceColumnLabel('Expiry date'), _AttendanceColumnLabel('Status'),
          ])),
          const Divider(color: Color(0xFF35423D)),
          const SizedBox(height: 20),
          const Center(child: Icon(Icons.folder_open_outlined, size: 34, color: Color(0xFF89968E))),
          const SizedBox(height: 10),
          const Center(child: Text('No employee documents loaded', style: TextStyle(fontWeight: FontWeight.w700))),
          const SizedBox(height: 5),
          const Center(child: Text('Document metadata will appear after secure API access is connected.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
        ]),
      ),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _IntegrationStatusPanel(
        title: showQr ? 'Employee QR service not connected' : 'Employee document service not connected',
        message: showQr
            ? 'QR identity and revocation state will appear after employee APIs are connected.'
            : 'Only authorised document metadata will appear after secure document access is connected.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      Text(showQr ? 'Employee identity QR codes and their current status.' : 'Employee document references, issue dates and expiry review.'),
      const SizedBox(height: 16),
      if (showQr) qrCard else documentCard,
      const SizedBox(height: 14),
      _IntegrationStatusPanel(
        title: showQr ? 'Identity and access boundary' : 'Secure document handling',
        message: showQr
            ? 'QR payloads are issued and revoked by the server. This preview does not generate a usable employee credential.'
            : 'File retrieval and printing remain disabled in this frontend-only phase. Document access will follow server permissions.',
        icon: Icons.lock_outline,
      ),
    ]);
  }
}
class _EmployeeWorkspace extends StatefulWidget {
  const _EmployeeWorkspace();
  @override
  State<_EmployeeWorkspace> createState() => _EmployeeWorkspaceState();
}
class _EmployeeWorkspaceState extends State<_EmployeeWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'People and access overview'),
    _WorkspacePageDefinition('Employee Register', Icons.badge_outlined, 'Employee profiles and employment status'),
    _WorkspacePageDefinition('User Accounts', Icons.manage_accounts_outlined, 'Individual accounts and role access'),
    _WorkspacePageDefinition('Attendance', Icons.calendar_month_outlined, 'Daily attendance and history'),
    _WorkspacePageDefinition('Employee QR Codes', Icons.qr_code_2_outlined, 'Employee identity QR issuance and revocation'),
    _WorkspacePageDefinition('Employee Documents', Icons.folder_open_outlined, 'Employee document references and expiry review'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PEOPLE & ACCESS', title: 'Employees & Users',
    subtitle: 'Employee records, individual accounts, attendance and documents.',
    icon: Icons.badge_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'People & access overview',
          description: 'Employee records and account permissions are separate administrative areas.',
          items: [
            _OverviewLink('Employee Register', 'Create, search, update, archive and restore employee records.', Icons.badge_outlined, 1),
            _OverviewLink('User Accounts', 'Manage individual accounts and role/department access.', Icons.manage_accounts_outlined, 2),
            _OverviewLink('Attendance', 'Review daily attendance and attendance history.', Icons.calendar_month_outlined, 3),
            _OverviewLink('Employee QR Codes', 'Review employee identity QR issuance and revocation.', Icons.qr_code_2_outlined, 4),
            _OverviewLink('Employee Documents', 'Review document references and expiry dates.', Icons.folder_open_outlined, 5),
          ], onOpen: (value) => setState(() => _page = value))
      : _page == 3 ? const _AttendancePage()
      : _page == 4 ? const _EmployeeDocumentsPage(showQr: true)
      : _page == 5 ? const _EmployeeDocumentsPage(showQr: false)
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No records to display',
          emptyMessage: 'Verified employee-management API integration is required before records appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Employee ID', 'Employee', 'Department', 'Designation', 'Status'],
            2 => const ['User', 'Employee', 'Role', 'Department', 'Account status'],
            3 => const ['Employee', 'Date', 'Attendance status', 'Recorded by', 'Updated'],
            _ => const ['Employee', 'QR status', 'Document type', 'Updated'],
          }),
  );
}

class _BreakdownsPage extends StatelessWidget {
  const _BreakdownsPage({required this.page});
  final _WorkspacePageDefinition page;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _ProcessFlowPanel(title: 'Maintenance response flow', steps: ['Breakdown reported', 'Repair and parts', 'Operational test'], note: 'The maintenance register tracks the issue through repair and the technician test. Server workflow rules will govern state changes after integration.'),
    const SizedBox(height: 16),
    _DepartmentRecordPage(title: page.label, description: page.description, emptyTitle: 'No breakdown records to display', emptyMessage: 'Reported machine breakdowns will appear after the Maintenance API is connected.', icon: page.icon, columns: const ['Breakdown reference', 'Machine / asset', 'Reported date', 'Issue summary', 'Assigned technician', 'Status']),
  ]);
}
class _MaintenanceWorkspace extends StatefulWidget {
  const _MaintenanceWorkspace();
  @override
  State<_MaintenanceWorkspace> createState() => _MaintenanceWorkspaceState();
}
class _MaintenanceWorkspaceState extends State<_MaintenanceWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Maintenance overview'),
    _WorkspacePageDefinition('Breakdowns', Icons.warning_amber_outlined, 'Open and historical breakdowns'),
    _WorkspacePageDefinition('Repair Jobs', Icons.handyman_outlined, 'Repair work orders and technician activity'),
    _WorkspacePageDefinition('Parts Usage', Icons.build_outlined, 'Spare parts consumed during maintenance work'),
    _WorkspacePageDefinition('Operational Tests', Icons.fact_check_outlined, 'Technician verification and machine readiness'),
    _WorkspacePageDefinition('Preventive Schedules', Icons.event_repeat_outlined, 'Recurring machine maintenance schedules'),
    _WorkspacePageDefinition('Preventive Inspections', Icons.fact_check_outlined, 'Recorded outcomes of scheduled maintenance inspections'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'MAINTENANCE DEPARTMENT', title: 'Maintenance',
    subtitle: 'Breakdowns, repairs, spare parts and machine readiness.',
    icon: Icons.handyman_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Maintenance overview',
          description: 'Track breakdowns through repair and technician verification.',
          items: [
            _OverviewLink('Breakdowns', 'Review open and historical machine breakdowns.', Icons.warning_amber_outlined, 1),
            _OverviewLink('Repair Jobs', 'Review repair work orders and technician activity.', Icons.handyman_outlined, 2),
            _OverviewLink('Parts Usage', 'Review spare parts consumed during maintenance work.', Icons.build_outlined, 3),
            _OverviewLink('Operational Tests', 'Review technician tests and readiness verification.', Icons.fact_check_outlined, 4),
            _OverviewLink('Preventive Schedules', 'Maintain recurring machine maintenance schedules.', Icons.event_repeat_outlined, 5),
            _OverviewLink('Preventive Inspections', 'Record results against scheduled maintenance.', Icons.fact_check_outlined, 6),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 1 ? _BreakdownsPage(page: _pages[_page])
      : _page == 5 ? const _PreventiveSchedulesPage()
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No maintenance records to display',
          emptyMessage: 'Verified maintenance data is required before machine records appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            2 => const ['Repair job', 'Breakdown reference', 'Repair activity', 'Technician', 'Status'],
            3 => const ['Part', 'Part reference', 'Repair job', 'Quantity used', 'Recorded date'],
            4 => const ['Breakdown', 'Operational result', 'Test note', 'Recorded by', 'Recorded date'],
            5 => const ['Machine', 'Schedule title', 'Interval (days)', 'Next due date', 'Active'],
            _ => const ['Schedule', 'Machine', 'Inspection result', 'Performed by', 'Performed date'],
          }),
  );
}

class _PreventiveSchedulesPage extends StatefulWidget {
  const _PreventiveSchedulesPage();
  @override
  State<_PreventiveSchedulesPage> createState() => _PreventiveSchedulesPageState();
}

class _PreventiveSchedulesPageState extends State<_PreventiveSchedulesPage> {
  String _machineQuery = '';
  String _status = 'All schedules';

  void _newScheduleDraft() {
    final fields = {
      'Machine ID': TextEditingController(),
      'Schedule title': TextEditingController(),
      'Instructions': TextEditingController(),
      'Interval days (1–3650)': TextEditingController(),
      'Next due date': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    bool active = true;
    showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, refresh) => AlertDialog(
      title: const Text('New preventive schedule draft'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'The schedule is associated with a registered machine. This preview does not create a schedule or trigger reminders.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Next due date',
            maxLines: entry.key == 'Instructions' ? 4 : 1,
            keyboardType: entry.key.startsWith('Interval') ? TextInputType.number : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Required';
              if (entry.key == 'Machine ID' && !(RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                final days = int.tryParse(text);
                if (days == null || days < 1 || days > 3650) return 'Enter a whole number from 1 to 3650';
              }
              return null;
            },
            onTap: entry.key == 'Next due date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Next due date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Schedule active'), value: active, onChanged: (value) => refresh(() => active = value)),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review preventive schedule'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not saved', message: 'No preventive schedule or due-date reminder has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('Active: ' + (active ? 'Yes' : 'No'))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review schedule')),
      ],
    ))).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Preventive Schedules');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Preventive maintenance service not connected', message: 'Schedules belong to registered machines and include a title, instructions, interval, next due date and active state. Due-date alerts will only be shown when the service is connected.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Preventive maintenance schedules', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newScheduleDraft, icon: const Icon(Icons.add), label: const Text('New schedule draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Maintain planned maintenance cadence separately from breakdown repair work.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
        final search = TextField(onChanged: (value) => setState(() => _machineQuery = value), decoration: _localizedDecoration(context, const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search machine reference', border: OutlineInputBorder(), isDense: true)));
        final status = DropdownButtonFormField<String>(
          value: _status,
          isExpanded: true,
          decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Schedule status', border: OutlineInputBorder(), isDense: true)),
          items: const ['All schedules', 'Active', 'Inactive'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (value) => setState(() => _status = value ?? 'All schedules'),
        );
        final clear = OutlinedButton.icon(onPressed: _machineQuery.isEmpty && _status == 'All schedules' ? null : () => setState(() { _machineQuery = ''; _status = 'All schedules'; }), icon: const Icon(Icons.filter_alt_off), label: const Text('Clear'));
        return constraints.maxWidth < 620
            ? Column(children: [search, const SizedBox(height: 10), status, const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: clear)])
            : Row(children: [Expanded(flex: 3, child: search), const SizedBox(width: 10), Expanded(child: status), const SizedBox(width: 10), clear]);
      }))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Schedule'), _AttendanceColumnLabel('Interval'), _AttendanceColumnLabel('Next due'), _AttendanceColumnLabel('Active'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Icon(_machineQuery.isNotEmpty || _status != 'All schedules' ? Icons.filter_alt_off : Icons.event_repeat_outlined, size: 34, color: const Color(0xFF89968E)),
        const SizedBox(height: 10),
        Center(child: Text(_machineQuery.isNotEmpty || _status != 'All schedules' ? 'No schedules match these filters' : 'No preventive schedules loaded', style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Machine schedules and due dates will appear after Maintenance API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Separate preventive workflow', message: 'A schedule defines the maintenance cadence. A preventive inspection records the actual result and notes against that schedule; neither creates a breakdown repair job.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _DispatchExecutionPage extends StatefulWidget {
  const _DispatchExecutionPage({required this.challan});
  final bool challan;
  @override
  State<_DispatchExecutionPage> createState() => _DispatchExecutionPageState();
}

class _DispatchExecutionPageState extends State<_DispatchExecutionPage> {
  void _newDraft() {
    final fields = widget.challan
        ? const ['Shipment reference', 'Challan reference', 'Challan date', 'Vehicle / transport reference', 'Transporter details']
        : const ['Shipment reference', 'Vehicle / transport reference', 'Loading date', 'Loaded quantity'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    final formKey = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(widget.challan ? 'New challan draft' : 'New loading draft'),
      content: SizedBox(width: 520, child: SingleChildScrollView(child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        _IntegrationStatusPanel(
          title: 'Local draft only',
          message: widget.challan
              ? 'This preview does not issue or submit a challan.'
              : 'This preview does not update stock or submit a loading transaction.',
          icon: Icons.edit_note_outlined,
        ),
        const SizedBox(height: 14),
        for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
          controller: controllers[field],
          readOnly: field.toLowerCase().contains('date'),
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return 'Required';
            if (field == 'Loaded quantity') {
              final quantity = double.tryParse(text);
              if (quantity == null || quantity <= 0) return 'Enter a quantity greater than zero';
            }
            return null;
          },
          keyboardType: field.toLowerCase().contains('quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          onTap: field.toLowerCase().contains('date') ? () async {
            final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (picked != null) controllers[field]!.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
          } : null,
          decoration: _localizedDecoration(context, InputDecoration(
            labelText: field,
            border: const OutlineInputBorder(),
            suffixIcon: field.toLowerCase().contains('date') ? const Icon(Icons.calendar_today_outlined) : null,
          )),
        )),
      ])))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!formKey.currentState!.validate()) return;
          final values = {for (final field in fields) field: controllers[field]!.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: Text(widget.challan ? 'Review challan draft' : 'Review loading draft'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No dispatch record has been created.', icon: Icons.visibility_outlined),
              for (final field in fields) Padding(padding: const EdgeInsets.only(top: 8), child: Text(field + ': ' + (values[field]!.isEmpty ? '—' : values[field]!))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review draft')),
      ],
    )).whenComplete(() { for (final controller in controllers.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final challan = widget.challan;
    final pageTitle = challan ? 'Challan Register' : 'Loading Manifest';
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor(pageTitle);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _IntegrationStatusPanel(
        title: challan ? 'Challan service not connected' : 'Loading service not connected',
        message: challan
            ? 'Challan references and issue details will appear after Dispatch APIs are connected.'
            : 'Loading records will appear after Dispatch APIs are connected. This page does not allocate or deduct stock.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text(challan ? 'Challan register' : 'Loading manifest', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newDraft, icon: const Icon(Icons.add), label: Text(challan ? 'New challan draft' : 'New loading draft')),
      ]),
      const SizedBox(height: 5),
      Text(challan
          ? 'Maintain the document reference associated with a shipment after loading details are recorded.'
          : 'Record physical loading against quantities already allocated by Warehouse.'),
      const SizedBox(height: 16),
      if (!challan) ...[
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Loading record', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const Wrap(spacing: 10, runSpacing: 10, children: [
            _LoadingFieldPlaceholder(label: 'Shipment reference'),
            _LoadingFieldPlaceholder(label: 'Vehicle / transport reference'),
            _LoadingFieldPlaceholder(label: 'Loading date'),
            _LoadingFieldPlaceholder(label: 'Loaded quantity'),
          ]),
        ]))),
        const SizedBox(height: 14),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Allocated loading lines', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            _AttendanceColumnLabel('Allocated item'), _AttendanceColumnLabel('Allocated quantity'), _AttendanceColumnLabel('Loaded quantity'), _AttendanceColumnLabel('Balance'),
          ])),
          const Divider(color: Color(0xFF35423D)),
          const SizedBox(height: 20),
          const Center(child: Icon(Icons.inventory_2_outlined, size: 34, color: Color(0xFF89968E))),
          const SizedBox(height: 10),
          const Center(child: Text('No shipment manifest loaded', style: TextStyle(fontWeight: FontWeight.w700))),
          const SizedBox(height: 5),
          const Center(child: Text('Manifest lines will be populated from verified Warehouse allocation.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
          const SizedBox(height: 18),
        ]))),
        const SizedBox(height: 12),
        const _IntegrationStatusPanel(title: 'Warehouse allocation remains authoritative', message: 'Dispatch records physical loading only. It cannot allocate, reserve or deduct warehouse stock.', icon: Icons.inventory_outlined),
      ] else ...[
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Challan details', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const Wrap(spacing: 10, runSpacing: 10, children: [
            _LoadingFieldPlaceholder(label: 'Shipment reference'),
            _LoadingFieldPlaceholder(label: 'Challan reference'),
            _LoadingFieldPlaceholder(label: 'Challan date'),
            _LoadingFieldPlaceholder(label: 'Vehicle / transport reference'),
            _LoadingFieldPlaceholder(label: 'Transporter details'),
          ]),
          const SizedBox(height: 16),
          const _IntegrationStatusPanel(title: 'Document register only', message: 'This page records challan details. It does not confirm delivery or alter inventory.', icon: Icons.receipt_long_outlined),
        ]))),
      ],
    ]);
  }
}

class _LoadingFieldPlaceholder extends StatelessWidget {
  const _LoadingFieldPlaceholder({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => SizedBox(width: 230, child: InputDecorator(decoration: _localizedDecoration(context, InputDecoration(border: OutlineInputBorder(), isDense: true).copyWith(labelText: label)), child: const Text('Awaiting integration', style: TextStyle(color: Color(0xFF89968E), fontSize: 12))));
}
class _DispatchWorkspace extends StatefulWidget {
  const _DispatchWorkspace();
  @override
  State<_DispatchWorkspace> createState() => _DispatchWorkspaceState();
}
class _DispatchWorkspaceState extends State<_DispatchWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Dispatch overview'),
    _WorkspacePageDefinition('Shipment Queue', Icons.local_shipping_outlined, 'Warehouse-allocated shipments'),
    _WorkspacePageDefinition('Pre-dispatch Inspection', Icons.fact_check_outlined, 'Quality inspection hand-off'),
    _WorkspacePageDefinition('Loading Manifest', Icons.inventory_2_outlined, 'Physical loading against allocated shipment quantities'),
    _WorkspacePageDefinition('Challan Register', Icons.receipt_long_outlined, 'Shipment challan references and issue details'),
    _WorkspacePageDefinition('Transport Updates', Icons.route_outlined, 'Transporter and shipment progress'),
    _WorkspacePageDefinition('Delivery Confirmation', Icons.task_alt_outlined, 'Customer delivery status'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'DISPATCH DEPARTMENT', title: 'Dispatch',
    subtitle: 'Shipment execution, loading, challans and delivery progress.',
    icon: Icons.local_shipping_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Dispatch overview',
          description: 'Dispatch executes shipments after Warehouse allocation and the required Quality checks.',
          items: [
            _OverviewLink('Shipment Queue', 'Review shipments ready for execution.', Icons.local_shipping_outlined, 1),
            _OverviewLink('Pre-dispatch Inspection', 'Review the Quality inspection hand-off.', Icons.fact_check_outlined, 2),
            _OverviewLink('Loading Manifest', 'Record physical loading against allocated quantities.', Icons.inventory_2_outlined, 3),
            _OverviewLink('Challan Register', 'Maintain shipment challan references and issue details.', Icons.receipt_long_outlined, 4),
            _OverviewLink('Transport Updates', 'Review transporter and shipment progress.', Icons.route_outlined, 5),
            _OverviewLink('Delivery Confirmation', 'Track customer delivery separately from dispatch completion.', Icons.task_alt_outlined, 6),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 3 ? const _DispatchExecutionPage(challan: false)
      : _page == 4 ? const _DispatchExecutionPage(challan: true)
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No dispatch records to display',
          emptyMessage: 'Verified shipment data is required before dispatch records appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Shipment', 'Sales order', 'Allocation', 'Planned date', 'Status'],
            2 => const ['Inspection', 'Shipment', 'Inspector', 'Outcome', 'Date'],
            5 => const ['Shipment', 'Transporter', 'Update', 'Recorded date', 'Status'],
            _ => const ['Shipment', 'Delivered quantity', 'Customer', 'Confirmed by', 'Date'],
          }),
  );
}

class _InspectionReportsPage extends StatefulWidget {
  const _InspectionReportsPage();
  @override
  State<_InspectionReportsPage> createState() => _InspectionReportsPageState();
}

class _InspectionReportsPageState extends State<_InspectionReportsPage> {
  String _query = '';
  String _inspectionType = '';

  void _newDraft() {
    const fields = ['Job card reference', 'Inspection type', 'Inspection date', 'Inspector', 'Report summary', 'Evidence reference', 'Notes'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('New inspection report draft'),
      content: SizedBox(width: 520, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const _IntegrationStatusPanel(title: 'Report draft only', message: 'This form captures report context only. No inspection checklist, tolerance or quality decision is prefilled.', icon: Icons.edit_note_outlined),
        const SizedBox(height: 14),
        for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(
          controller: controllers[field],
          readOnly: field.toLowerCase().contains('date'),
          maxLines: field.toLowerCase().contains('summary') || field.toLowerCase().contains('notes') ? 3 : 1,
          onTap: field.toLowerCase().contains('date') ? () async {
            final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (picked != null) controllers[field]!.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
          } : null,
          decoration: _localizedDecoration(context, InputDecoration(labelText: field, border: const OutlineInputBorder(), suffixIcon: field.toLowerCase().contains('date') ? const Icon(Icons.calendar_today_outlined) : null)),
        )),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          final values = {for (final field in fields) field: controllers[field]!.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review inspection report'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No inspection record or quality disposition has been created.', icon: Icons.visibility_outlined),
              for (final field in fields) Padding(padding: const EdgeInsets.only(top: 8), child: Text(field + ': ' + (values[field]!.isEmpty ? '—' : values[field]!))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review draft')),
      ],
    )).whenComplete(() { for (final c in controllers.values) { c.dispose(); } });
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(title: 'Inspection reports not connected', message: 'Report metadata and evidence will appear after Quality APIs are connected. No checklist or numerical tolerance is assumed in this screen.', icon: Icons.cloud_off_outlined),
    const SizedBox(height: 20),
    LayoutBuilder(builder: (context, constraints) {
      final heading = Text('Inspection reports', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700));
      final action = WorkspaceAccessScope.of(context).canCreateDraftFor('Inspection Reports')
          ? FilledButton.icon(onPressed: _newDraft, icon: const Icon(Icons.add), label: const Text('New report draft'))
          : const SizedBox.shrink();
      return constraints.maxWidth < 560
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [heading, const SizedBox(height: 10), action])
          : Row(children: [Expanded(child: heading), action]);
    }),
    const SizedBox(height: 5),
    const Text('Inspection report register, context and linked findings.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
      LayoutBuilder(builder: (context, constraints) {
        final search = TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: _localizedDecoration(context, InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search job card or report reference', border: const OutlineInputBorder(), isDense: true)),
        );
        final inspectionType = TextField(
          onChanged: (value) => setState(() => _inspectionType = value),
          decoration: _localizedDecoration(context, InputDecoration(labelText: 'Inspection type', border: const OutlineInputBorder(), isDense: true)),
        );
        return constraints.maxWidth < 560
            ? Column(children: [search, const SizedBox(height: 10), inspectionType])
            : Row(children: [Expanded(child: search), const SizedBox(width: 10), SizedBox(width: 210, child: inspectionType)]);
      }),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: Wrap(spacing: 8, children: [
        if (_query.isNotEmpty || _inspectionType.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => setState(() { _query = ''; _inspectionType = ''; }),
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('Clear filters'),
          ),
        Chip(label: Text(_inspectionType.isEmpty ? 'All inspection types' : _inspectionType), visualDensity: VisualDensity.compact),
      ])),
      const SizedBox(height: 14),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Report reference'), _AttendanceColumnLabel('Job card'), _AttendanceColumnLabel('Inspection date'), _AttendanceColumnLabel('Inspector'), _AttendanceColumnLabel('Report status'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 18),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF202C26), Color(0xFF151D19)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF46564C)),
          boxShadow: const [
            BoxShadow(color: Color(0x44000000), blurRadius: 18, offset: Offset(0, 8)),
            BoxShadow(color: Color(0x223D5948), blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
        child: Column(children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF40574A), Color(0xFF293630)],
              ),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFF5B705F)),
              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: const Icon(Icons.fact_check_outlined, size: 27, color: Color(0xFFD0DEC9)),
          ),
          const SizedBox(height: 12),
          Text(_query.isNotEmpty || _inspectionType.isNotEmpty ? 'No reports match the selected filters yet' : 'No inspection reports loaded', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          const Text('Reports will appear when the Quality service is connected.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 12),
          const Chip(
            avatar: Icon(Icons.cloud_off_outlined, size: 15),
            label: Text('Waiting for Quality API'),
            visualDensity: VisualDensity.compact,
          ),
        ]),
      ),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 14),
    Text('Report structure', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    for (final part in const ['Inspection context and reference', 'Inspector and inspection date', 'Recorded observations and evidence', 'Linked findings and follow-up'])
      Card(child: ListTile(leading: const Icon(Icons.segment_outlined), title: Text(part), subtitle: const Text('Report information will be shown here after API integration.'))),
  ]);
}
class _QualityWorkspace extends StatefulWidget {
  const _QualityWorkspace();
  @override
  State<_QualityWorkspace> createState() => _QualityWorkspaceState();
}
class _QualityWorkspaceState extends State<_QualityWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Quality overview'),
    _WorkspacePageDefinition('Inward Inspections', Icons.move_to_inbox_outlined, 'Quality disposition of received materials'),
    _WorkspacePageDefinition('Finished Box Inspections', Icons.inventory_2_outlined, 'Quality approval of individually identified finished boxes'),
    _WorkspacePageDefinition('Customer Return Inspections', Icons.assignment_return_outlined, 'Quality disposition of physically received customer returns'),
    _WorkspacePageDefinition('Inspection Reports', Icons.fact_check_outlined, 'Distinct factory inspection reports'),
    _WorkspacePageDefinition('Findings', Icons.search_outlined, 'Inspection findings and observations'),
    _WorkspacePageDefinition('Dispositions', Icons.rule_outlined, 'Quality disposition records'),
    _WorkspacePageDefinition('Special Attention', Icons.priority_high_outlined, 'Secondary inspection and review'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'QUALITY DEPARTMENT', title: 'Quality',
    subtitle: 'Inspection reports, findings and quality dispositions.',
    icon: Icons.verified_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Quality overview',
          description: 'Keep each approved inspection form and report type distinct.',
          items: [
            _OverviewLink('Inward Inspections', 'Inspect received materials and record accept, hold or reject disposition.', Icons.move_to_inbox_outlined, 1),
            _OverviewLink('Finished Box Inspections', 'Record quality approval for individually identified finished boxes.', Icons.inventory_2_outlined, 2),
            _OverviewLink('Customer Return Inspections', 'Inspect physically received customer returns separately.', Icons.assignment_return_outlined, 3),
            _OverviewLink('Inspection Reports', 'Open the applicable inspection report register.', Icons.fact_check_outlined, 4),
            _OverviewLink('Findings', 'Review recorded observations and findings.', Icons.search_outlined, 5),
            _OverviewLink('Dispositions', 'Review recorded quality outcomes.', Icons.rule_outlined, 6),
            _OverviewLink('Special Attention', 'Review secondary inspection decisions.', Icons.priority_high_outlined, 7),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 4 ? const _InspectionReportsPage()
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No quality records to display',
          emptyMessage: 'Approved source forms and verified API integration are required before records appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Inward receipt', 'Disposition', 'Accepted quantity', 'Inspector', 'Date'],
            2 => const ['Finished box', 'Disposition', 'Inspection notes', 'Inspector', 'Date'],
            3 => const ['Customer return receipt', 'Disposition', 'Inspection notes', 'Inspector', 'Date'],
            4 => const ['Report', 'Job card', 'Inspection date', 'Inspector', 'Status'],
            5 => const ['Finding', 'Report', 'Observation', 'Severity', 'Date'],
            6 => const ['Disposition', 'Finding', 'Decision', 'Recorded by', 'Date'],
            _ => const ['Review', 'Job card', 'Inspection type', 'Decision', 'Reviewer'],
          }),
  );
}

class _StockLedgerPage extends StatefulWidget {
  const _StockLedgerPage();
  @override
  State<_StockLedgerPage> createState() => _StockLedgerPageState();
}

class _StockLedgerPageState extends State<_StockLedgerPage> {
  String _movement = 'All movements';
  String _query = '';
  DateTimeRange? _range;
  @override
  Widget build(BuildContext context) {
    final rangeLabel = _range == null ? 'Any date' : MaterialLocalizations.of(context).formatShortDate(_range!.start) + ' – ' + MaterialLocalizations.of(context).formatShortDate(_range!.end);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Stock ledger not connected', message: 'The authoritative movement ledger layout is ready. Balances and transaction history will load from Warehouse APIs later.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Text('Stock movement ledger', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Chronological stock movements with source-document traceability.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(width: 210, child: DropdownButtonFormField<String>(value: _movement, decoration: _localizedDecoration(context, InputDecoration(labelText: 'Movement type', border: OutlineInputBorder(), isDense: true)), items: const ['All movements', 'Inward', 'Issue', 'Transfer'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _movement = v ?? 'All movements'))),
          OutlinedButton.icon(onPressed: () async {
            final picked = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDateRange: _range);
            if (picked != null) setState(() => _range = picked);
          }, icon: const Icon(Icons.date_range_outlined), label: Text(rangeLabel)),
          OutlinedButton.icon(onPressed: () => setState(() { _movement = 'All movements'; _query = ''; _range = null; }), icon: const Icon(Icons.filter_alt_off), label: const Text('Clear filters')),
        ]),
        const SizedBox(height: 14),
        TextField(onChanged: (value) => setState(() => _query = value), decoration: _localizedDecoration(context, InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search item or source reference', border: const OutlineInputBorder(), isDense: true))),
        const SizedBox(height: 16),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date / time'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Source reference'), _AttendanceColumnLabel('Item'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Location'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          decoration: BoxDecoration(
            color: const Color(0xFF18211E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF35423D)),
          ),
          child: Column(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: const Color(0xFF293630), borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.receipt_long_outlined, size: 26, color: Color(0xFFB7C8B2)),
            ),
            const SizedBox(height: 12),
            Text(
              _query.isNotEmpty || _movement != 'All movements' || _range != null
                  ? 'No movements match the selected filters yet'
                  : 'No stock movements loaded',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            const Text('The ledger will show verified Warehouse movements once connected. Filters will apply to the live movement history.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFAFBCB5))),
            const SizedBox(height: 12),
            const Chip(
              avatar: Icon(Icons.lock_clock_outlined, size: 15),
              label: Text('Waiting for Warehouse API'),
              visualDensity: VisualDensity.compact,
            ),
          ]),
        ),
        const SizedBox(height: 18),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Ledger ownership', message: 'Stock balances are derived from the movement ledger. This view is read-only; authorised inward, issue, transfer and allocation actions remain in their own Warehouse pages.', icon: Icons.verified_user_outlined),
    ]);
  }
}
class _InwardIssuePage extends StatefulWidget {
  const _InwardIssuePage({required this.movement});
  final String movement;
  @override
  State<_InwardIssuePage> createState() => _InwardIssuePageState();
}

class _InwardIssuePageState extends State<_InwardIssuePage> {
  void _newDraft() {
    final inward = widget.movement == 'Inward';
    final fields = inward
        ? const ['Receipt reference', 'Item / material', 'Quantity', 'Unit', 'Warehouse location', 'Source / supplier reference', 'Remarks']
        : const ['Issue reference', 'Item / material', 'Quantity', 'Unit', 'Warehouse location', 'Issue destination / department', 'Remarks'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    final formKey = GlobalKey<FormState>();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(inward ? 'New material inward draft' : 'New material issue draft'),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const _IntegrationStatusPanel(
                  title: 'Local draft only',
                  message: 'Review the movement details here. This draft does not change stock or create a Warehouse transaction.',
                  icon: Icons.edit_note_outlined,
                ),
                const SizedBox(height: 14),
                for (final field in fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextFormField(
                      controller: controllers[field],
                      keyboardType: field == 'Quantity'
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.text,
                      maxLines: field == 'Remarks' ? 3 : 1,
                      validator: field == 'Remarks'
                          ? null
                          : (value) {
                              final text = value?.trim() ?? '';
                              if (text.isEmpty) return 'Required';
                              if (field == 'Quantity') {
                                final quantity = double.tryParse(text);
                                if (quantity == null || quantity <= 0) return 'Enter a quantity greater than zero';
                              }
                              return null;
                            },
                      decoration: _localizedDecoration(context, InputDecoration(
                        labelText: field,
                        border: const OutlineInputBorder(),
                        alignLabelWithHint: true,
                      )),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
          FilledButton.icon(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final values = {for (final field in fields) field: controllers[field]!.text.trim()};
              Navigator.pop(dialogContext);
              showDialog<void>(
                context: this.context,
                builder: (previewContext) => AlertDialog(
                  title: Text(inward ? 'Review inward draft' : 'Review issue draft'),
                  content: SizedBox(
                    width: 500,
                    child: SingleChildScrollView(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        const _IntegrationStatusPanel(
                          title: 'Not submitted',
                          message: 'No stock movement has been recorded.',
                          icon: Icons.visibility_outlined,
                        ),
                        const SizedBox(height: 12),
                        for (final field in fields)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(field, style: Theme.of(previewContext).textTheme.labelMedium?.copyWith(color: const Color(0xFF9BAE9A))),
                              const SizedBox(height: 3),
                              Text(values[field]!.isEmpty ? '—' : values[field]!),
                            ]),
                          ),
                      ]),
                    ),
                  ),
                  actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
                ),
              );
            },
            icon: const Icon(Icons.preview_outlined),
            label: const Text('Review draft'),
          ),
        ],
      ),
    ).whenComplete(() {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final inward = widget.movement == 'Inward';
    final pageTitle = inward ? 'Material inward' : 'Material issue';
    final permissionPage = inward ? 'Material Inward' : 'Material Issue';
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor(permissionPage);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _IntegrationStatusPanel(title: inward ? 'Material receipt service not connected' : 'Material issue service not connected', message: inward ? 'Record supplier or source receipts here. Stock changes only after a verified Warehouse transaction.' : 'Record authorised material issues to departments here. Stock changes only after a verified Warehouse transaction.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text(pageTitle, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newDraft, icon: const Icon(Icons.add), label: Text(inward ? 'New inward draft' : 'New issue draft')),
      ]),
      const SizedBox(height: 5),
      Text(inward ? 'Receive and reference materials entering warehouse stock.' : 'Record materials issued to an authorised destination or department.'),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(inward ? 'Material inward entry' : 'Material issue entry', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _LoadingFieldPlaceholder(label: inward ? 'Receipt reference' : 'Issue reference'),
          const _LoadingFieldPlaceholder(label: 'Item / material'),
          const _LoadingFieldPlaceholder(label: 'Quantity'),
          const _LoadingFieldPlaceholder(label: 'Unit'),
          const _LoadingFieldPlaceholder(label: 'Warehouse location'),
          _LoadingFieldPlaceholder(label: inward ? 'Source / supplier reference' : 'Issue destination / department'),
        ]),
        const SizedBox(height: 14),
        _IntegrationStatusPanel(title: inward ? 'Inward record' : 'Issue record', message: inward ? 'Receipt details and source references will be shown here.' : 'Issue purpose and authorised reference will be shown here.', icon: inward ? Icons.move_to_inbox_outlined : Icons.outbox_outlined),
      ]))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(inward ? 'Receipt history' : 'Issue history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Reference'), _AttendanceColumnLabel('Item'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Location'), _AttendanceColumnLabel('Recorded date'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Center(child: Text(inward ? 'No inward records loaded' : 'No issue records loaded', style: const TextStyle(color: Color(0xFFAFBCB5)))),
        const SizedBox(height: 18),
      ]))),
    ]);
  }
}
class _FinishedBoxStoragePage extends StatefulWidget {
  const _FinishedBoxStoragePage();
  @override
  State<_FinishedBoxStoragePage> createState() => _FinishedBoxStoragePageState();
}

class _FinishedBoxStoragePageState extends State<_FinishedBoxStoragePage> {
  String _boxCode = '';

  void _newBatchDraft() {
    const fields = ['Batch reference', 'Production job card reference', 'Finished good item ID', 'Warehouse location ID', 'Box count'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    final formKey = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('New finished-box batch draft'),
      content: SizedBox(width: 520, child: SingleChildScrollView(child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        const _IntegrationStatusPanel(title: 'Local draft only', message: 'This preview does not receive stock or generate box identities.', icon: Icons.edit_note_outlined),
        const SizedBox(height: 14),
        for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
          controller: controllers[field],
          keyboardType: field == 'Box count' ? TextInputType.number : TextInputType.text,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return 'Required';
            if (field == 'Box count') {
              final count = int.tryParse(text);
              if (count == null || count < 1 || count > 5000) return 'Enter a whole number from 1 to 5000';
            }
            return null;
          },
          decoration: _localizedDecoration(context, InputDecoration(labelText: field, border: const OutlineInputBorder())),
        )),
      ])))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!formKey.currentState!.validate()) return;
          final values = {for (final field in fields) field: controllers[field]!.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review finished-box batch'),
            content: SizedBox(width: 480, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not received', message: 'No finished-box batch or stock movement has been created.', icon: Icons.visibility_outlined),
              for (final field in fields) Padding(padding: const EdgeInsets.only(top: 8), child: Text(field + ': ' + values[field]!)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review draft')),
      ],
    )).whenComplete(() { for (final controller in controllers.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Finished Box Storage');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Finished-box storage service not connected', message: 'Warehouse receives production finished-box batches, maintains storage identity and exposes individual box lookup. Quality approval remains a separate Quality workflow.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Finished box storage', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newBatchDraft, icon: const Icon(Icons.add), label: const Text('Receive batch draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Receive finished-box batches from Production and trace individual stored boxes.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Individual box lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        TextField(
          onChanged: (value) => setState(() => _boxCode = value),
          decoration: _localizedDecoration(context, InputDecoration(
            labelText: 'Scan or enter box code',
            hintText: 'Box code',
            prefixIcon: const Icon(Icons.qr_code_scanner_outlined),
            suffixIcon: _boxCode.isEmpty ? null : IconButton(onPressed: () => setState(() => _boxCode = ''), icon: const Icon(Icons.clear)),
            border: const OutlineInputBorder(),
          )),
        ),
        const SizedBox(height: 10),
        Text(_boxCode.trim().isEmpty ? 'Enter a box code to prepare a lookup.' : 'Lookup prepared for: ' + _boxCode.trim(),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 8),
        const Text('Live box status and quality disposition will appear after the Warehouse API is connected.', style: TextStyle(color: Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Received finished-box batches', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Batch reference'), _AttendanceColumnLabel('Production job card'), _AttendanceColumnLabel('Box count'), _AttendanceColumnLabel('Warehouse location'), _AttendanceColumnLabel('Received date'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.inventory_2_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No finished-box batches loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Batch history will appear after verified Warehouse API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
        const SizedBox(height: 18),
      ]))),
    ]);
  }
}

class _WarehouseWorkspace extends StatefulWidget {
  const _WarehouseWorkspace();
  @override
  State<_WarehouseWorkspace> createState() => _WarehouseWorkspaceState();
}
class _WarehouseWorkspaceState extends State<_WarehouseWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Warehouse overview'),
    _WorkspacePageDefinition('Stock Overview', Icons.inventory_2_outlined, 'Current stock by item and location'),
    _WorkspacePageDefinition('Stock Ledger', Icons.receipt_long_outlined, 'Traceable stock movement history'),
    _WorkspacePageDefinition('Material Inward', Icons.move_to_inbox_outlined, 'Receive materials into warehouse stock'),
    _WorkspacePageDefinition('Material Issue', Icons.outbox_outlined, 'Issue authorised materials to departments'),
    _WorkspacePageDefinition('Transfers', Icons.swap_horiz_outlined, 'Stock movement between locations'),
    _WorkspacePageDefinition('Reservations', Icons.bookmark_border_outlined, 'Reserved stock against demand'),
    _WorkspacePageDefinition('Finished Box Storage', Icons.inventory_2_outlined, 'Receive and trace finished-box batches in Warehouse storage'),
    _WorkspacePageDefinition('Finished Box Allocation', Icons.all_inbox_outlined, 'Allocate finished boxes to approved dispatch requests'),
    _WorkspacePageDefinition('Customer Return Receipts', Icons.assignment_return_outlined, 'Receive returned physical boxes against Sales return reports'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'WAREHOUSE DEPARTMENT', title: 'Warehouse',
    subtitle: 'Authoritative stock ledger, movements, reservations and allocation.',
    icon: Icons.warehouse_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Warehouse overview',
          description: 'Stock balances are derived from the movement ledger. Warehouse owns allocation.',
          items: [
            _OverviewLink('Stock Overview', 'Review balances by item and location.', Icons.inventory_2_outlined, 1),
            _OverviewLink('Stock Ledger', 'Trace inward, issue, transfer and adjustment history.', Icons.receipt_long_outlined, 2),
            _OverviewLink('Material Inward', 'Receive materials and record supplier or source references.', Icons.move_to_inbox_outlined, 3),
            _OverviewLink('Material Issue', 'Record authorised issues to production and other destinations.', Icons.outbox_outlined, 4),
            _OverviewLink('Transfers', 'Move stock between warehouse locations with traceability.', Icons.swap_horiz_outlined, 5),
            _OverviewLink('Reservations', 'Review stock reserved against demand.', Icons.bookmark_border_outlined, 6),
            _OverviewLink('Finished Box Storage', 'Receive and trace production finished-box batches.', Icons.inventory_2_outlined, 7),
            _OverviewLink('Finished Box Allocation', 'Allocate stored finished boxes to approved dispatch requests.', Icons.all_inbox_outlined, 8),
            _OverviewLink('Customer Return Receipts', 'Receive physical returned boxes against Sales return reports.', Icons.assignment_return_outlined, 9),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2 ? const _StockLedgerPage()
      : _page == 3 ? const _InwardIssuePage(movement: 'Inward')
      : _page == 4 ? const _InwardIssuePage(movement: 'Issue')
      : _page == 7 ? const _FinishedBoxStoragePage()
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No warehouse records to display',
          emptyMessage: 'Verified warehouse data is required before balances or movements can appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Item', 'Location', 'On hand', 'Reserved', 'Available', 'Unit'],
            2 => const ['Date', 'Movement', 'Reference', 'Item', 'Quantity', 'Location'],
            3 => const ['Receipt', 'Supplier / source', 'Item', 'Quantity', 'Location', 'Date'],
            4 => const ['Issue', 'Destination', 'Item', 'Quantity', 'Location', 'Date'],
            5 => const ['Transfer', 'From', 'To', 'Item', 'Quantity', 'Status'],
            6 => const ['Reservation', 'Order', 'Item', 'Quantity', 'Status'],
            7 => const ['Batch reference', 'Production job card', 'Location', 'Box count', 'Received date', 'Status'],
            8 => const ['Allocation', 'Dispatch request', 'Order', 'Finished box', 'Quantity', 'Status'],
            _ => const ['Customer return', 'Dispatch shipment', 'Requested qty', 'Received boxes', 'Pending Quality', 'Status'],
          }),
  );
}

class _PurchasesWorkspace extends StatefulWidget {
  const _PurchasesWorkspace();
  @override
  State<_PurchasesWorkspace> createState() => _PurchasesWorkspaceState();
}
class _PurchasesWorkspaceState extends State<_PurchasesWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Purchasing overview'),
    _WorkspacePageDefinition('Suppliers', Icons.business_outlined, 'Supplier register and details'),
    _WorkspacePageDefinition('Purchase Orders', Icons.shopping_bag_outlined, 'Purchase order register'),
    _WorkspacePageDefinition('Goods Receipts', Icons.move_to_inbox_outlined, 'Goods receipt records'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PURCHASES DEPARTMENT', title: 'Purchases',
    subtitle: 'Supplier purchasing and goods-receipt records.',
    icon: Icons.shopping_cart_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Purchasing overview',
          description: 'Supplier, order and receipt work are organised separately.',
          items: [
            _OverviewLink('Suppliers', 'Supplier records and purchasing references.', Icons.business_outlined, 1),
            _OverviewLink('Purchase Orders', 'Review purchase orders and their status.', Icons.shopping_bag_outlined, 2),
            _OverviewLink('Goods Receipts', 'Review receipts recorded against purchasing.', Icons.move_to_inbox_outlined, 3),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No purchasing records to display',
          emptyMessage: 'Purchasing records will appear after verified API integration.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Supplier', 'Contact', 'Status', 'Last activity'],
            2 => const ['PO number', 'Supplier', 'Order date', 'Expected date', 'Status'],
            _ => const ['Receipt number', 'Purchase order', 'Supplier', 'Received date', 'Status'],
          }),
  );
}

class _SalesWorkspace extends StatefulWidget {
  const _SalesWorkspace();

  @override
  State<_SalesWorkspace> createState() => _SalesWorkspaceState();
}

class _SalesWorkspaceState extends State<_SalesWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Sales activity at a glance'),
    _WorkspacePageDefinition('Customers', Icons.people_alt_outlined, 'Customer directory, category and active status'),
    _WorkspacePageDefinition('Box Specifications', Icons.view_in_ar_outlined, 'Versioned customer box specifications'),
    _WorkspacePageDefinition('Production Mappings', Icons.account_tree_outlined, 'Finished-good and raw-material mapping for box specifications'),
    _WorkspacePageDefinition('Customer Orders', Icons.receipt_long_outlined, 'Create, review and maintain customer orders'),
    _WorkspacePageDefinition('Dispatch Requests', Icons.local_shipping_outlined, 'Assign eligible orders for dispatch'),
    _WorkspacePageDefinition('Customer Delivery Confirmations', Icons.fact_check_outlined, 'Customer confirmation of delivered quantities and outcomes'),
    _WorkspacePageDefinition('Customer Returns', Icons.assignment_return_outlined, 'Customer-reported returns against delivered shipments'),
    _WorkspacePageDefinition('Customer Return Resolutions', Icons.rule_outlined, 'Sales resolution of reported customer returns'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'SALES DEPARTMENT',
    title: 'Sales',
    subtitle: 'Customer relationships, orders and dispatch assignment.',
    icon: Icons.point_of_sale_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Sales overview',
          description: 'Maintain the customer directory, record customer orders and assign eligible orders for dispatch.',
          items: [
            _OverviewLink('Customers', 'Maintain customer name, category and active status.', Icons.people_alt_outlined, 1),
            _OverviewLink('Box Specifications', 'Maintain versioned box specifications and attributes.', Icons.view_in_ar_outlined, 2),
            _OverviewLink('Production Mappings', 'Maintain approved finished-good and raw-material mappings.', Icons.account_tree_outlined, 3),
            _OverviewLink('Customer Orders', 'Review order specifications, quantities and due dates.', Icons.receipt_long_outlined, 4),
            _OverviewLink('Dispatch Requests', 'Review orders assigned for shipment execution.', Icons.local_shipping_outlined, 5),
            _OverviewLink('Customer Delivery Confirmations', 'Record customer-confirmed delivery outcome and quantity.', Icons.fact_check_outlined, 6),
            _OverviewLink('Customer Returns', 'Record customer-reported return quantities and findings.', Icons.assignment_return_outlined, 7),
            _OverviewLink('Customer Return Resolutions', 'Resolve reported returns with an approved Sales disposition.', Icons.rule_outlined, 8),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _DepartmentRecordPage(
          title: _pages[_page].label,
          description: switch (_page) {
            1 => 'Customer directory with approved customer category and active status.',
            2 => 'Versioned box specification register and specification attributes.',
            3 => 'Production mapping from a box specification to a finished-good item and raw-material bill of materials.',
            4 => 'Customer order register and order details.',
            5 => 'Sales-owned dispatch assignment register.',
            6 => 'Customer delivery outcome, delivered quantity, confirmer and evidence reference.',
            7 => 'Customer-reported return quantity, findings and evidence reference.',
            _ => 'Sales review and resolution of a reported customer return.',
          },
          emptyTitle: switch (_page) {
            1 => 'No customers to display',
            2 => 'No box specifications to display',
            3 => 'No production mappings to display',
            4 => 'No customer orders to display',
            5 => 'No dispatch requests to display',
            6 => 'No customer delivery confirmations to display',
            7 => 'No customer returns to display',
            _ => 'No customer return resolutions to display',
          },
          emptyMessage: 'Records will appear when the verified Sales API is connected.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Customer name', 'Category', 'Active'],
            2 => const ['Specification code', 'Name', 'Latest version', 'Active'],
            3 => const ['Specification', 'Finished good item', 'BOM lines', 'Version', 'Updated date'],
            4 => const ['Order number', 'Customer', 'Specification', 'Quantity', 'Due date', 'Status'],
            5 => const ['Request', 'Sales order', 'Customer', 'Planned quantity', 'Status'],
            6 => const ['Dispatch request', 'Outcome', 'Delivered quantity', 'Customer confirmer', 'Confirmed date'],
            7 => const ['Return', 'Dispatch request', 'Requested quantity', 'Customer findings', 'Status'],
            _ => const ['Return', 'Disposition', 'Accounted quantity', 'Reason', 'Reviewed date'],
          },
        ),
  );
}

class _ProductionReworkPage extends StatefulWidget {
  const _ProductionReworkPage();
  @override
  State<_ProductionReworkPage> createState() => _ProductionReworkPageState();
}

class _ProductionReworkPageState extends State<_ProductionReworkPage> {
  String _query = '';
  String _passFilter = 'All passes';

  void _prepareRework() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Defect reference': TextEditingController(),
      'Quality hold reference (optional)': TextEditingController(),
      'Affected quantity': TextEditingController(),
      'Unit': TextEditingController(),
      'Pass number': TextEditingController(text: '1'),
      'Quality disposition reference (optional)': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('New production rework draft'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'Rework must reference the recorded defect and applicable Quality hold or disposition. This preview does not change job-card quantities or release held goods.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            keyboardType: entry.key == 'Affected quantity' || entry.key == 'Pass number'
                ? TextInputType.numberWithOptions(decimal: entry.key == 'Affected quantity')
                : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key.contains('(optional)')) return null;
              if (text.isEmpty) return 'Required';
              if (entry.key == 'Production job-card ID' && !(RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              if (entry.key == 'Pass number') {
                final n = int.tryParse(text);
                if (n == null || n < 1) return 'Enter a whole pass number from 1 onward';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review rework draft'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No rework record has been created. Quality disposition remains independently controlled.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + (entry.value.isEmpty ? '—' : entry.value))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review rework')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Rework');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production rework service not connected', message: 'Rework records are linked to job cards, defect references and Quality hold/disposition references. Quality owns the acceptance or rejection decision.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Production rework', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _prepareRework, icon: const Icon(Icons.add), label: const Text('New rework draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Track affected quantities and successive rework passes without replacing the Quality disposition.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
        final search = TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: _localizedDecoration(context, const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search job card or defect reference', border: OutlineInputBorder(), isDense: true)),
        );
        final filter = DropdownButtonFormField<String>(
          value: _passFilter,
          isExpanded: true,
          decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Rework pass', border: OutlineInputBorder(), isDense: true)),
          items: const ['All passes', 'Pass 1', 'Pass 2', 'Pass 3+'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (value) => setState(() => _passFilter = value ?? 'All passes'),
        );
        final clear = OutlinedButton.icon(
          onPressed: _query.isEmpty && _passFilter == 'All passes' ? null : () => setState(() { _query = ''; _passFilter = 'All passes'; }),
          icon: const Icon(Icons.filter_alt_off),
          label: const Text('Clear'),
        );
        return constraints.maxWidth < 620
            ? Column(children: [search, const SizedBox(height: 10), filter, const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: clear)])
            : Row(children: [Expanded(flex: 3, child: search), const SizedBox(width: 10), Expanded(child: filter), const SizedBox(width: 10), clear]);
      }))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Job card'), _AttendanceColumnLabel('Defect reference'), _AttendanceColumnLabel('Affected quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Pass'), _AttendanceColumnLabel('Quality disposition'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Icon(_query.isNotEmpty || _passFilter != 'All passes' ? Icons.filter_alt_off : Icons.build_circle_outlined, size: 34, color: const Color(0xFF89968E)),
        const SizedBox(height: 10),
        Center(child: Text(_query.isNotEmpty || _passFilter != 'All passes' ? 'No rework records match these filters' : 'No rework records loaded', style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Rework history will appear from the Production API for each job card.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Production and Quality boundary', message: 'Production records affected quantity and pass number against a defect. Quality independently records the quality disposition; a rework entry is not an approval or release.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _CorrugatedWipPage extends StatefulWidget {
  const _CorrugatedWipPage();
  @override
  State<_CorrugatedWipPage> createState() => _CorrugatedWipPageState();
}

class _CorrugatedWipPageState extends State<_CorrugatedWipPage> {
  final _jobCardId = TextEditingController();
  String _movementFilter = 'All movements';
  String _lookupMessage = 'Enter a job-card ID to prepare a WIP lookup.';

  @override
  void dispose() {
    _jobCardId.dispose();
    super.dispose();
  }

  void _openTransferDraft() {
    final fields = {
      'Destination job-card ID': TextEditingController(),
      'Quantity': TextEditingController(),
      'Unit': TextEditingController(),
      'Reason': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Buffer WIP transfer draft'),
      content: SizedBox(width: 500, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local preview only', message: 'The transfer will not reserve or move WIP until the Production API validates both job cards and records the transaction.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            maxLines: entry.key == 'Reason' ? 3 : 1,
            keyboardType: entry.key == 'Quantity' ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Required';
              if (entry.key == 'Destination job-card ID' && !(RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text)) return 'Enter a valid destination job-card UUID';
              if (entry.key == 'Quantity') {
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text)) return 'Enter a valid job-card UUID';
              if (entry.key == 'Affected quantity') {
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              if (entry.key == 'Pass number') {
                final n = int.tryParse(text);
                if (n == null || n < 1) return 'Enter a whole pass number from 1 onward';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review rework draft'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No rework record has been created. Quality disposition remains independently controlled.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + (entry.value.isEmpty ? '—' : entry.value))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review rework')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Rework');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production rework service not connected', message: 'Rework records are linked to job cards, defect references and Quality hold/disposition references. Quality owns the acceptance or rejection decision.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Production rework', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _prepareRework, icon: const Icon(Icons.add), label: const Text('New rework draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Track affected quantities and successive rework passes without replacing the Quality disposition.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
        final search = TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: _localizedDecoration(context, const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search job card or defect reference', border: OutlineInputBorder(), isDense: true)),
        );
        final filter = DropdownButtonFormField<String>(
          value: _passFilter,
          isExpanded: true,
          decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Rework pass', border: OutlineInputBorder(), isDense: true)),
          items: const ['All passes', 'Pass 1', 'Pass 2', 'Pass 3+'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (value) => setState(() => _passFilter = value ?? 'All passes'),
        );
        final clear = OutlinedButton.icon(
          onPressed: _query.isEmpty && _passFilter == 'All passes' ? null : () => setState(() { _query = ''; _passFilter = 'All passes'; }),
          icon: const Icon(Icons.filter_alt_off),
          label: const Text('Clear'),
        );
        return constraints.maxWidth < 620
            ? Column(children: [search, const SizedBox(height: 10), filter, const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: clear)])
            : Row(children: [Expanded(flex: 3, child: search), const SizedBox(width: 10), Expanded(child: filter), const SizedBox(width: 10), clear]);
      }))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Job card'), _AttendanceColumnLabel('Defect reference'), _AttendanceColumnLabel('Affected quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Pass'), _AttendanceColumnLabel('Quality disposition'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Icon(_query.isNotEmpty || _passFilter != 'All passes' ? Icons.filter_alt_off : Icons.build_circle_outlined, size: 34, color: const Color(0xFF89968E)),
        const SizedBox(height: 10),
        Center(child: Text(_query.isNotEmpty || _passFilter != 'All passes' ? 'No rework records match these filters' : 'No rework records loaded', style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Rework history will appear from the Production API for each job card.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Production and Quality boundary', message: 'Production records affected quantity and pass number against a defect. Quality independently records the quality disposition; a rework entry is not an approval or release.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _CorrugatedWipPage extends StatefulWidget {
  const _CorrugatedWipPage();
  @override
  State<_CorrugatedWipPage> createState() => _CorrugatedWipPageState();
}

class _CorrugatedWipPageState extends State<_CorrugatedWipPage> {
  final _jobCardId = TextEditingController();
  String _movementFilter = 'All movements';
  String _lookupMessage = 'Enter a job-card ID to prepare a WIP lookup.';

  @override
  void dispose() {
    _jobCardId.dispose();
    super.dispose();
  }

  void _openTransferDraft() {
    final fields = {
      'Destination job-card ID': TextEditingController(),
      'Quantity': TextEditingController(),
      'Unit': TextEditingController(),
      'Reason': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Buffer WIP transfer draft'),
      content: SizedBox(width: 500, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local preview only', message: 'The transfer will not reserve or move WIP until the Production API validates both job cards and records the transaction.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            maxLines: entry.key == 'Reason' ? 3 : 1,
            keyboardType: entry.key == 'Quantity' ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Required';
              if (entry.key == 'Destination job-card ID' && !(RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text)) return 'Enter a valid destination job-card UUID';
              if (entry.key == 'Quantity') {
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text)) return 'Enter a valid machine UUID';
              if (entry.key.startsWith('Interval')) {
                final days = int.tryParse(text);
                if (days == null || days < 1 || days > 3650) return 'Enter a whole number from 1 to 3650';
              }
              return null;
            },
            onTap: entry.key == 'Next due date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Next due date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Schedule active'), value: active, onChanged: (value) => refresh(() => active = value)),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review preventive schedule'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not saved', message: 'No preventive schedule or due-date reminder has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('Active: ' + (active ? 'Yes' : 'No'))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review schedule')),
      ],
    ))).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Preventive Schedules');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Preventive maintenance service not connected', message: 'Schedules belong to registered machines and include a title, instructions, interval, next due date and active state. Due-date alerts will only be shown when the service is connected.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Preventive maintenance schedules', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newScheduleDraft, icon: const Icon(Icons.add), label: const Text('New schedule draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Maintain planned maintenance cadence separately from breakdown repair work.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
        final search = TextField(onChanged: (value) => setState(() => _machineQuery = value), decoration: _localizedDecoration(context, const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search machine reference', border: OutlineInputBorder(), isDense: true)));
        final status = DropdownButtonFormField<String>(
          value: _status,
          isExpanded: true,
          decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Schedule status', border: OutlineInputBorder(), isDense: true)),
          items: const ['All schedules', 'Active', 'Inactive'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (value) => setState(() => _status = value ?? 'All schedules'),
        );
        final clear = OutlinedButton.icon(onPressed: _machineQuery.isEmpty && _status == 'All schedules' ? null : () => setState(() { _machineQuery = ''; _status = 'All schedules'; }), icon: const Icon(Icons.filter_alt_off), label: const Text('Clear'));
        return constraints.maxWidth < 620
            ? Column(children: [search, const SizedBox(height: 10), status, const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: clear)])
            : Row(children: [Expanded(flex: 3, child: search), const SizedBox(width: 10), Expanded(child: status), const SizedBox(width: 10), clear]);
      }))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Schedule'), _AttendanceColumnLabel('Interval'), _AttendanceColumnLabel('Next due'), _AttendanceColumnLabel('Active'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Icon(_machineQuery.isNotEmpty || _status != 'All schedules' ? Icons.filter_alt_off : Icons.event_repeat_outlined, size: 34, color: const Color(0xFF89968E)),
        const SizedBox(height: 10),
        Center(child: Text(_machineQuery.isNotEmpty || _status != 'All schedules' ? 'No schedules match these filters' : 'No preventive schedules loaded', style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Machine schedules and due dates will appear after Maintenance API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Separate preventive workflow', message: 'A schedule defines the maintenance cadence. A preventive inspection records the actual result and notes against that schedule; neither creates a breakdown repair job.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _DispatchExecutionPage extends StatefulWidget {
  const _DispatchExecutionPage({required this.challan});
  final bool challan;
  @override
  State<_DispatchExecutionPage> createState() => _DispatchExecutionPageState();
}

class _DispatchExecutionPageState extends State<_DispatchExecutionPage> {
  void _newDraft() {
    final fields = widget.challan
        ? const ['Shipment reference', 'Challan reference', 'Challan date', 'Vehicle / transport reference', 'Transporter details']
        : const ['Shipment reference', 'Vehicle / transport reference', 'Loading date', 'Loaded quantity'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    final formKey = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(widget.challan ? 'New challan draft' : 'New loading draft'),
      content: SizedBox(width: 520, child: SingleChildScrollView(child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        _IntegrationStatusPanel(
          title: 'Local draft only',
          message: widget.challan
              ? 'This preview does not issue or submit a challan.'
              : 'This preview does not update stock or submit a loading transaction.',
          icon: Icons.edit_note_outlined,
        ),
        const SizedBox(height: 14),
        for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
          controller: controllers[field],
          readOnly: field.toLowerCase().contains('date'),
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return 'Required';
            if (field == 'Loaded quantity') {
              final quantity = double.tryParse(text);
              if (quantity == null || quantity <= 0) return 'Enter a quantity greater than zero';
            }
            return null;
          },
          keyboardType: field.toLowerCase().contains('quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          onTap: field.toLowerCase().contains('date') ? () async {
            final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (picked != null) controllers[field]!.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
          } : null,
          decoration: _localizedDecoration(context, InputDecoration(
            labelText: field,
            border: const OutlineInputBorder(),
            suffixIcon: field.toLowerCase().contains('date') ? const Icon(Icons.calendar_today_outlined) : null,
          )),
        )),
      ])))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!formKey.currentState!.validate()) return;
          final values = {for (final field in fields) field: controllers[field]!.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: Text(widget.challan ? 'Review challan draft' : 'Review loading draft'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No dispatch record has been created.', icon: Icons.visibility_outlined),
              for (final field in fields) Padding(padding: const EdgeInsets.only(top: 8), child: Text(field + ': ' + (values[field]!.isEmpty ? '—' : values[field]!))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review draft')),
      ],
    )).whenComplete(() { for (final controller in controllers.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final challan = widget.challan;
    final pageTitle = challan ? 'Challan Register' : 'Loading Manifest';
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor(pageTitle);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _IntegrationStatusPanel(
        title: challan ? 'Challan service not connected' : 'Loading service not connected',
        message: challan
            ? 'Challan references and issue details will appear after Dispatch APIs are connected.'
            : 'Loading records will appear after Dispatch APIs are connected. This page does not allocate or deduct stock.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text(challan ? 'Challan register' : 'Loading manifest', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newDraft, icon: const Icon(Icons.add), label: Text(challan ? 'New challan draft' : 'New loading draft')),
      ]),
      const SizedBox(height: 5),
      Text(challan
          ? 'Maintain the document reference associated with a shipment after loading details are recorded.'
          : 'Record physical loading against quantities already allocated by Warehouse.'),
      const SizedBox(height: 16),
      if (!challan) ...[
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Loading record', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const Wrap(spacing: 10, runSpacing: 10, children: [
            _LoadingFieldPlaceholder(label: 'Shipment reference'),
            _LoadingFieldPlaceholder(label: 'Vehicle / transport reference'),
            _LoadingFieldPlaceholder(label: 'Loading date'),
            _LoadingFieldPlaceholder(label: 'Loaded quantity'),
          ]),
        ]))),
        const SizedBox(height: 14),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Allocated loading lines', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            _AttendanceColumnLabel('Allocated item'), _AttendanceColumnLabel('Allocated quantity'), _AttendanceColumnLabel('Loaded quantity'), _AttendanceColumnLabel('Balance'),
          ])),
          const Divider(color: Color(0xFF35423D)),
          const SizedBox(height: 20),
          const Center(child: Icon(Icons.inventory_2_outlined, size: 34, color: Color(0xFF89968E))),
          const SizedBox(height: 10),
          const Center(child: Text('No shipment manifest loaded', style: TextStyle(fontWeight: FontWeight.w700))),
          const SizedBox(height: 5),
          const Center(child: Text('Manifest lines will be populated from verified Warehouse allocation.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
          const SizedBox(height: 18),
        ]))),
        const SizedBox(height: 12),
        const _IntegrationStatusPanel(title: 'Warehouse allocation remains authoritative', message: 'Dispatch records physical loading only. It cannot allocate, reserve or deduct warehouse stock.', icon: Icons.inventory_outlined),
      ] else ...[
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Challan details', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const Wrap(spacing: 10, runSpacing: 10, children: [
            _LoadingFieldPlaceholder(label: 'Shipment reference'),
            _LoadingFieldPlaceholder(label: 'Challan reference'),
            _LoadingFieldPlaceholder(label: 'Challan date'),
            _LoadingFieldPlaceholder(label: 'Vehicle / transport reference'),
            _LoadingFieldPlaceholder(label: 'Transporter details'),
          ]),
          const SizedBox(height: 16),
          const _IntegrationStatusPanel(title: 'Document register only', message: 'This page records challan details. It does not confirm delivery or alter inventory.', icon: Icons.receipt_long_outlined),
        ]))),
      ],
    ]);
  }
}

class _LoadingFieldPlaceholder extends StatelessWidget {
  const _LoadingFieldPlaceholder({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => SizedBox(width: 230, child: InputDecorator(decoration: _localizedDecoration(context, InputDecoration(border: OutlineInputBorder(), isDense: true).copyWith(labelText: label)), child: const Text('Awaiting integration', style: TextStyle(color: Color(0xFF89968E), fontSize: 12))));
}
class _DispatchWorkspace extends StatefulWidget {
  const _DispatchWorkspace();
  @override
  State<_DispatchWorkspace> createState() => _DispatchWorkspaceState();
}
class _DispatchWorkspaceState extends State<_DispatchWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Dispatch overview'),
    _WorkspacePageDefinition('Shipment Queue', Icons.local_shipping_outlined, 'Warehouse-allocated shipments'),
    _WorkspacePageDefinition('Pre-dispatch Inspection', Icons.fact_check_outlined, 'Quality inspection hand-off'),
    _WorkspacePageDefinition('Loading Manifest', Icons.inventory_2_outlined, 'Physical loading against allocated shipment quantities'),
    _WorkspacePageDefinition('Challan Register', Icons.receipt_long_outlined, 'Shipment challan references and issue details'),
    _WorkspacePageDefinition('Transport Updates', Icons.route_outlined, 'Transporter and shipment progress'),
    _WorkspacePageDefinition('Delivery Confirmation', Icons.task_alt_outlined, 'Customer delivery status'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'DISPATCH DEPARTMENT', title: 'Dispatch',
    subtitle: 'Shipment execution, loading, challans and delivery progress.',
    icon: Icons.local_shipping_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Dispatch overview',
          description: 'Dispatch executes shipments after Warehouse allocation and the required Quality checks.',
          items: [
            _OverviewLink('Shipment Queue', 'Review shipments ready for execution.', Icons.local_shipping_outlined, 1),
            _OverviewLink('Pre-dispatch Inspection', 'Review the Quality inspection hand-off.', Icons.fact_check_outlined, 2),
            _OverviewLink('Loading Manifest', 'Record physical loading against allocated quantities.', Icons.inventory_2_outlined, 3),
            _OverviewLink('Challan Register', 'Maintain shipment challan references and issue details.', Icons.receipt_long_outlined, 4),
            _OverviewLink('Transport Updates', 'Review transporter and shipment progress.', Icons.route_outlined, 5),
            _OverviewLink('Delivery Confirmation', 'Track customer delivery separately from dispatch completion.', Icons.task_alt_outlined, 6),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 3 ? const _DispatchExecutionPage(challan: false)
      : _page == 4 ? const _DispatchExecutionPage(challan: true)
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No dispatch records to display',
          emptyMessage: 'Verified shipment data is required before dispatch records appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Shipment', 'Sales order', 'Allocation', 'Planned date', 'Status'],
            2 => const ['Inspection', 'Shipment', 'Inspector', 'Outcome', 'Date'],
            5 => const ['Shipment', 'Transporter', 'Update', 'Recorded date', 'Status'],
            _ => const ['Shipment', 'Delivered quantity', 'Customer', 'Confirmed by', 'Date'],
          }),
  );
}

class _InspectionReportsPage extends StatefulWidget {
  const _InspectionReportsPage();
  @override
  State<_InspectionReportsPage> createState() => _InspectionReportsPageState();
}

class _InspectionReportsPageState extends State<_InspectionReportsPage> {
  String _query = '';
  String _inspectionType = '';

  void _newDraft() {
    const fields = ['Job card reference', 'Inspection type', 'Inspection date', 'Inspector', 'Report summary', 'Evidence reference', 'Notes'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('New inspection report draft'),
      content: SizedBox(width: 520, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const _IntegrationStatusPanel(title: 'Report draft only', message: 'This form captures report context only. No inspection checklist, tolerance or quality decision is prefilled.', icon: Icons.edit_note_outlined),
        const SizedBox(height: 14),
        for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(
          controller: controllers[field],
          readOnly: field.toLowerCase().contains('date'),
          maxLines: field.toLowerCase().contains('summary') || field.toLowerCase().contains('notes') ? 3 : 1,
          onTap: field.toLowerCase().contains('date') ? () async {
            final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (picked != null) controllers[field]!.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
          } : null,
          decoration: _localizedDecoration(context, InputDecoration(labelText: field, border: const OutlineInputBorder(), suffixIcon: field.toLowerCase().contains('date') ? const Icon(Icons.calendar_today_outlined) : null)),
        )),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          final values = {for (final field in fields) field: controllers[field]!.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review inspection report'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No inspection record or quality disposition has been created.', icon: Icons.visibility_outlined),
              for (final field in fields) Padding(padding: const EdgeInsets.only(top: 8), child: Text(field + ': ' + (values[field]!.isEmpty ? '—' : values[field]!))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review draft')),
      ],
    )).whenComplete(() { for (final c in controllers.values) { c.dispose(); } });
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(title: 'Inspection reports not connected', message: 'Report metadata and evidence will appear after Quality APIs are connected. No checklist or numerical tolerance is assumed in this screen.', icon: Icons.cloud_off_outlined),
    const SizedBox(height: 20),
    LayoutBuilder(builder: (context, constraints) {
      final heading = Text('Inspection reports', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700));
      final action = WorkspaceAccessScope.of(context).canCreateDraftFor('Inspection Reports')
          ? FilledButton.icon(onPressed: _newDraft, icon: const Icon(Icons.add), label: const Text('New report draft'))
          : const SizedBox.shrink();
      return constraints.maxWidth < 560
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [heading, const SizedBox(height: 10), action])
          : Row(children: [Expanded(child: heading), action]);
    }),
    const SizedBox(height: 5),
    const Text('Inspection report register, context and linked findings.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
      LayoutBuilder(builder: (context, constraints) {
        final search = TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: _localizedDecoration(context, InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search job card or report reference', border: const OutlineInputBorder(), isDense: true)),
        );
        final inspectionType = TextField(
          onChanged: (value) => setState(() => _inspectionType = value),
          decoration: _localizedDecoration(context, InputDecoration(labelText: 'Inspection type', border: const OutlineInputBorder(), isDense: true)),
        );
        return constraints.maxWidth < 560
            ? Column(children: [search, const SizedBox(height: 10), inspectionType])
            : Row(children: [Expanded(child: search), const SizedBox(width: 10), SizedBox(width: 210, child: inspectionType)]);
      }),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: Wrap(spacing: 8, children: [
        if (_query.isNotEmpty || _inspectionType.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => setState(() { _query = ''; _inspectionType = ''; }),
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('Clear filters'),
          ),
        Chip(label: Text(_inspectionType.isEmpty ? 'All inspection types' : _inspectionType), visualDensity: VisualDensity.compact),
      ])),
      const SizedBox(height: 14),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Report reference'), _AttendanceColumnLabel('Job card'), _AttendanceColumnLabel('Inspection date'), _AttendanceColumnLabel('Inspector'), _AttendanceColumnLabel('Report status'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 18),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF202C26), Color(0xFF151D19)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF46564C)),
          boxShadow: const [
            BoxShadow(color: Color(0x44000000), blurRadius: 18, offset: Offset(0, 8)),
            BoxShadow(color: Color(0x223D5948), blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
        child: Column(children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF40574A), Color(0xFF293630)],
              ),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFF5B705F)),
              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: const Icon(Icons.fact_check_outlined, size: 27, color: Color(0xFFD0DEC9)),
          ),
          const SizedBox(height: 12),
          Text(_query.isNotEmpty || _inspectionType.isNotEmpty ? 'No reports match the selected filters yet' : 'No inspection reports loaded', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          const Text('Reports will appear when the Quality service is connected.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 12),
          const Chip(
            avatar: Icon(Icons.cloud_off_outlined, size: 15),
            label: Text('Waiting for Quality API'),
            visualDensity: VisualDensity.compact,
          ),
        ]),
      ),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 14),
    Text('Report structure', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    for (final part in const ['Inspection context and reference', 'Inspector and inspection date', 'Recorded observations and evidence', 'Linked findings and follow-up'])
      Card(child: ListTile(leading: const Icon(Icons.segment_outlined), title: Text(part), subtitle: const Text('Report information will be shown here after API integration.'))),
  ]);
}
class _QualityWorkspace extends StatefulWidget {
  const _QualityWorkspace();
  @override
  State<_QualityWorkspace> createState() => _QualityWorkspaceState();
}
class _QualityWorkspaceState extends State<_QualityWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Quality overview'),
    _WorkspacePageDefinition('Inward Inspections', Icons.move_to_inbox_outlined, 'Quality disposition of received materials'),
    _WorkspacePageDefinition('Finished Box Inspections', Icons.inventory_2_outlined, 'Quality approval of individually identified finished boxes'),
    _WorkspacePageDefinition('Customer Return Inspections', Icons.assignment_return_outlined, 'Quality disposition of physically received customer returns'),
    _WorkspacePageDefinition('Inspection Reports', Icons.fact_check_outlined, 'Distinct factory inspection reports'),
    _WorkspacePageDefinition('Findings', Icons.search_outlined, 'Inspection findings and observations'),
    _WorkspacePageDefinition('Dispositions', Icons.rule_outlined, 'Quality disposition records'),
    _WorkspacePageDefinition('Special Attention', Icons.priority_high_outlined, 'Secondary inspection and review'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'QUALITY DEPARTMENT', title: 'Quality',
    subtitle: 'Inspection reports, findings and quality dispositions.',
    icon: Icons.verified_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Quality overview',
          description: 'Keep each approved inspection form and report type distinct.',
          items: [
            _OverviewLink('Inward Inspections', 'Inspect received materials and record accept, hold or reject disposition.', Icons.move_to_inbox_outlined, 1),
            _OverviewLink('Finished Box Inspections', 'Record quality approval for individually identified finished boxes.', Icons.inventory_2_outlined, 2),
            _OverviewLink('Customer Return Inspections', 'Inspect physically received customer returns separately.', Icons.assignment_return_outlined, 3),
            _OverviewLink('Inspection Reports', 'Open the applicable inspection report register.', Icons.fact_check_outlined, 4),
            _OverviewLink('Findings', 'Review recorded observations and findings.', Icons.search_outlined, 5),
            _OverviewLink('Dispositions', 'Review recorded quality outcomes.', Icons.rule_outlined, 6),
            _OverviewLink('Special Attention', 'Review secondary inspection decisions.', Icons.priority_high_outlined, 7),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 4 ? const _InspectionReportsPage()
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No quality records to display',
          emptyMessage: 'Approved source forms and verified API integration are required before records appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Inward receipt', 'Disposition', 'Accepted quantity', 'Inspector', 'Date'],
            2 => const ['Finished box', 'Disposition', 'Inspection notes', 'Inspector', 'Date'],
            3 => const ['Customer return receipt', 'Disposition', 'Inspection notes', 'Inspector', 'Date'],
            4 => const ['Report', 'Job card', 'Inspection date', 'Inspector', 'Status'],
            5 => const ['Finding', 'Report', 'Observation', 'Severity', 'Date'],
            6 => const ['Disposition', 'Finding', 'Decision', 'Recorded by', 'Date'],
            _ => const ['Review', 'Job card', 'Inspection type', 'Decision', 'Reviewer'],
          }),
  );
}

class _StockLedgerPage extends StatefulWidget {
  const _StockLedgerPage();
  @override
  State<_StockLedgerPage> createState() => _StockLedgerPageState();
}

class _StockLedgerPageState extends State<_StockLedgerPage> {
  String _movement = 'All movements';
  String _query = '';
  DateTimeRange? _range;
  @override
  Widget build(BuildContext context) {
    final rangeLabel = _range == null ? 'Any date' : MaterialLocalizations.of(context).formatShortDate(_range!.start) + ' – ' + MaterialLocalizations.of(context).formatShortDate(_range!.end);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Stock ledger not connected', message: 'The authoritative movement ledger layout is ready. Balances and transaction history will load from Warehouse APIs later.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Text('Stock movement ledger', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Chronological stock movements with source-document traceability.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(width: 210, child: DropdownButtonFormField<String>(value: _movement, decoration: _localizedDecoration(context, InputDecoration(labelText: 'Movement type', border: OutlineInputBorder(), isDense: true)), items: const ['All movements', 'Inward', 'Issue', 'Transfer'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _movement = v ?? 'All movements'))),
          OutlinedButton.icon(onPressed: () async {
            final picked = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDateRange: _range);
            if (picked != null) setState(() => _range = picked);
          }, icon: const Icon(Icons.date_range_outlined), label: Text(rangeLabel)),
          OutlinedButton.icon(onPressed: () => setState(() { _movement = 'All movements'; _query = ''; _range = null; }), icon: const Icon(Icons.filter_alt_off), label: const Text('Clear filters')),
        ]),
        const SizedBox(height: 14),
        TextField(onChanged: (value) => setState(() => _query = value), decoration: _localizedDecoration(context, InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search item or source reference', border: const OutlineInputBorder(), isDense: true))),
        const SizedBox(height: 16),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date / time'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Source reference'), _AttendanceColumnLabel('Item'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Location'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          decoration: BoxDecoration(
            color: const Color(0xFF18211E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF35423D)),
          ),
          child: Column(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: const Color(0xFF293630), borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.receipt_long_outlined, size: 26, color: Color(0xFFB7C8B2)),
            ),
            const SizedBox(height: 12),
            Text(
              _query.isNotEmpty || _movement != 'All movements' || _range != null
                  ? 'No movements match the selected filters yet'
                  : 'No stock movements loaded',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            const Text('The ledger will show verified Warehouse movements once connected. Filters will apply to the live movement history.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFAFBCB5))),
            const SizedBox(height: 12),
            const Chip(
              avatar: Icon(Icons.lock_clock_outlined, size: 15),
              label: Text('Waiting for Warehouse API'),
              visualDensity: VisualDensity.compact,
            ),
          ]),
        ),
        const SizedBox(height: 18),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Ledger ownership', message: 'Stock balances are derived from the movement ledger. This view is read-only; authorised inward, issue, transfer and allocation actions remain in their own Warehouse pages.', icon: Icons.verified_user_outlined),
    ]);
  }
}
class _InwardIssuePage extends StatefulWidget {
  const _InwardIssuePage({required this.movement});
  final String movement;
  @override
  State<_InwardIssuePage> createState() => _InwardIssuePageState();
}

class _InwardIssuePageState extends State<_InwardIssuePage> {
  void _newDraft() {
    final inward = widget.movement == 'Inward';
    final fields = inward
        ? const ['Receipt reference', 'Item / material', 'Quantity', 'Unit', 'Warehouse location', 'Source / supplier reference', 'Remarks']
        : const ['Issue reference', 'Item / material', 'Quantity', 'Unit', 'Warehouse location', 'Issue destination / department', 'Remarks'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    final formKey = GlobalKey<FormState>();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(inward ? 'New material inward draft' : 'New material issue draft'),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const _IntegrationStatusPanel(
                  title: 'Local draft only',
                  message: 'Review the movement details here. This draft does not change stock or create a Warehouse transaction.',
                  icon: Icons.edit_note_outlined,
                ),
                const SizedBox(height: 14),
                for (final field in fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextFormField(
                      controller: controllers[field],
                      keyboardType: field == 'Quantity'
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.text,
                      maxLines: field == 'Remarks' ? 3 : 1,
                      validator: field == 'Remarks'
                          ? null
                          : (value) {
                              final text = value?.trim() ?? '';
                              if (text.isEmpty) return 'Required';
                              if (field == 'Quantity') {
                                final quantity = double.tryParse(text);
                                if (quantity == null || quantity <= 0) return 'Enter a quantity greater than zero';
                              }
                              return null;
                            },
                      decoration: _localizedDecoration(context, InputDecoration(
                        labelText: field,
                        border: const OutlineInputBorder(),
                        alignLabelWithHint: true,
                      )),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
          FilledButton.icon(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final values = {for (final field in fields) field: controllers[field]!.text.trim()};
              Navigator.pop(dialogContext);
              showDialog<void>(
                context: this.context,
                builder: (previewContext) => AlertDialog(
                  title: Text(inward ? 'Review inward draft' : 'Review issue draft'),
                  content: SizedBox(
                    width: 500,
                    child: SingleChildScrollView(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        const _IntegrationStatusPanel(
                          title: 'Not submitted',
                          message: 'No stock movement has been recorded.',
                          icon: Icons.visibility_outlined,
                        ),
                        const SizedBox(height: 12),
                        for (final field in fields)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(field, style: Theme.of(previewContext).textTheme.labelMedium?.copyWith(color: const Color(0xFF9BAE9A))),
                              const SizedBox(height: 3),
                              Text(values[field]!.isEmpty ? '—' : values[field]!),
                            ]),
                          ),
                      ]),
                    ),
                  ),
                  actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
                ),
              );
            },
            icon: const Icon(Icons.preview_outlined),
            label: const Text('Review draft'),
          ),
        ],
      ),
    ).whenComplete(() {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final inward = widget.movement == 'Inward';
    final pageTitle = inward ? 'Material inward' : 'Material issue';
    final permissionPage = inward ? 'Material Inward' : 'Material Issue';
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor(permissionPage);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _IntegrationStatusPanel(title: inward ? 'Material receipt service not connected' : 'Material issue service not connected', message: inward ? 'Record supplier or source receipts here. Stock changes only after a verified Warehouse transaction.' : 'Record authorised material issues to departments here. Stock changes only after a verified Warehouse transaction.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text(pageTitle, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newDraft, icon: const Icon(Icons.add), label: Text(inward ? 'New inward draft' : 'New issue draft')),
      ]),
      const SizedBox(height: 5),
      Text(inward ? 'Receive and reference materials entering warehouse stock.' : 'Record materials issued to an authorised destination or department.'),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(inward ? 'Material inward entry' : 'Material issue entry', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _LoadingFieldPlaceholder(label: inward ? 'Receipt reference' : 'Issue reference'),
          const _LoadingFieldPlaceholder(label: 'Item / material'),
          const _LoadingFieldPlaceholder(label: 'Quantity'),
          const _LoadingFieldPlaceholder(label: 'Unit'),
          const _LoadingFieldPlaceholder(label: 'Warehouse location'),
          _LoadingFieldPlaceholder(label: inward ? 'Source / supplier reference' : 'Issue destination / department'),
        ]),
        const SizedBox(height: 14),
        _IntegrationStatusPanel(title: inward ? 'Inward record' : 'Issue record', message: inward ? 'Receipt details and source references will be shown here.' : 'Issue purpose and authorised reference will be shown here.', icon: inward ? Icons.move_to_inbox_outlined : Icons.outbox_outlined),
      ]))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(inward ? 'Receipt history' : 'Issue history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Reference'), _AttendanceColumnLabel('Item'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Location'), _AttendanceColumnLabel('Recorded date'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Center(child: Text(inward ? 'No inward records loaded' : 'No issue records loaded', style: const TextStyle(color: Color(0xFFAFBCB5)))),
        const SizedBox(height: 18),
      ]))),
    ]);
  }
}
class _FinishedBoxStoragePage extends StatefulWidget {
  const _FinishedBoxStoragePage();
  @override
  State<_FinishedBoxStoragePage> createState() => _FinishedBoxStoragePageState();
}

class _FinishedBoxStoragePageState extends State<_FinishedBoxStoragePage> {
  String _boxCode = '';

  void _newBatchDraft() {
    const fields = ['Batch reference', 'Production job card reference', 'Finished good item ID', 'Warehouse location ID', 'Box count'];
    final controllers = {for (final field in fields) field: TextEditingController()};
    final formKey = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('New finished-box batch draft'),
      content: SizedBox(width: 520, child: SingleChildScrollView(child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        const _IntegrationStatusPanel(title: 'Local draft only', message: 'This preview does not receive stock or generate box identities.', icon: Icons.edit_note_outlined),
        const SizedBox(height: 14),
        for (final field in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
          controller: controllers[field],
          keyboardType: field == 'Box count' ? TextInputType.number : TextInputType.text,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return 'Required';
            if (field == 'Box count') {
              final count = int.tryParse(text);
              if (count == null || count < 1 || count > 5000) return 'Enter a whole number from 1 to 5000';
            }
            return null;
          },
          decoration: _localizedDecoration(context, InputDecoration(labelText: field, border: const OutlineInputBorder())),
        )),
      ])))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!formKey.currentState!.validate()) return;
          final values = {for (final field in fields) field: controllers[field]!.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review finished-box batch'),
            content: SizedBox(width: 480, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not received', message: 'No finished-box batch or stock movement has been created.', icon: Icons.visibility_outlined),
              for (final field in fields) Padding(padding: const EdgeInsets.only(top: 8), child: Text(field + ': ' + values[field]!)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review draft')),
      ],
    )).whenComplete(() { for (final controller in controllers.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Finished Box Storage');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Finished-box storage service not connected', message: 'Warehouse receives production finished-box batches, maintains storage identity and exposes individual box lookup. Quality approval remains a separate Quality workflow.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Finished box storage', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _newBatchDraft, icon: const Icon(Icons.add), label: const Text('Receive batch draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Receive finished-box batches from Production and trace individual stored boxes.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Individual box lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        TextField(
          onChanged: (value) => setState(() => _boxCode = value),
          decoration: _localizedDecoration(context, InputDecoration(
            labelText: 'Scan or enter box code',
            hintText: 'Box code',
            prefixIcon: const Icon(Icons.qr_code_scanner_outlined),
            suffixIcon: _boxCode.isEmpty ? null : IconButton(onPressed: () => setState(() => _boxCode = ''), icon: const Icon(Icons.clear)),
            border: const OutlineInputBorder(),
          )),
        ),
        const SizedBox(height: 10),
        Text(_boxCode.trim().isEmpty ? 'Enter a box code to prepare a lookup.' : 'Lookup prepared for: ' + _boxCode.trim(),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const SizedBox(height: 8),
        const Text('Live box status and quality disposition will appear after the Warehouse API is connected.', style: TextStyle(color: Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Received finished-box batches', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Batch reference'), _AttendanceColumnLabel('Production job card'), _AttendanceColumnLabel('Box count'), _AttendanceColumnLabel('Warehouse location'), _AttendanceColumnLabel('Received date'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.inventory_2_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No finished-box batches loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Batch history will appear after verified Warehouse API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
        const SizedBox(height: 18),
      ]))),
    ]);
  }
}

class _WarehouseWorkspace extends StatefulWidget {
  const _WarehouseWorkspace();
  @override
  State<_WarehouseWorkspace> createState() => _WarehouseWorkspaceState();
}
class _WarehouseWorkspaceState extends State<_WarehouseWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Warehouse overview'),
    _WorkspacePageDefinition('Stock Overview', Icons.inventory_2_outlined, 'Current stock by item and location'),
    _WorkspacePageDefinition('Stock Ledger', Icons.receipt_long_outlined, 'Traceable stock movement history'),
    _WorkspacePageDefinition('Material Inward', Icons.move_to_inbox_outlined, 'Receive materials into warehouse stock'),
    _WorkspacePageDefinition('Material Issue', Icons.outbox_outlined, 'Issue authorised materials to departments'),
    _WorkspacePageDefinition('Transfers', Icons.swap_horiz_outlined, 'Stock movement between locations'),
    _WorkspacePageDefinition('Reservations', Icons.bookmark_border_outlined, 'Reserved stock against demand'),
    _WorkspacePageDefinition('Finished Box Storage', Icons.inventory_2_outlined, 'Receive and trace finished-box batches in Warehouse storage'),
    _WorkspacePageDefinition('Finished Box Allocation', Icons.all_inbox_outlined, 'Allocate finished boxes to approved dispatch requests'),
    _WorkspacePageDefinition('Customer Return Receipts', Icons.assignment_return_outlined, 'Receive returned physical boxes against Sales return reports'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'WAREHOUSE DEPARTMENT', title: 'Warehouse',
    subtitle: 'Authoritative stock ledger, movements, reservations and allocation.',
    icon: Icons.warehouse_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Warehouse overview',
          description: 'Stock balances are derived from the movement ledger. Warehouse owns allocation.',
          items: [
            _OverviewLink('Stock Overview', 'Review balances by item and location.', Icons.inventory_2_outlined, 1),
            _OverviewLink('Stock Ledger', 'Trace inward, issue, transfer and adjustment history.', Icons.receipt_long_outlined, 2),
            _OverviewLink('Material Inward', 'Receive materials and record supplier or source references.', Icons.move_to_inbox_outlined, 3),
            _OverviewLink('Material Issue', 'Record authorised issues to production and other destinations.', Icons.outbox_outlined, 4),
            _OverviewLink('Transfers', 'Move stock between warehouse locations with traceability.', Icons.swap_horiz_outlined, 5),
            _OverviewLink('Reservations', 'Review stock reserved against demand.', Icons.bookmark_border_outlined, 6),
            _OverviewLink('Finished Box Storage', 'Receive and trace production finished-box batches.', Icons.inventory_2_outlined, 7),
            _OverviewLink('Finished Box Allocation', 'Allocate stored finished boxes to approved dispatch requests.', Icons.all_inbox_outlined, 8),
            _OverviewLink('Customer Return Receipts', 'Receive physical returned boxes against Sales return reports.', Icons.assignment_return_outlined, 9),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2 ? const _StockLedgerPage()
      : _page == 3 ? const _InwardIssuePage(movement: 'Inward')
      : _page == 4 ? const _InwardIssuePage(movement: 'Issue')
      : _page == 7 ? const _FinishedBoxStoragePage()
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No warehouse records to display',
          emptyMessage: 'Verified warehouse data is required before balances or movements can appear.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Item', 'Location', 'On hand', 'Reserved', 'Available', 'Unit'],
            2 => const ['Date', 'Movement', 'Reference', 'Item', 'Quantity', 'Location'],
            3 => const ['Receipt', 'Supplier / source', 'Item', 'Quantity', 'Location', 'Date'],
            4 => const ['Issue', 'Destination', 'Item', 'Quantity', 'Location', 'Date'],
            5 => const ['Transfer', 'From', 'To', 'Item', 'Quantity', 'Status'],
            6 => const ['Reservation', 'Order', 'Item', 'Quantity', 'Status'],
            7 => const ['Batch reference', 'Production job card', 'Location', 'Box count', 'Received date', 'Status'],
            8 => const ['Allocation', 'Dispatch request', 'Order', 'Finished box', 'Quantity', 'Status'],
            _ => const ['Customer return', 'Dispatch shipment', 'Requested qty', 'Received boxes', 'Pending Quality', 'Status'],
          }),
  );
}

class _PurchasesWorkspace extends StatefulWidget {
  const _PurchasesWorkspace();
  @override
  State<_PurchasesWorkspace> createState() => _PurchasesWorkspaceState();
}
class _PurchasesWorkspaceState extends State<_PurchasesWorkspace> {
  int _page = 0;
  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Purchasing overview'),
    _WorkspacePageDefinition('Suppliers', Icons.business_outlined, 'Supplier register and details'),
    _WorkspacePageDefinition('Purchase Orders', Icons.shopping_bag_outlined, 'Purchase order register'),
    _WorkspacePageDefinition('Goods Receipts', Icons.move_to_inbox_outlined, 'Goods receipt records'),
  ];
  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PURCHASES DEPARTMENT', title: 'Purchases',
    subtitle: 'Supplier purchasing and goods-receipt records.',
    icon: Icons.shopping_cart_outlined, pages: _pages, selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(title: 'Purchasing overview',
          description: 'Supplier, order and receipt work are organised separately.',
          items: [
            _OverviewLink('Suppliers', 'Supplier records and purchasing references.', Icons.business_outlined, 1),
            _OverviewLink('Purchase Orders', 'Review purchase orders and their status.', Icons.shopping_bag_outlined, 2),
            _OverviewLink('Goods Receipts', 'Review receipts recorded against purchasing.', Icons.move_to_inbox_outlined, 3),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _DepartmentRecordPage(title: _pages[_page].label, description: _pages[_page].description,
          emptyTitle: 'No purchasing records to display',
          emptyMessage: 'Purchasing records will appear after verified API integration.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Supplier', 'Contact', 'Status', 'Last activity'],
            2 => const ['PO number', 'Supplier', 'Order date', 'Expected date', 'Status'],
            _ => const ['Receipt number', 'Purchase order', 'Supplier', 'Received date', 'Status'],
          }),
  );
}

class _SalesWorkspace extends StatefulWidget {
  const _SalesWorkspace();

  @override
  State<_SalesWorkspace> createState() => _SalesWorkspaceState();
}

class _SalesWorkspaceState extends State<_SalesWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Sales activity at a glance'),
    _WorkspacePageDefinition('Customers', Icons.people_alt_outlined, 'Customer directory, category and active status'),
    _WorkspacePageDefinition('Box Specifications', Icons.view_in_ar_outlined, 'Versioned customer box specifications'),
    _WorkspacePageDefinition('Production Mappings', Icons.account_tree_outlined, 'Finished-good and raw-material mapping for box specifications'),
    _WorkspacePageDefinition('Customer Orders', Icons.receipt_long_outlined, 'Create, review and maintain customer orders'),
    _WorkspacePageDefinition('Dispatch Requests', Icons.local_shipping_outlined, 'Assign eligible orders for dispatch'),
    _WorkspacePageDefinition('Customer Delivery Confirmations', Icons.fact_check_outlined, 'Customer confirmation of delivered quantities and outcomes'),
    _WorkspacePageDefinition('Customer Returns', Icons.assignment_return_outlined, 'Customer-reported returns against delivered shipments'),
    _WorkspacePageDefinition('Customer Return Resolutions', Icons.rule_outlined, 'Sales resolution of reported customer returns'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'SALES DEPARTMENT',
    title: 'Sales',
    subtitle: 'Customer relationships, orders and dispatch assignment.',
    icon: Icons.point_of_sale_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Sales overview',
          description: 'Maintain the customer directory, record customer orders and assign eligible orders for dispatch.',
          items: [
            _OverviewLink('Customers', 'Maintain customer name, category and active status.', Icons.people_alt_outlined, 1),
            _OverviewLink('Box Specifications', 'Maintain versioned box specifications and attributes.', Icons.view_in_ar_outlined, 2),
            _OverviewLink('Production Mappings', 'Maintain approved finished-good and raw-material mappings.', Icons.account_tree_outlined, 3),
            _OverviewLink('Customer Orders', 'Review order specifications, quantities and due dates.', Icons.receipt_long_outlined, 4),
            _OverviewLink('Dispatch Requests', 'Review orders assigned for shipment execution.', Icons.local_shipping_outlined, 5),
            _OverviewLink('Customer Delivery Confirmations', 'Record customer-confirmed delivery outcome and quantity.', Icons.fact_check_outlined, 6),
            _OverviewLink('Customer Returns', 'Record customer-reported return quantities and findings.', Icons.assignment_return_outlined, 7),
            _OverviewLink('Customer Return Resolutions', 'Resolve reported returns with an approved Sales disposition.', Icons.rule_outlined, 8),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _DepartmentRecordPage(
          title: _pages[_page].label,
          description: switch (_page) {
            1 => 'Customer directory with approved customer category and active status.',
            2 => 'Versioned box specification register and specification attributes.',
            3 => 'Production mapping from a box specification to a finished-good item and raw-material bill of materials.',
            4 => 'Customer order register and order details.',
            5 => 'Sales-owned dispatch assignment register.',
            6 => 'Customer delivery outcome, delivered quantity, confirmer and evidence reference.',
            7 => 'Customer-reported return quantity, findings and evidence reference.',
            _ => 'Sales review and resolution of a reported customer return.',
          },
          emptyTitle: switch (_page) {
            1 => 'No customers to display',
            2 => 'No box specifications to display',
            3 => 'No production mappings to display',
            4 => 'No customer orders to display',
            5 => 'No dispatch requests to display',
            6 => 'No customer delivery confirmations to display',
            7 => 'No customer returns to display',
            _ => 'No customer return resolutions to display',
          },
          emptyMessage: 'Records will appear when the verified Sales API is connected.',
          icon: _pages[_page].icon,
          columns: switch (_page) {
            1 => const ['Customer name', 'Category', 'Active'],
            2 => const ['Specification code', 'Name', 'Latest version', 'Active'],
            3 => const ['Specification', 'Finished good item', 'BOM lines', 'Version', 'Updated date'],
            4 => const ['Order number', 'Customer', 'Specification', 'Quantity', 'Due date', 'Status'],
            5 => const ['Request', 'Sales order', 'Customer', 'Planned quantity', 'Status'],
            6 => const ['Dispatch request', 'Outcome', 'Delivered quantity', 'Customer confirmer', 'Confirmed date'],
            7 => const ['Return', 'Dispatch request', 'Requested quantity', 'Customer findings', 'Status'],
            _ => const ['Return', 'Disposition', 'Accounted quantity', 'Reason', 'Reviewed date'],
          },
        ),
  );
}

class _ProductionReworkPage extends StatefulWidget {
  const _ProductionReworkPage();
  @override
  State<_ProductionReworkPage> createState() => _ProductionReworkPageState();
}

class _ProductionReworkPageState extends State<_ProductionReworkPage> {
  String _query = '';
  String _passFilter = 'All passes';

  void _prepareRework() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Defect reference': TextEditingController(),
      'Quality hold reference (optional)': TextEditingController(),
      'Affected quantity': TextEditingController(),
      'Unit': TextEditingController(),
      'Pass number': TextEditingController(text: '1'),
      'Quality disposition reference (optional)': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('New production rework draft'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'Rework must reference the recorded defect and applicable Quality hold or disposition. This preview does not change job-card quantities or release held goods.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            keyboardType: entry.key == 'Affected quantity' || entry.key == 'Pass number'
                ? TextInputType.numberWithOptions(decimal: entry.key == 'Affected quantity')
                : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key.contains('(optional)')) return null;
              if (text.isEmpty) return 'Required';
              if (entry.key == 'Production job-card ID' && !(RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              if (entry.key == 'Pass number') {
                final n = int.tryParse(text);
                if (n == null || n < 1) return 'Enter a whole pass number from 1 onward';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review rework draft'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No rework record has been created. Quality disposition remains independently controlled.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + (entry.value.isEmpty ? '—' : entry.value))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review rework')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Rework');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production rework service not connected', message: 'Rework records are linked to job cards, defect references and Quality hold/disposition references. Quality owns the acceptance or rejection decision.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Production rework', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _prepareRework, icon: const Icon(Icons.add), label: const Text('New rework draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Track affected quantities and successive rework passes without replacing the Quality disposition.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
        final search = TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: _localizedDecoration(context, const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search job card or defect reference', border: OutlineInputBorder(), isDense: true)),
        );
        final filter = DropdownButtonFormField<String>(
          value: _passFilter,
          isExpanded: true,
          decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Rework pass', border: OutlineInputBorder(), isDense: true)),
          items: const ['All passes', 'Pass 1', 'Pass 2', 'Pass 3+'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (value) => setState(() => _passFilter = value ?? 'All passes'),
        );
        final clear = OutlinedButton.icon(
          onPressed: _query.isEmpty && _passFilter == 'All passes' ? null : () => setState(() { _query = ''; _passFilter = 'All passes'; }),
          icon: const Icon(Icons.filter_alt_off),
          label: const Text('Clear'),
        );
        return constraints.maxWidth < 620
            ? Column(children: [search, const SizedBox(height: 10), filter, const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: clear)])
            : Row(children: [Expanded(flex: 3, child: search), const SizedBox(width: 10), Expanded(child: filter), const SizedBox(width: 10), clear]);
      }))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Job card'), _AttendanceColumnLabel('Defect reference'), _AttendanceColumnLabel('Affected quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Pass'), _AttendanceColumnLabel('Quality disposition'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Icon(_query.isNotEmpty || _passFilter != 'All passes' ? Icons.filter_alt_off : Icons.build_circle_outlined, size: 34, color: const Color(0xFF89968E)),
        const SizedBox(height: 10),
        Center(child: Text(_query.isNotEmpty || _passFilter != 'All passes' ? 'No rework records match these filters' : 'No rework records loaded', style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Rework history will appear from the Production API for each job card.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Production and Quality boundary', message: 'Production records affected quantity and pass number against a defect. Quality independently records the quality disposition; a rework entry is not an approval or release.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _CorrugatedWipPage extends StatefulWidget {
  const _CorrugatedWipPage();
  @override
  State<_CorrugatedWipPage> createState() => _CorrugatedWipPageState();
}

class _CorrugatedWipPageState extends State<_CorrugatedWipPage> {
  final _jobCardId = TextEditingController();
  String _movementFilter = 'All movements';
  String _lookupMessage = 'Enter a job-card ID to prepare a WIP lookup.';

  @override
  void dispose() {
    _jobCardId.dispose();
    super.dispose();
  }

  void _openTransferDraft() {
    final fields = {
      'Destination job-card ID': TextEditingController(),
      'Quantity': TextEditingController(),
      'Unit': TextEditingController(),
      'Reason': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Buffer WIP transfer draft'),
      content: SizedBox(width: 500, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local preview only', message: 'The transfer will not reserve or move WIP until the Production API validates both job cards and records the transaction.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            maxLines: entry.key == 'Reason' ? 3 : 1,
            keyboardType: entry.key == 'Quantity' ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Required';
              if (entry.key == 'Destination job-card ID' && !(RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text)) return 'Enter a valid destination job-card UUID';
              if (entry.key == 'Quantity') {
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text)) return 'Enter a valid job-card UUID';
              if (entry.key == 'Affected quantity') {
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              if (entry.key == 'Pass number') {
                final n = int.tryParse(text);
                if (n == null || n < 1) return 'Enter a whole pass number from 1 onward';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review rework draft'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No rework record has been created. Quality disposition remains independently controlled.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + (entry.value.isEmpty ? '—' : entry.value))),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review rework')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canDraft = WorkspaceAccessScope.of(context).canCreateDraftFor('Rework');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production rework service not connected', message: 'Rework records are linked to job cards, defect references and Quality hold/disposition references. Quality owns the acceptance or rejection decision.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Production rework', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
        if (canDraft) FilledButton.icon(onPressed: _prepareRework, icon: const Icon(Icons.add), label: const Text('New rework draft')),
      ]),
      const SizedBox(height: 5),
      const Text('Track affected quantities and successive rework passes without replacing the Quality disposition.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
        final search = TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: _localizedDecoration(context, const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search job card or defect reference', border: OutlineInputBorder(), isDense: true)),
        );
        final filter = DropdownButtonFormField<String>(
          value: _passFilter,
          isExpanded: true,
          decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Rework pass', border: OutlineInputBorder(), isDense: true)),
          items: const ['All passes', 'Pass 1', 'Pass 2', 'Pass 3+'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (value) => setState(() => _passFilter = value ?? 'All passes'),
        );
        final clear = OutlinedButton.icon(
          onPressed: _query.isEmpty && _passFilter == 'All passes' ? null : () => setState(() { _query = ''; _passFilter = 'All passes'; }),
          icon: const Icon(Icons.filter_alt_off),
          label: const Text('Clear'),
        );
        return constraints.maxWidth < 620
            ? Column(children: [search, const SizedBox(height: 10), filter, const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: clear)])
            : Row(children: [Expanded(flex: 3, child: search), const SizedBox(width: 10), Expanded(child: filter), const SizedBox(width: 10), clear]);
      }))),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Job card'), _AttendanceColumnLabel('Defect reference'), _AttendanceColumnLabel('Affected quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Pass'), _AttendanceColumnLabel('Quality disposition'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 18),
        Icon(_query.isNotEmpty || _passFilter != 'All passes' ? Icons.filter_alt_off : Icons.build_circle_outlined, size: 34, color: const Color(0xFF89968E)),
        const SizedBox(height: 10),
        Center(child: Text(_query.isNotEmpty || _passFilter != 'All passes' ? 'No rework records match these filters' : 'No rework records loaded', style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Rework history will appear from the Production API for each job card.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Production and Quality boundary', message: 'Production records affected quantity and pass number against a defect. Quality independently records the quality disposition; a rework entry is not an approval or release.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _CorrugatedWipPage extends StatefulWidget {
  const _CorrugatedWipPage();
  @override
  State<_CorrugatedWipPage> createState() => _CorrugatedWipPageState();
}

class _CorrugatedWipPageState extends State<_CorrugatedWipPage> {
  final _jobCardId = TextEditingController();
  String _movementFilter = 'All movements';
  String _lookupMessage = 'Enter a job-card ID to prepare a WIP lookup.';

  @override
  void dispose() {
    _jobCardId.dispose();
    super.dispose();
  }

  void _openTransferDraft() {
    final fields = {
      'Destination job-card ID': TextEditingController(),
      'Quantity': TextEditingController(),
      'Unit': TextEditingController(),
      'Reason': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Buffer WIP transfer draft'),
      content: SizedBox(width: 500, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local preview only', message: 'The transfer will not reserve or move WIP until the Production API validates both job cards and records the transaction.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            maxLines: entry.key == 'Reason' ? 3 : 1,
            keyboardType: entry.key == 'Quantity' ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Required';
              if (entry.key == 'Destination job-card ID' && !(RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text)) return 'Enter a valid destination job-card UUID';
              if (entry.key == 'Quantity') {
                final q = double.tryParse(text);
                if (q == null || q <= 0) return 'Enter a quantity greater than zero';
              }
              return null;
            },
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder())),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review WIP transfer'),
            content: SizedBox(width: 460, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not submitted', message: 'No buffer WIP transfer has been created.', icon: Icons.visibility_outlined),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 8), child: Text(entry.key + ': ' + entry.value)),
            ])),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review transfer')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = WorkspaceAccessScope.of(context).canCreateDraftFor('Corrugated WIP');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(
        title: 'Corrugated WIP service not connected',
        message: 'This workspace follows the corrugated buffer WIP API: per-job-card available quantity, receipt and issue movements, reversals and authorised buffer transfers. Other stage WIP is not inferred from this ledger.',
        icon: Icons.cloud_off_outlined,
      ),
      const SizedBox(height: 20),
      Text('Corrugated work in progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Inspect the buffer balance and movement history for one production job card.'),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Job-card lookup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final field = TextField(
            controller: _jobCardId,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Production job-card ID', hintText: 'UUID from Job Cards', prefixIcon: Icon(Icons.assignment_outlined), border: OutlineInputBorder())),
            onChanged: (_) => setState(() => _lookupMessage = 'Lookup not submitted.'),
          );
          final action = FilledButton.icon(
            onPressed: () => setState(() => _lookupMessage = _jobCardId.text.trim().isEmpty
                ? 'Enter a job-card ID first.'
                : 'Lookup prepared for job card: ' + _jobCardId.text.trim() + '. Connect the API to retrieve its live buffer balance.'),
            icon: const Icon(Icons.search),
            label: const Text('Prepare lookup'),
          );
          return constraints.maxWidth < 560
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [field, const SizedBox(height: 10), action])
              : Row(children: [Expanded(child: field), const SizedBox(width: 10), action]);
        }),
        const SizedBox(height: 10),
        Text(_lookupMessage, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
      ]))),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        final balance = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.inventory_2_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Available buffer quantity', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text('—', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const Text('Unit returned by WIP ledger', style: TextStyle(color: Color(0xFFAFBCB5))),
        ])));
        final action = Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.swap_horiz_outlined, color: Color(0xFFB9C9B8)),
          const SizedBox(height: 10),
          Text('Buffer transfer', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          const Text('Transfer available WIP to another job card with a recorded reason.', style: TextStyle(color: Color(0xFFAFBCB5))),
          const SizedBox(height: 10),
          if (canTransfer) OutlinedButton.icon(onPressed: _openTransferDraft, icon: const Icon(Icons.add), label: const Text('Prepare transfer draft')),
        ])));
        return narrow ? Column(children: [balance, action]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: balance), const SizedBox(width: 12), Expanded(child: action)]);
      }),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('WIP movement history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          SizedBox(width: 180, child: DropdownButtonFormField<String>(
            value: _movementFilter,
            isExpanded: true,
            decoration: _localizedDecoration(context, const InputDecoration(labelText: 'Movement', border: OutlineInputBorder(), isDense: true)),
            items: const ['All movements', 'RECEIPT', 'ISSUE', 'REVERSAL'].map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _movementFilter = value ?? 'All movements'),
          )),
        ]),
        const SizedBox(height: 12),
        const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _AttendanceColumnLabel('Date'), _AttendanceColumnLabel('Movement'), _AttendanceColumnLabel('Quantity'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Reversal of'), _AttendanceColumnLabel('Reason'),
        ])),
        const Divider(color: Color(0xFF35423D)),
        const SizedBox(height: 20),
        const Center(child: Icon(Icons.swap_horiz_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 10),
        const Center(child: Text('No WIP movements loaded', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('Receipt, issue and reversal history will appear for the selected job card after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 12),
      const _IntegrationStatusPanel(title: 'Movement control', message: 'WIP reversal is a separate audited movement referencing the original movement. Buffer transfers require a destination job card, quantity, unit and reason.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionOutputPage extends StatefulWidget {
  const _ProductionOutputPage();
  @override
  State<_ProductionOutputPage> createState() => _ProductionOutputPageState();
}

class _ProductionOutputPageState extends State<_ProductionOutputPage> {
  DateTime _selectedDate = DateTime.now();

  String get _dateLabel => _selectedDate.year.toString() + '-' +
      _selectedDate.month.toString().padLeft(2, '0') + '-' +
      _selectedDate.day.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _shiftDate(int days) => setState(() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + days);
  });

  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFB9C9B8)),
      const SizedBox(height: 10),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
    ]),
  ));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _IntegrationStatusPanel(
      title: 'Production output report not connected',
      message: 'The daily output report will show stage-level input, completed output and wastage from verified Production records. No sample totals are displayed.',
      icon: Icons.cloud_off_outlined,
    ),
    const SizedBox(height: 20),
    Text('Daily production output', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
    const SizedBox(height: 5),
    const Text('Review recorded production quantities by operation date and approved production stage.'),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(builder: (context, constraints) {
      final controls = Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous day', onPressed: () => _shiftDate(-1), icon: const Icon(Icons.chevron_left)),
        OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text(_dateLabel)),
        IconButton(tooltip: 'Next day', onPressed: () => _shiftDate(1), icon: const Icon(Icons.chevron_right)),
      ]);
      return constraints.maxWidth < 500
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report date', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              controls,
            ])
          : Row(children: [const Expanded(child: Text('Report date', style: TextStyle(fontWeight: FontWeight.w700))), controls]);
    }))),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 540;
      final metrics = [
        _metric('Input quantity', '—', Icons.input_outlined),
        _metric('Completed output', '—', Icons.inventory_2_outlined),
        _metric('Recorded wastage', '—', Icons.delete_outline),
      ];
      return narrow
          ? Column(children: [for (final metric in metrics) Padding(padding: const EdgeInsets.only(bottom: 8), child: metric)])
          : Row(children: [for (var i = 0; i < metrics.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: metrics[i])]]);
    }),
    const SizedBox(height: 8),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Stage output breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        _AttendanceColumnLabel('Stage'), _AttendanceColumnLabel('Input'), _AttendanceColumnLabel('Output'), _AttendanceColumnLabel('Wastage'), _AttendanceColumnLabel('Unit'), _AttendanceColumnLabel('Machine'), _AttendanceColumnLabel('Shift'),
      ])),
      const Divider(color: Color(0xFF35423D)),
      const SizedBox(height: 20),
      const Center(child: Icon(Icons.query_stats_outlined, size: 36, color: Color(0xFF89968E))),
      const SizedBox(height: 10),
      const Center(child: Text('No output records for this date', style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 5),
      Center(child: Text('Selected date: ' + _dateLabel, style: const TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 5),
      const Center(child: Text('Records will load from the daily Production output report.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      const SizedBox(height: 18),
    ]))),
    const SizedBox(height: 12),
    const _IntegrationStatusPanel(
      title: 'Source of totals',
      message: 'Totals are grouped by production stage and unit. Output and wastage remain separate measures; this report does not calculate finished-box stock or Warehouse balances.',
      icon: Icons.fact_check_outlined,
    ),
  ]);
}

class _StageBoardPage extends StatefulWidget {
  const _StageBoardPage();
  @override
  State<_StageBoardPage> createState() => _StageBoardPageState();
}

class _StageBoardPageState extends State<_StageBoardPage> {
  static const _stages = <String>['Corrugation', 'Printing', 'Slotting', 'Gluing'];
  static const _stageIcons = <IconData>[Icons.view_day_outlined, Icons.print_outlined, Icons.content_cut_outlined, Icons.inventory_2_outlined];
  static const _stageDescriptions = <String>[
    'Board formation and corrugation work queue.',
    'Print jobs and approved artwork references.',
    'Slotting and cutting work queue.',
    'Pasting, gluing and stage completion queue.',
  ];
  int _selectedStage = 0;

  void _prepareStageRun() {
    final fields = {
      'Production job-card ID': TextEditingController(),
      'Operation date': TextEditingController(),
      'Machine reference': TextEditingController(),
      'Shift reference': TextEditingController(),
      'Input quantity': TextEditingController(),
      'Output quantity': TextEditingController(),
      'Wastage quantity': TextEditingController(),
      'Unit': TextEditingController(),
    };
    final key = GlobalKey<FormState>();
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text('Prepare ' + _stages[_selectedStage] + ' stage record'),
      content: SizedBox(width: 540, child: SingleChildScrollView(child: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _IntegrationStatusPanel(title: 'Local draft only', message: 'This form mirrors the stage-run API fields. It does not record output, update WIP or advance a job card.', icon: Icons.edit_note_outlined),
          const SizedBox(height: 14),
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
            controller: entry.value,
            readOnly: entry.key == 'Operation date',
            keyboardType: entry.key.contains('quantity') || entry.key.contains('Quantity') ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (entry.key == 'Production job-card ID') return text.isEmpty ? 'Required' : (RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
)).hasMatch(text) ? null : 'Enter a valid job-card UUID';
              if (entry.key == 'Operation date' || entry.key == 'Unit') return text.isEmpty ? 'Required' : null;
              if (entry.key == 'Machine reference') return text.isEmpty ? 'Select a registered machine or enter its reference' : null;
              if (entry.key.contains('quantity') || entry.key.contains('Quantity')) {
                final amount = double.tryParse(text);
                if (amount == null || amount < 0) return 'Enter zero or a positive quantity';
              }
              return null;
            },
            onTap: entry.key == 'Operation date' ? () async {
              final picked = await showDatePicker(context: dialogContext, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (picked != null) entry.value.text = picked.year.toString() + '-' + picked.month.toString().padLeft(2, '0') + '-' + picked.day.toString().padLeft(2, '0');
            } : null,
            decoration: _localizedDecoration(context, InputDecoration(labelText: entry.key, border: const OutlineInputBorder(), suffixIcon: entry.key == 'Operation date' ? const Icon(Icons.calendar_today_outlined) : null)),
          )),
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Discard')),
        FilledButton(onPressed: () {
          if (!key.currentState!.validate()) return;
          final values = {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
          Navigator.pop(dialogContext);
          showDialog<void>(context: this.context, builder: (previewContext) => AlertDialog(
            title: const Text('Review stage record'),
            content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _IntegrationStatusPanel(title: 'Not recorded', message: 'No stage run or production quantity has been created.', icon: Icons.visibility_outlined),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Stage: ' + _stages[_selectedStage], style: const TextStyle(fontWeight: FontWeight.w700))),
              for (final entry in values.entries) Padding(padding: const EdgeInsets.only(top: 7), child: Text(entry.key + ': ' + entry.value)),
            ]))),
            actions: [FilledButton(onPressed: () => Navigator.pop(previewContext), child: const Text('Done'))],
          ));
        }, child: const Text('Review stage record')),
      ],
    )).whenComplete(() { for (final controller in fields.values) { controller.dispose(); } });
  }

  @override
  Widget build(BuildContext context) {
    final canRecord = WorkspaceAccessScope.of(context).canCreateDraftFor('Stage Board');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _IntegrationStatusPanel(title: 'Production queue not connected', message: 'The stage board layout is ready. Job cards and stage transitions will appear after backend integration.', icon: Icons.cloud_off_outlined),
      const SizedBox(height: 22),
      Text('Production stage board', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      const Text('Select an operation to inspect its queue and prepare a stage record.'),
      const SizedBox(height: 18),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 4 : constraints.maxWidth >= 650 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _stages.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 210),
          itemBuilder: (context, index) {
            final selected = index == _selectedStage;
            return Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => setState(() => _selectedStage = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(border: Border.all(color: selected ? const Color(0xFF8FA88F) : Colors.transparent, width: 1.5), borderRadius: BorderRadius.circular(14), color: selected ? const Color(0xFF202C26) : null),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF3B5145), borderRadius: BorderRadius.circular(11)), child: Icon(_stageIcons[index], color: const Color(0xFFD0DEC9))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stages[index], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                    if (selected) const Icon(Icons.check_circle, color: Color(0xFFB9C9B8), size: 19),
                  ]),
                  const SizedBox(height: 12),
                  Text(_stageDescriptions[index], maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
                  const Spacer(),
                  Row(children: [
                    const Icon(Icons.inbox_outlined, size: 17, color: Color(0xFF89968E)),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('Queue not loaded', style: TextStyle(fontSize: 12, color: Color(0xFFAFBCB5)))),
                    Text(selected ? 'Selected' : 'Open', style: const TextStyle(fontSize: 11, color: Color(0xFFB9C9B8), fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ));
          },
        );
      }),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_stageIcons[_selectedStage], color: const Color(0xFFB9C9B8), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Text(_stages[_selectedStage] + ' queue', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          if (canRecord) FilledButton.icon(onPressed: _prepareStageRun, icon: const Icon(Icons.add), label: const Text('Prepare stage record')),
        ]),
        const SizedBox(height: 8),
        Text(_stageDescriptions[_selectedStage], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFAFBCB5))),
        const Divider(height: 24, color: Color(0xFF35423D)),
        const Center(child: Icon(Icons.inbox_outlined, size: 34, color: Color(0xFF89968E))),
        const SizedBox(height: 8),
        const Center(child: Text('No job cards loaded for this stage', style: TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(height: 5),
        const Center(child: Text('The live queue will show eligible job cards and recorded stage history after API integration.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAFBCB5)))),
      ]))),
      const SizedBox(height: 14),
      const _IntegrationStatusPanel(title: 'Stage hand-off', message: 'Stage runs record operation date, machine, shift, input, output, wastage and unit. Job-card completion and downstream hand-off remain governed by server-side workflow rules.', icon: Icons.fact_check_outlined),
    ]);
  }
}

class _ProductionWorkspace extends StatefulWidget {
  const _ProductionWorkspace();

  @override
  State<_ProductionWorkspace> createState() => _ProductionWorkspaceState();
}

class _ProductionWorkspaceState extends State<_ProductionWorkspace> {
  int _page = 0;

  static const _pages = <_WorkspacePageDefinition>[
    _WorkspacePageDefinition('Overview', Icons.dashboard_outlined, 'Production activity overview'),
    _WorkspacePageDefinition('Job Cards', Icons.assignment_outlined, 'Job card register and details'),
    _WorkspacePageDefinition('Stage Board', Icons.view_kanban_outlined, 'Production stage work queues'),
    _WorkspacePageDefinition('Corrugated WIP', Icons.pending_actions_outlined, 'Corrugated board buffer receipts, issues and movement history'),
    _WorkspacePageDefinition('Production Output', Icons.inventory_2_outlined, 'Completed production quantities by stage and job card'),
    _WorkspacePageDefinition('Rework', Icons.build_circle_outlined, 'Rework tracking and disposition'),
  ];

  @override
  Widget build(BuildContext context) => _DepartmentLayout(
    eyebrow: 'PRODUCTION DEPARTMENT',
    title: 'Production',
    subtitle: 'Job cards, production stages, work in progress and output.',
    icon: Icons.precision_manufacturing_outlined,
    pages: _pages,
    selectedPage: _page,
    onSelectPage: (value) => setState(() => _page = value),
    child: _page == 0
      ? _DepartmentOverview(
          title: 'Production overview',
          description: 'Move between job-card control, stage queues and production tracking.',
          items: [
            _OverviewLink('Job Cards', 'Review job-card references and planned work.', Icons.assignment_outlined, 1),
            _OverviewLink('Stage Board', 'Corrugation, printing/slotting and pasting/gluing queues.', Icons.view_kanban_outlined, 2),
            _OverviewLink('Corrugated WIP', 'Review corrugated buffer receipts, issues and transfers.', Icons.pending_actions_outlined, 3),
            _OverviewLink('Production Output', 'Review completed production quantities.', Icons.inventory_2_outlined, 4),
            _OverviewLink('Rework', 'Review work requiring rework.', Icons.build_circle_outlined, 5),
          ],
          onOpen: (value) => setState(() => _page = value),
        )
      : _page == 2
          ? const _StageBoardPage()
          : _page == 3
              ? const _CorrugatedWipPage()
              : _page == 5
                  ? const _ProductionReworkPage()
                  : _page == 4
              ? const _ProductionOutputPage()
              : _DepartmentRecordPage(
              title: _pages[_page].label,
              description: _pages[_page].description,
              emptyTitle: 'No production records to display',
              emptyMessage: 'Job card and production information will appear after verified API integration.',
              icon: _pages[_page].icon,
              columns: switch (_page) {
                1 => const ['Job card', 'Sales order', 'Specification', 'Planned qty', 'Due date', 'Status'],
                3 => const ['Job card', 'Available corrugated WIP', 'Unit', 'Last movement'],
                4 => const ['Job card', 'Production stage', 'Completed quantity', 'Unit', 'Recorded date'],
                _ => const ['Job card', 'Rework reason', 'Quantity', 'Disposition', 'Status'],
              },
            ),
  );
}

class _IntegrationStatusPanel extends StatelessWidget {
  const _IntegrationStatusPanel({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFE2C68C), size: 24),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFAFBCB5))),
          ])),
        ],
      ),
    ),
  );
}

class _ModulePlaceholder extends StatelessWidget {
  const _ModulePlaceholder({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(module.icon, size: 42, color: const Color(0xFFB7C8B2)),
              const SizedBox(height: 18),
              Text(module.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              Text(module.description, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              const Text('Backend integration pending verification',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE2C68C), fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This workspace is a frontend shell. No transaction is submitted and no production record is created.',
                textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    ),
  );
}
