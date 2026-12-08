// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppL10nHe extends AppL10n {
  AppL10nHe([String locale = 'he']) : super(locale);

  @override
  String get cancel => 'ביטול';

  @override
  String get save => 'שמירה';

  @override
  String get delete => 'מחיקה';

  @override
  String get clear => 'ניקוי';

  @override
  String get open => 'פתיחה';

  @override
  String get share => 'שיתוף';

  @override
  String get edit => 'עריכה';

  @override
  String get remove => 'הסרה';

  @override
  String get undo => 'ביטול הפעולה';

  @override
  String get allow => 'אישור';

  @override
  String get block => 'חסימה';

  @override
  String get copied => 'הועתק';

  @override
  String get more => 'עוד';

  @override
  String get close => 'סגירה';

  @override
  String get reload => 'טעינה מחדש';

  @override
  String get back => 'חזרה';

  @override
  String get forward => 'קדימה';

  @override
  String get home => 'דף הבית';

  @override
  String get menu => 'תפריט';

  @override
  String get settings => 'הגדרות';

  @override
  String get newTab => 'כרטיסייה חדשה';

  @override
  String get newPrivateTab => 'כרטיסייה פרטית חדשה';

  @override
  String get privateTab => 'כרטיסייה פרטית';

  @override
  String get bookmarks => 'סימניות';

  @override
  String get history => 'היסטוריה';

  @override
  String get readingList => 'רשימת קריאה';

  @override
  String get downloads => 'הורדות';

  @override
  String get tabs => 'כרטיסיות';

  @override
  String get name => 'שם';

  @override
  String get address => 'כתובת';

  @override
  String get today => 'היום';

  @override
  String get yesterday => 'אתמול';

  @override
  String get privacyReport => 'דוח פרטיות';

  @override
  String downloadStarted(String name) {
    return 'ההורדה של $name התחילה';
  }

  @override
  String get cantDownload => 'אי אפשר להוריד את הקובץ הזה';

  @override
  String savedToDownloads(String name) {
    return '$name נשמר בהורדות';
  }

  @override
  String get show => 'הצגה';

  @override
  String couldntSave(String name) {
    return 'לא ניתן היה לשמור את $name';
  }

  @override
  String get badCertificate =>
      'אישור האבטחה של האתר הזה לא תקין, ולכן הוא לא נפתח.';

  @override
  String get findNoMatches => 'אין תוצאות';

  @override
  String findCount(int active, int count) {
    return '$active מתוך $count';
  }

  @override
  String get openInNewTab => 'פתיחה בכרטיסייה חדשה';

  @override
  String get openInPrivateTab => 'פתיחה בכרטיסייה פרטית';

  @override
  String get openImageInNewTab => 'פתיחת התמונה בכרטיסייה חדשה';

  @override
  String get copyLink => 'העתקת הקישור';

  @override
  String get copyImageAddress => 'העתקת כתובת התמונה';

  @override
  String get openInAnotherAppTitle => 'לפתוח באפליקציה אחרת?';

  @override
  String get externalMail => 'הקישור הזה פותח הודעה חדשה באפליקציית הדואר שלך.';

  @override
  String get externalTel => 'הקישור הזה מחייג למספר באפליקציית הטלפון שלך.';

  @override
  String get externalOther => 'הדף הזה מבקש לפתוח אפליקציה אחרת בטלפון שלך.';

  @override
  String get stayHere => 'להישאר כאן';

  @override
  String get notSecureTitle => 'אתר לא מאובטח';

  @override
  String notSecureBody(String host) {
    return 'האתר $host לא מציע חיבור מאובטח (HTTPS). אם ממשיכים, אחרים ברשת שלך יכולים לראות ולשנות את מה שנשלח ומתקבל באתר הזה.';
  }

  @override
  String get continueAnyway => 'להמשיך בכל זאת';

  @override
  String get goBack => 'חזרה';

  @override
  String permissionAsk(String host, String what) {
    return 'לאפשר לאתר $host להשתמש ב$what?';
  }

  @override
  String get permWhatCamera => 'מצלמה';

  @override
  String get permWhatMicrophone => 'מיקרופון';

  @override
  String get permWhatLocation => 'מיקום';

  @override
  String listAnd(String first, String last) {
    return '$first ו$last';
  }

  @override
  String listComma(String first, String next) {
    return '$first, $next';
  }

  @override
  String get permissionPrivateNote => 'בכרטיסייה פרטית השאלה נשאלת בכל פעם.';

  @override
  String get permissionChangeLater =>
      'אפשר לשנות את זה אחר כך בתפריט האתר (המגן) או בהגדרות > הרשאות אתרים.';

  @override
  String get onlyThisTime => 'רק הפעם';

  @override
  String get readerCant => 'אי אפשר להציג את הדף הזה בתצוגת קריאה';

  @override
  String get readerNeedsJs =>
      'תצוגת קריאה דורשת ש-JavaScript יהיה פעיל באתר הזה';

  @override
  String get addedToReadingList => 'נוסף לרשימת הקריאה';

  @override
  String get addedToReadingListOffline =>
      'נוסף לרשימת הקריאה ונשמר לקריאה בלי חיבור';

  @override
  String get couldntAddReading => 'לא ניתן היה להוסיף לרשימת הקריאה';

  @override
  String get savedCopyUnavailable => 'העותק השמור לא זמין. הדף נפתח במקומו.';

  @override
  String get noHomeShortcuts => 'מסך הבית שלך לא תומך בקיצורי דרך';

  @override
  String get fireTitle => 'לסגור את כל הכרטיסיות ולנקות נתונים?';

  @override
  String get fireBody =>
      'כל הכרטיסיות, הרגילות והפרטיות, ייסגרו, וקובצי Cookie, נתוני אתרים והמטמון יימחקו מהטלפון הזה. החיבור שלך לאתרים ינותק. הסימניות, רשימת הקריאה וההורדות נשארות.';

  @override
  String get fireAlsoHistory => 'למחוק גם את ההיסטוריה ואת דוח הפרטיות';

  @override
  String get rangeLastHour => 'השעה האחרונה';

  @override
  String get rangeLast24 => '24 השעות האחרונות';

  @override
  String get rangeLast7Days => '7 הימים האחרונים';

  @override
  String get rangeAll => 'כל ההיסטוריה';

  @override
  String get fireDone => 'הכרטיסיות נסגרו ונתוני הגלישה נוקו';

  @override
  String get bookmarkAction => 'הוספה לסימניות';

  @override
  String get removeBookmark => 'הסרת הסימנייה';

  @override
  String get bookmarked => 'נוסף לסימניות';

  @override
  String get bookmarkRemoved => 'הסימנייה הוסרה';

  @override
  String get leaveReader => 'יציאה מתצוגת קריאה';

  @override
  String get readerView => 'תצוגת קריאה';

  @override
  String get addToReadingList => 'הוספה לרשימת הקריאה';

  @override
  String get saveAgainReadingList => 'שמירה מחדש ברשימת הקריאה';

  @override
  String get findInPage => 'חיפוש בדף';

  @override
  String get printOrPdf => 'הדפסה או שמירה כ-PDF';

  @override
  String get shareAsQr => 'שיתוף כקוד QR';

  @override
  String get addToHomeScreen => 'הוספה למסך הבית';

  @override
  String get desktopSite => 'אתר למחשב';

  @override
  String get fireMenu => 'סגירת כל הכרטיסיות וניקוי נתונים';

  @override
  String get pageStopped => 'הדף הזה הפסיק לפעול.';

  @override
  String get previous => 'הקודם';

  @override
  String get next => 'הבא';

  @override
  String get siteProtection => 'הגנה באתר';

  @override
  String get addressHint => 'חיפוש או הקלדת כתובת';

  @override
  String get addressHintPrivate => 'כרטיסייה פרטית: חיפוש או הקלדת כתובת';

  @override
  String get voiceSearch => 'חיפוש קולי';

  @override
  String get scanQr => 'סריקת קוד QR';

  @override
  String get privateTooltip =>
      'כרטיסייה פרטית: בלי היסטוריה, קובצי Cookie נמחקים בסגירה';

  @override
  String searchWith(String engine) {
    return 'חיפוש ב-$engine';
  }

  @override
  String get qrPrompt => 'כוונו את המצלמה אל קוד QR';

  @override
  String get voicePrompt => 'אמרו מה לחפש, או כתובת';

  @override
  String get pinToStart => 'הצמדה לדף הפתיחה';

  @override
  String get unpinFromStart => 'ביטול ההצמדה לדף הפתיחה';

  @override
  String get pinnedToStart => 'הוצמד לדף הפתיחה';

  @override
  String get unpinnedFromStart => 'הוסר מדף הפתיחה';

  @override
  String get editThisSearch => 'עריכת החיפוש הזה';

  @override
  String get yourPasswords => 'הסיסמאות שלך';

  @override
  String get passwordsTip =>
      'ZT Browser אף פעם לא שומר סיסמאות. מנהל הסיסמאות שלך (Bitwarden, Proton Pass, 1Password...) ממלא טופסי כניסה דרך המילוי האוטומטי של Android, גם בכרטיסיות פרטיות.';

  @override
  String get chooseInAndroid => 'בחירה ב-Android';

  @override
  String get gotIt => 'הבנתי';

  @override
  String get privateExplain =>
      'דפים שנפתחים כאן לא נשמרים בהיסטוריה. קובצי Cookie ונתוני אתרים נשמרים בנפרד מהכרטיסיות הרגילות, ונמחקים כשסוגרים את הכרטיסייה הפרטית האחרונה או כשהאפליקציה ננעלת. הורדות שנשמרות כפרטיות מוצפנות ונמחקות באותו זמן; סימניות שמוסיפים נשמרות.\n\nכרטיסיות פרטיות מסתירות את הגלישה בטלפון הזה. אתרים, הרשת שלך וספק האינטרנט עדיין יכולים לראות את הביקורים שלך.';

  @override
  String get startBlurb =>
      'מעקב ופרסומות נחסמים בכל אתר. הסימניות וההיסטוריה שלך מוצפנות מקצה לקצה בחשבון Zero-Trust שלך: רק המכשירים שלך יכולים לקרוא אותן.';

  @override
  String get shortcuts => 'קיצורי דרך';

  @override
  String get mostVisited => 'הנצפים ביותר';

  @override
  String get addShortcut => 'הוספת קיצור דרך';

  @override
  String get editShortcut => 'עריכת קיצור הדרך';

  @override
  String get editShortcuts => 'עריכת קיצורי הדרך';

  @override
  String get add => 'הוספה';

  @override
  String get pin => 'הצמדה';

  @override
  String get unpin => 'ביטול ההצמדה';

  @override
  String get dontShowHere => 'לא להציג כאן';

  @override
  String get shortcutInvalid => 'יש להקליד כתובת אתר, למשל example.com';

  @override
  String get shortcutsEmpty =>
      'הצמידו את האתרים שאתם פותחים הכי הרבה. בכל דף, פותחים את התפריט ומקישים על \"הצמדה לדף הפתיחה\", או מוסיפים כאן.';

  @override
  String get dragToReorder => 'לוחצים לחיצה ארוכה וגוררים כדי לשנות את הסדר';

  @override
  String blockedThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'השבוע נחסמו $count רכיבי מעקב ופרסומות',
      one: 'השבוע נחסם רכיב מעקב או פרסומת אחד',
    );
    return '$_temp0';
  }

  @override
  String get defaultBrowser => 'דפדפן ברירת המחדל';

  @override
  String get defaultBrowserOn => 'קישורים מאפליקציות אחרות נפתחים ב-ZT Browser';

  @override
  String get defaultBrowserOff =>
      'הקישו כדי שקישורים מאפליקציות אחרות ייפתחו ב-ZT Browser';

  @override
  String get searchEngine => 'מנוע חיפוש';

  @override
  String get privacy => 'פרטיות';

  @override
  String get blockTrackers => 'חסימת מעקב ופרסומות';

  @override
  String blockTrackersCount(String count) {
    return '$count שרתי מעקב ופרסום מוכרים, מתוך EasyList ו-EasyPrivacy';
  }

  @override
  String get blockTrackersNoCount =>
      'שרתי מעקב ופרסום מוכרים, מתוך EasyList ו-EasyPrivacy';

  @override
  String get hideBanners => 'הסתרת חלונות Cookie ותיבות פרסום';

  @override
  String get hideBannersSub =>
      'מסתיר חלונות \"אישור קובצי Cookie\" (בלי לאשר דבר) ואת הרווחים הריקים שפרסומות חסומות משאירות. EasyList Cookie List.';

  @override
  String get stripTracking => 'הסרת מעקב מקישורים';

  @override
  String get stripTrackingSub =>
      'מסיר תגים כמו utm_source ו-fbclid כשפותחים, מעתיקים או משתפים קישור, ומדלג על עותקי AMP של Google ועל דפים שרק מדווחים על הלחיצה שלך לפני שהם מעבירים אותך הלאה.';

  @override
  String get fingerprinting => 'הגנה מפני טביעת אצבע דיגיטלית';

  @override
  String get fingerprintingSub =>
      'מוסיף רעש למידע שאתרים קוראים כדי לזהות את הטלפון שלך (קנבס, שמע, שבב גרפי, זיכרון), שונה בכל אתר ובכל פתיחה של האפליקציה.';

  @override
  String get httpsOnly => 'HTTPS בלבד';

  @override
  String get httpsOnlySub =>
      'פתיחת אתרים בחיבור מאובטח, ושאלה לפני טעינת אתר שפועל רק בלי הצפנה';

  @override
  String get blocklistUpdates => 'עדכוני רשימת החסימה';

  @override
  String get blocklistUpdatesSub =>
      'מורדת פעם בשבוע מהגרסאות של ZT Browser ב-GitHub ונבדקת מול החתימה שלה. הקישו כדי לבדוק עכשיו.';

  @override
  String blocklistUpdatesSubDated(String date) {
    return 'מורדת פעם בשבוע מהגרסאות של ZT Browser ב-GitHub ונבדקת מול החתימה שלה. הרשימה מתאריך $date. הקישו כדי לבדוק עכשיו.';
  }

  @override
  String get sitePermissions => 'הרשאות אתרים';

  @override
  String get sitePermissionsNone =>
      'אתרים שואלים לפני שימוש במצלמה, במיקרופון או במיקום';

  @override
  String sitePermissionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count אתרים עם תשובה שמורה',
      one: 'אתר אחד עם תשובה שמורה',
    );
    return '$_temp0';
  }

  @override
  String get sitesWithoutProtection => 'אתרים בלי הגנה';

  @override
  String get sitesWithoutProtectionExplain =>
      'מעקב ופרסומות לא נחסמים באתרים האלה.';

  @override
  String get protect => 'הפעלת הגנה';

  @override
  String get javascriptOff => 'JavaScript כבוי';

  @override
  String get javascriptOffExplain => 'JavaScript לא פועל באתרים האלה.';

  @override
  String get turnOn => 'הפעלה';

  @override
  String get passwordManager => 'מנהל סיסמאות';

  @override
  String get autofillUnsupported => 'הטלפון הזה לא תומך במילוי אוטומטי';

  @override
  String autofillActive(String name) {
    return '$name ממלא סיסמאות ב-ZT Browser, גם בכרטיסיות פרטיות. ZT Browser אף פעם לא שומר סיסמאות.';
  }

  @override
  String get autofillPick =>
      'בחרו מנהל סיסמאות (Bitwarden, Proton Pass, 1Password...) בהגדרות Android כדי למלא טופסי כניסה. ZT Browser לא שומר סיסמאות בעצמו.';

  @override
  String get pagesSection => 'דפים';

  @override
  String get textSize => 'גודל הטקסט';

  @override
  String get darkPages => 'דפים כהים';

  @override
  String get darkPagesSub =>
      'כשהטלפון במצב כהה, להכהות אתרים שאין להם עיצוב כהה משלהם';

  @override
  String get tabsAndHistory => 'כרטיסיות והיסטוריה';

  @override
  String get closeUnusedTabs => 'סגירת כרטיסיות שלא בשימוש';

  @override
  String get keepHistory => 'שמירת היסטוריה';

  @override
  String get clearCookies => 'ניקוי קובצי Cookie ונתוני אתרים';

  @override
  String get clearCookiesSub => 'מנתק אותך מאתרים בטלפון הזה';

  @override
  String get alwaysOn => 'תמיד פעיל';

  @override
  String get alwaysOnSub =>
      'קובצי Cookie של צד שלישי חסומים. נשלח אות Global Privacy Control, שמורה לאתרים לא למכור ולא לשתף את המידע שלך. מצלמה, מיקרופון ומיקום רק אחרי אישור שלך לאתר. מנוע הגלישה לא שולח נתוני שימוש.';

  @override
  String get credits => 'קרדיטים לקוד פתוח';

  @override
  String get creditsSub =>
      'EasyList, EasyPrivacy ו-EasyList Cookie List מאת The EasyList authors (easylist.to), בשימוש לפי רישיון CC BY-SA 3.0. תצוגת קריאה: Mozilla Readability (Apache 2.0). סורק QR: ZXing (Apache 2.0).';

  @override
  String get keepHistoryExplain =>
      'דפים ישנים יותר נמחקים מההיסטוריה בכל המכשירים שלך.';

  @override
  String get closeTabsExplain =>
      'כרטיסיות שלא נפתחו במשך הזמן הזה נסגרות מעצמן. כרטיסיות פרטיות נסגרות תמיד כשהאפליקציה ננעלת.';

  @override
  String get checkingBlocklist => 'בודק אם יש רשימת חסימה חדשה…';

  @override
  String get blocklistUpdated => 'רשימת החסימה עודכנה';

  @override
  String get blocklistUpToDate => 'רשימת החסימה מעודכנת';

  @override
  String get blocklistFailed => 'לא ניתן לבדוק עכשיו. נסו שוב מאוחר יותר.';

  @override
  String get clearCookiesTitle => 'לנקות קובצי Cookie ונתוני אתרים?';

  @override
  String get clearCookiesBody =>
      'החיבור שלך לאתרים בטלפון הזה ינותק. הסימניות וההיסטוריה נשארות.';

  @override
  String get cookiesCleared => 'קובצי Cookie ונתוני אתרים נוקו';

  @override
  String get historyNone => 'לא לשמור היסטוריה';

  @override
  String get forever => 'לתמיד';

  @override
  String get oneWeek => 'שבוע';

  @override
  String get oneMonth => 'חודש';

  @override
  String get threeMonths => '3 חודשים';

  @override
  String get oneYear => 'שנה';

  @override
  String nDays(int count) {
    return '$count ימים';
  }

  @override
  String get never => 'אף פעם';

  @override
  String get afterDay => 'אחרי יום';

  @override
  String get afterWeek => 'אחרי שבוע';

  @override
  String get afterTwoWeeks => 'אחרי שבועיים';

  @override
  String get afterMonth => 'אחרי חודש';

  @override
  String afterDays(int count) {
    return 'אחרי $count ימים';
  }

  @override
  String get searchSuggestions => 'הצעות חיפוש';

  @override
  String get searchSuggestionsOff =>
      'כבוי: שום דבר שמקלידים לא נשלח לשום מקום עד שמחפשים.';

  @override
  String searchSuggestionsOn(String engine) {
    return 'מה שמקלידים בשורת הכתובת נשלח אל $engine תוך כדי הקלדה. אף פעם לא כתובות, ואף פעם לא בכרטיסיות פרטיות.';
  }

  @override
  String searchSuggestionsNone(String engine) {
    return '$engine לא מציע הצעות חיפוש.';
  }

  @override
  String get searchSuggestionsAskTitle => 'להפעיל הצעות חיפוש?';

  @override
  String searchSuggestionsAskBody(String engine) {
    return 'תוך כדי הקלדה בשורת הכתובת, האותיות נשלחות אל $engine כדי שיציע חיפושים. כך הוא יודע מה הקלדת גם אם לא חיפשת את זה בסוף. כתובות וכרטיסיות פרטיות לא נשלחות אף פעם.';
  }

  @override
  String get addSearchEngine => 'הוספת מנוע חיפוש';

  @override
  String get engineAddress => 'כתובת החיפוש, עם %s במקום מילות החיפוש';

  @override
  String get engineInvalid => 'יש להקליד שם וכתובת אתר שמכילה %s';

  @override
  String removeEngine(String name) {
    return 'הסרת $name';
  }

  @override
  String get startPageSection => 'דף הפתיחה';

  @override
  String get showMostVisited => 'הצגת האתרים הנצפים ביותר';

  @override
  String get showMostVisitedSub => 'מתוך ההיסטוריה שלך, בדף הפתיחה';

  @override
  String get privacyReportSub =>
      'סופר את רכיבי המעקב והפרסומות שנחסמו בכל אתר. נשמר כמו ההיסטוריה שלך: מוצפן מקצה לקצה בחשבון שלך.';

  @override
  String reportWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count רכיבי מעקב ופרסומות נחסמו ב-7 הימים האחרונים',
      one: 'רכיב מעקב או פרסומת אחד נחסם ב-7 הימים האחרונים',
      zero: 'לא נחסם דבר ב-7 הימים האחרונים',
    );
    return '$_temp0';
  }

  @override
  String reportMonth(int days, int count) {
    return '$days הימים האחרונים: $count';
  }

  @override
  String get reportTopSites => 'האתרים שבהם נחסם הכי הרבה השבוע';

  @override
  String get reportEmpty => 'עדיין לא נספר דבר. גלשו קצת וחזרו לכאן.';

  @override
  String get reportOff => 'דוח הפרטיות כבוי. המעקב עדיין נחסם, רק לא נספר.';

  @override
  String get reportClear => 'ניקוי הדוח';

  @override
  String get reportCleared => 'דוח הפרטיות נוקה';

  @override
  String get reportNote =>
      'נספר במכשירים שלך ונשמר מוצפן מקצה לקצה בחשבון שלך, כמו ההיסטוריה. כרטיסיות פרטיות מוסיפות לסך הכול בלי שם האתר.';

  @override
  String get reportNoSites => 'שמות אתרים לא נשמרים כשההיסטוריה כבויה.';

  @override
  String reportCountOnSite(int count) {
    return '$count נחסמו';
  }

  @override
  String get newGroup => 'קבוצה חדשה';

  @override
  String get removeFromGroup => 'הסרה מהקבוצה';

  @override
  String get groupName => 'שם הקבוצה';

  @override
  String get newTabInGroup => 'כרטיסייה חדשה בקבוצה הזאת';

  @override
  String get renameGroup => 'שינוי שם הקבוצה';

  @override
  String get ungroupTabs => 'פירוק הקבוצה';

  @override
  String closeNTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'סגירת $count כרטיסיות',
      one: 'סגירת כרטיסייה אחת',
    );
    return '$_temp0';
  }

  @override
  String get searchTabs => 'חיפוש בכרטיסיות';

  @override
  String get stopSearching => 'סיום החיפוש';

  @override
  String get closeAllPrivateTabs => 'סגירת כל הכרטיסיות הפרטיות';

  @override
  String get closeAllTabs => 'סגירת כל הכרטיסיות';

  @override
  String tabsCount(int count) {
    return 'כרטיסיות ($count)';
  }

  @override
  String privateCount(int count) {
    return 'פרטיות ($count)';
  }

  @override
  String get otherDevices => 'מכשירים אחרים';

  @override
  String get noOpenTabs => 'אין כרטיסיות פתוחות';

  @override
  String get privateTabsExplain =>
      'כרטיסיות פרטיות לא שומרות היסטוריה, וקובצי ה-Cookie שלהן נמחקים כשהאחרונה נסגרת או כשהאפליקציה ננעלת.';

  @override
  String get noTabsMatch => 'אין כרטיסיות מתאימות.';

  @override
  String get notInGroup => 'לא בקבוצה';

  @override
  String nTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count כרטיסיות',
      one: 'כרטיסייה אחת',
    );
    return '$_temp0';
  }

  @override
  String get groupOptions => 'אפשרויות הקבוצה';

  @override
  String get closeTab => 'סגירת הכרטיסייה';

  @override
  String get otherDevicesEmpty =>
      'כרטיסיות שפתוחות ב-ZT Browser במכשירים האחרים שלך מוצגות כאן, מוצפנות מקצה לקצה. כרטיסיות פרטיות לא משותפות אף פעם.';

  @override
  String get editBookmark => 'עריכת הסימנייה';

  @override
  String get importBookmarks => 'ייבוא סימניות';

  @override
  String get importExplain =>
      'בחרו את קובץ הסימניות שייצאתם מהדפדפן האחר:\n\n• Chrome או Edge: סימניות > מנהל הסימניות > ⋮ > ייצוא סימניות (במחשב).\n• Firefox: סימניות > ניהול סימניות > ייבוא וגיבוי > ייצוא סימניות ל-HTML.\n\nהקובץ נשאר בטלפון הזה; הסימניות מוצפנות מקצה לקצה בחשבון שלך.';

  @override
  String get pickFile => 'בחירת קובץ';

  @override
  String get noBookmarksInFile => 'לא נמצאו סימניות בקובץ הזה';

  @override
  String allAlreadySaved(int count) {
    return 'כל $count הסימניות כבר היו שמורות';
  }

  @override
  String importedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'יובאו $count סימניות',
      one: 'יובאה סימנייה אחת',
    );
    return '$_temp0';
  }

  @override
  String get searchBookmarks => 'חיפוש בסימניות';

  @override
  String get noBookmarksYet =>
      'עדיין אין סימניות. מקישים על הכוכב בתפריט כדי לשמור דף. הסימניות מוצפנות מקצה לקצה וזמינות בכל המכשירים שלך.';

  @override
  String get noBookmarksMatch => 'אין סימניות מתאימות.';

  @override
  String daysAgo(int count) {
    return 'לפני $count ימים';
  }

  @override
  String get clearHistory => 'ניקוי היסטוריה';

  @override
  String get historyCleared => 'ההיסטוריה נוקתה בכל המכשירים שלך';

  @override
  String get searchHistory => 'חיפוש בהיסטוריה';

  @override
  String get historyOff =>
      'ההיסטוריה כבויה. אפשר להפעיל אותה בהגדרות, תחת שמירת היסטוריה.';

  @override
  String get historyEmpty =>
      'דפים שביקרת בהם מוצגים כאן, מוצפנים מקצה לקצה. כרטיסיות פרטיות לא נשמרות אף פעם.';

  @override
  String get nothingMatches => 'אין תוצאות מתאימות.';

  @override
  String sizeBytes(int count) {
    return '$count בייטים';
  }

  @override
  String get fileFallbackName => 'קובץ';

  @override
  String get noAppOpens => 'אין בטלפון הזה אפליקציה שפותחת קובץ מהסוג הזה';

  @override
  String get showInFiles => 'הצגה בקבצים';

  @override
  String get fileGone => 'הקובץ הזה כבר לא נמצא בטלפון';

  @override
  String get cantOpenFile => 'אי אפשר לפתוח את הקובץ הזה';

  @override
  String get cancelDownloadTitle => 'לבטל את ההורדה?';

  @override
  String get deleteFileTitle => 'למחוק את הקובץ?';

  @override
  String stopsDownloading(String name) {
    return 'ההורדה של $name תיפסק.';
  }

  @override
  String deletedFromPhone(String name) {
    return '$name יימחק מהטלפון הזה.';
  }

  @override
  String get keep => 'להשאיר';

  @override
  String get cancelDownload => 'ביטול ההורדה';

  @override
  String get downloadsEmpty =>
      'קבצים שמורידים מוצגים כאן. הם נשמרים בתיקיית ההורדות של הטלפון. קבצים מכרטיסיות פרטיות יכולים להישאר במקום זה מוצפנים באפליקציה, עד שסוגרים את הכרטיסיות הפרטיות.';

  @override
  String progressOf(String done, String total) {
    return '$done מתוך $total';
  }

  @override
  String get downloadingEllipsis => 'מוריד…';

  @override
  String get waitingConnection => 'ממתין לחיבור';

  @override
  String get couldntDownload => 'ההורדה נכשלה';

  @override
  String get cantShare => 'אי אפשר לשתף את הקובץ הזה';

  @override
  String get waitingToStart => 'ממתין להתחלה';

  @override
  String pausedAt(String progress) {
    return 'מושהה · $progress';
  }

  @override
  String get pauseDownload => 'השהיה';

  @override
  String get resumeDownload => 'המשך';

  @override
  String get downloadFailedSpace => 'אין מספיק מקום בטלפון';

  @override
  String get downloadFailedRefused => 'האתר סירב להורדה';

  @override
  String get downloadFailedGone => 'הדף נסגר לפני שהקובץ נשמר';

  @override
  String get privateDownloads => 'הורדות פרטיות';

  @override
  String get privateDownloadsSub =>
      'מוצפנות באפליקציה ונמחקות כשסוגרים את הכרטיסיות הפרטיות. כדי לשמור קובץ, בוחרים \"שמירה בטלפון\".';

  @override
  String get privateDownload => 'הורדה פרטית';

  @override
  String get finishedDownloads => 'הורדות שהסתיימו';

  @override
  String get downloadComplete => 'ההורדה הסתיימה';

  @override
  String downloadingFiles(String count) {
    return 'מוריד $count קבצים';
  }

  @override
  String downloadingPrivately(String name) {
    return '$name יורד באופן פרטי';
  }

  @override
  String savedPrivately(String name) {
    return '$name מוכן בהורדות הפרטיות';
  }

  @override
  String get saveFileTitle => 'לשמור את הקובץ?';

  @override
  String get saveFilePrivateTitle => 'לשמור את הקובץ מהכרטיסייה הפרטית?';

  @override
  String get fileName => 'שם הקובץ';

  @override
  String get sizeUnknown => 'גודל לא ידוע';

  @override
  String fromSite(String site) {
    return 'מ-$site';
  }

  @override
  String get downloadWarnApp =>
      'זו אפליקציית Android. אפליקציות מאתרים יכולות להשתלט על הטלפון; כדאי להתקין אפליקציות רק ממקורות שסומכים עליהם.';

  @override
  String get downloadWarnProgram =>
      'זו תוכנה או סקריפט שרצים במחשב. כדאי לפתוח אותם רק אם סומכים על האתר שממנו הם הגיעו.';

  @override
  String get downloadWarnDisguised =>
      'שם הקובץ מסתיר מה הוא באמת. קבצים שמתחפשים למסמכים או לתמונות הם תרגיל נפוץ.';

  @override
  String get downloadWarnInsecure =>
      'הקובץ מגיע בחיבור לא מוצפן, כך שמישהו ברשת יכול היה להחליף אותו.';

  @override
  String get keepPrivate => 'שמירה כפרטי';

  @override
  String get keepPrivateSub =>
      'מוצפן באפליקציה, נמחק כשסוגרים את הכרטיסיות הפרטיות';

  @override
  String get saveToPhone => 'שמירה בטלפון';

  @override
  String get saveToPhoneSub => 'בתיקיית ההורדות של הטלפון, ונשאר שם';

  @override
  String get openWhenDone => 'פתיחה בסיום';

  @override
  String get saveAnyway => 'לשמור בכל זאת';

  @override
  String get askBeforeDownload => 'שאלה לפני הורדה';

  @override
  String get askBeforeDownloadSub =>
      'הצגת השם, הגודל והמיקום לפני שמירת קובץ. על קבצים מסוכנים תמיד נשאל.';

  @override
  String get readingListError => 'לא ניתן היה לטעון את רשימת הקריאה.';

  @override
  String get readingListEmpty =>
      'שומרים דפים מהתפריט עם \"הוספה לרשימת הקריאה\". מאמרים נשמרים לקריאה בלי חיבור, מוצפנים מקצה לקצה בחשבון שלך.';

  @override
  String get savedOffline => 'שמור לקריאה בלי חיבור';

  @override
  String get openSavedCopy => 'פתיחת העותק השמור';

  @override
  String get markUnread => 'סימון כלא נקרא';

  @override
  String get markRead => 'סימון כנקרא';

  @override
  String get savedCopy => 'עותק שמור';

  @override
  String get permCamera => 'מצלמה';

  @override
  String get permMicrophone => 'מיקרופון';

  @override
  String get permLocation => 'מיקום';

  @override
  String permOnHost(String kind, String host) {
    return '$kind באתר $host';
  }

  @override
  String get askNextTime => 'לשאול בפעם הבאה';

  @override
  String get sitePermsEmpty =>
      'כשאתר מבקש את המצלמה, המיקרופון או המיקום שלך, ZT Browser שואל אותך קודם. תשובות שבחרת לזכור מוצגות כאן.';

  @override
  String permAllowedChip(String kind) {
    return '$kind: מאושר';
  }

  @override
  String permBlockedChip(String kind) {
    return '$kind: חסום';
  }

  @override
  String get forget => 'שכחה';

  @override
  String get allowed => 'מאושר';

  @override
  String get blocked => 'חסום';

  @override
  String get connectionSecure => 'החיבור מאובטח';

  @override
  String get connectionNotSecure => 'החיבור לא מאובטח';

  @override
  String get connectionSecureSub => 'מה שנשלח ומוצג באתר הזה מוצפן בדרך.';

  @override
  String get connectionNotSecureSub =>
      'אחרים ברשת שלך יכולים לראות ולשנות את הדף הזה. אין להזין כאן סיסמאות או מספרי כרטיס.';

  @override
  String blockedOnPage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נחסמו $count רכיבי מעקב ופרסומות',
      one: 'נחסם רכיב מעקב או פרסומת אחד',
    );
    return '$_temp0';
  }

  @override
  String get blockedOnPageSub => 'בדף הזה, לפי EasyList ו-EasyPrivacy.';

  @override
  String protectionOn(String site) {
    return 'הגנה באתר $site';
  }

  @override
  String get protectionSub => 'לכבות רק אם האתר לא עובד. הדף ייטען מחדש.';

  @override
  String get trackerBlockingOff => 'חסימת המעקב כבויה';

  @override
  String get turnOnInSettings => 'אפשר להפעיל אותה בהגדרות.';

  @override
  String javascriptOn(String site) {
    return 'JavaScript באתר $site';
  }

  @override
  String get javascriptSub =>
      'כיבוי הופך אתרים רבים לפשוטים יותר ומקשה לעקוב אחריך, אבל חלקם מפסיקים לעבוד. הדף ייטען מחדש.';

  @override
  String get unlock => 'ביטול נעילה';

  @override
  String get dismiss => 'התעלמות';

  @override
  String get play => 'הפעלה';

  @override
  String get pause => 'השהיה';

  @override
  String get stop => 'עצירה';

  @override
  String get justNow => 'עכשיו';

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'לפני $count שעות',
      one: 'לפני שעה',
    );
    return '$_temp0';
  }

  @override
  String get sendToDevice => 'שליחה למכשירים שלך';

  @override
  String get sendLinkToDevice => 'שליחת הקישור למכשירים שלך';

  @override
  String get sendToDeviceNone =>
      'עדיין אין מכשירים אחרים. אחרי התחברות ל-ZT Browser עם אותו חשבון בטלפון או בטאבלט אחר, הוא יופיע כאן.';

  @override
  String lastActive(String when) {
    return 'פעיל לאחרונה $when';
  }

  @override
  String sentToDevice(String name) {
    return 'נשלח אל $name';
  }

  @override
  String get couldntSend => 'השליחה נכשלה. אפשר לנסות שוב.';

  @override
  String get sentToThisDevice => 'נשלחו למכשיר הזה';

  @override
  String sentFrom(String name) {
    return 'מ-$name';
  }

  @override
  String sentFromSnack(String name, String title) {
    return '$name שלח/ה: $title';
  }

  @override
  String get newFolder => 'תיקייה חדשה';

  @override
  String get folderName => 'שם התיקייה';

  @override
  String get renameFolder => 'שינוי שם התיקייה';

  @override
  String get deleteFolder => 'מחיקת התיקייה';

  @override
  String deleteFolderKeeps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count הסימניות שבה יעברו לרמה העליונה',
      one: 'הסימנייה שבה תעבור לרמה העליונה',
    );
    return '$_temp0';
  }

  @override
  String get topLevel => 'רמה עליונה (בלי תיקייה)';

  @override
  String get folderEmpty => 'התיקייה הזאת ריקה.';

  @override
  String nBookmarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count סימניות',
      one: 'סימנייה אחת',
      zero: 'אין סימניות',
    );
    return '$_temp0';
  }

  @override
  String get folderOptions => 'אפשרויות התיקייה';

  @override
  String get moveToFolder => 'העברה לתיקייה';

  @override
  String get autoClearCookies => 'ניקוי קובצי Cookie כשכרטיסיות נסגרות';

  @override
  String get autoClearCookiesSub =>
      'כשהכרטיסייה האחרונה של אתר נסגרת, קובצי ה-Cookie ונתוני האתר שלו נמחקים, כך שהוא לא יזהה אותך בפעם הבאה. אתרים שבחרת להישאר מחובר/ת אליהם לא נמחקים.';

  @override
  String get keptSignedIn => 'נשארים מחוברים';

  @override
  String get keptSignedInExplain =>
      'האתרים האלה שומרים את קובצי ה-Cookie שלהם כשהכרטיסיות שלהם נסגרות.';

  @override
  String keepSignedInOn(String site) {
    return 'להישאר מחובר/ת ל-$site';
  }

  @override
  String get keepSignedInSub =>
      'קובצי ה-Cookie שלו נשמרים כשהכרטיסיות שלו נסגרות.';

  @override
  String get saveToZtNotes => 'שמירה ב-ZT Notes';

  @override
  String get saveToZtNotesSub => 'הטקסט המסומן, או הקישור לדף';

  @override
  String get readLaterInZtTasks => 'לקריאה מאוחר יותר ב-ZT Tasks';

  @override
  String get callWithZtPhone => 'חיוג עם ZT Phone';

  @override
  String get saveToZtContacts => 'שמירה ב-ZT Contacts';

  @override
  String get openWithOtherApp => 'פתיחה באפליקציה אחרת';

  @override
  String get copyNumber => 'העתקת המספר';

  @override
  String get appCouldntOpen => 'האפליקציה לא הצליחה לפתוח את זה.';

  @override
  String get backgroundPlay => 'המשך ניגון ברקע';

  @override
  String get backgroundPlaySub =>
      'אודיו ווידאו ממשיכים להתנגן כשיוצאים מהאפליקציה, עם הפעלה והשהיה בהתראה. סרטון במסך מלא מוקטן לחלון קטן.';

  @override
  String get mediaChannel => 'ניגון מדיה';

  @override
  String get readAloud => 'הקראה';

  @override
  String get stopReadingAloud => 'עצירת ההקראה';

  @override
  String get readingAloud => 'בהקראה';

  @override
  String readAloudProgress(int part, int count) {
    return 'בהקראה · $part מתוך $count';
  }

  @override
  String get readAloudSpeed => 'מהירות ההקראה';

  @override
  String get readAloudCant => 'אין בדף הזה מאמר להקראה.';

  @override
  String get readAloudNoVoice =>
      'אין קול לא מקוון לשפה של הדף הזה. אפשר להוסיף קול בהגדרות Android > המרת טקסט לדיבור, כדי שהטקסט לא ייצא מהטלפון.';

  @override
  String get readAloudFailed => 'ההקראה נעצרה.';

  @override
  String get privateTabsSection => 'כרטיסיות פרטיות';

  @override
  String get privateNoScreenshots => 'חסימת צילומי מסך';

  @override
  String get privateNoScreenshotsSub =>
      'אין צילומי מסך או הקלטת מסך כשכרטיסייה פרטית מוצגת.';

  @override
  String get privateHideRecents => 'הסתרה מהאפליקציות האחרונות';

  @override
  String get privateHideRecentsSub =>
      'מסך האפליקציות האחרונות מציג תצוגה ריקה כשכרטיסיות פרטיות פתוחות.';

  @override
  String get privateLock => 'נעילת כרטיסיות פרטיות';

  @override
  String get privateLockSub =>
      'אחרי יציאה מהאפליקציה, צריך שוב טביעת אצבע, פנים או נעילת מסך כדי לראות כרטיסיות פרטיות.';

  @override
  String get privateLockUnavailable =>
      'כדי להשתמש בזה צריך להגדיר נעילת מסך בטלפון.';

  @override
  String get privateLocked => 'הכרטיסיות הפרטיות נעולות.';

  @override
  String get privateDownloadsLocked =>
      'נעולות יחד עם הכרטיסיות הפרטיות. יש לבטל את הנעילה כדי לראות אותן.';

  @override
  String get privateUnlockReason => 'ביטול הנעילה של הכרטיסיות הפרטיות';

  @override
  String get blockRules => 'כללי החסימה שלך';

  @override
  String get blockRulesSub => 'חסימה או התרה של אתר בעצמך, הוספת רשימות סינון';

  @override
  String blockRulesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count כללים ורשימות',
      one: 'כלל או רשימה אחת',
    );
    return '$_temp0';
  }

  @override
  String get blockRulesExplain =>
      'הכללים שלך חלים בכל אתר שבו ההגנה פועלת, ומסונכרנים למכשירים האחרים שלך בהצפנה מקצה לקצה.';

  @override
  String get alwaysBlock => 'תמיד לחסום';

  @override
  String get neverBlock => 'אף פעם לא לחסום';

  @override
  String get addHostToBlock => 'חסימת אתר או שרת';

  @override
  String get addHostToAllow => 'התרת אתר או שרת';

  @override
  String get blockHostExplain =>
      'בקשות אליו, ולכל כתובת שתחתיו, ייחסמו בכל האתרים.';

  @override
  String get allowHostExplain =>
      'לא ייחסם אף פעם, גם אם הוא ברשימה. שימושי כשרשימה שוברת אתר שצריך.';

  @override
  String get notAHost => 'יש להקליד כתובת כמו ads.example.com';

  @override
  String get extraFilterLists => 'רשימות סינון נוספות';

  @override
  String get extraFilterListsExplain =>
      'קובצי hosts או רשימות דומיינים של AdBlock. כל טלפון מוריד אותן ישירות מהכתובת שלהן פעם בשבוע. הקשה על רשימה מעדכנת אותה מיד.';

  @override
  String get addFilterList => 'הוספת רשימת סינון';

  @override
  String get addFilterListExplain =>
      'הכתובת של קובץ hosts או רשימת AdBlock (https). בעל הרשימה רואה רק שהטלפון שלך הוריד אותה.';

  @override
  String get filterListNeedsHttps => 'יש להקליד כתובת https://';

  @override
  String filterListAdded(String count) {
    return 'הרשימה נוספה: $count שרתים חסומים';
  }

  @override
  String filterListUpdated(String count) {
    return 'עודכן: $count שרתים';
  }

  @override
  String get filterListFailed => 'לא ניתן היה להוריד את הרשימה';

  @override
  String get filterListNotYet => 'עוד לא הורדה';

  @override
  String filterListStatus(String count, String date) {
    return '$count שרתים · $date';
  }

  @override
  String get encryptedDns => 'DNS מוצפן';

  @override
  String get encryptedDnsOn => 'DNS מוצפן פועל';

  @override
  String get encryptedDnsOff => 'DNS מוצפן כבוי';

  @override
  String encryptedDnsServer(String server) {
    return 'פועל, דרך $server';
  }

  @override
  String get encryptedDnsAutomatic => 'פועל, דרך ה-DNS של הרשת';

  @override
  String get encryptedDnsOffSub => 'הרשת שלך יכולה לראות לאילו אתרים פנית.';

  @override
  String get encryptedDnsExplain =>
      'לפני פתיחת אתר, הטלפון מחפש את הכתובת שלו (DNS). בלי הצפנה, רשת ה-Wi-Fi או הסלולר רואה כל אתר שביקרת בו, גם עם HTTPS. ה-DNS הפרטי של Android מצפין את החיפושים האלה לכל האפליקציות, כולל ZT Browser.';

  @override
  String get encryptedDnsSteps =>
      'כדי להפעיל: הגדרות Android > רשת ואינטרנט > DNS פרטי > שם המארח של ספק ה-DNS הפרטי, ואז להדביק אחד מאלה:';

  @override
  String dnsBlocksAds(String name) {
    return '$name, חוסם גם פרסומות ומעקב';
  }

  @override
  String dnsBlocksMalware(String name) {
    return '$name, חוסם גם אתרים זדוניים';
  }

  @override
  String get copyHostname => 'העתקת שם המארח';

  @override
  String get openNetworkSettings => 'פתיחת הגדרות הרשת';

  @override
  String get encryptedDnsVpnNote =>
      'ZT VPN, אם יגיע, יוסיף DNS מוצפן לכל אפליקציה. עד אז, DNS פרטי הוא האפשרות הבטוחה ביותר ולא דורש אפליקציה נוספת.';

  @override
  String get translate => 'תרגום';

  @override
  String get translatePage => 'תרגום הדף';

  @override
  String get translatePageSub => 'בטלפון שלך; הטקסט לא יוצא ממנו';

  @override
  String get showOriginal => 'הצגת המקור';

  @override
  String get translateFrom => 'משפה';

  @override
  String get translateTo => 'לשפה';

  @override
  String get translatePickLanguage =>
      'לא ניתן היה לזהות את שפת הדף. אפשר לבחור אותה כאן.';

  @override
  String get translateSameLanguage => 'יש לבחור שתי שפות שונות.';

  @override
  String get translateNoModel => 'עדיין אין תרגום בין השפות האלה.';

  @override
  String get translateOnDevice =>
      'התרגום נעשה בטלפון שלך עם מנוע התרגום של Firefox. הטקסט של הדף לא נשלח לשום מקום.';

  @override
  String translateDownloadExplain(String size) {
    return 'בפעם הראשונה, קובצי השפה ($size MB) יורדים מהגרסאות של ZT Browser ב-GitHub (המודלים של Firefox מבית Mozilla). אחר כך התרגום עובד בלי אינטרנט. הטקסט של הדף לא נשלח לשום מקום.';
  }

  @override
  String translateDownloadAndTranslate(String size) {
    return 'הורדת $size MB ותרגום';
  }

  @override
  String get translateDownloadFailed =>
      'לא ניתן היה להוריד את קובצי השפה. כדאי לבדוק את החיבור ולנסות שוב.';

  @override
  String get translateListFailed =>
      'לא ניתן היה לקבל את רשימת השפות. כדאי לבדוק את החיבור.';

  @override
  String get tryAgain => 'ניסיון חוזר';

  @override
  String get translateNeedsJs =>
      'תרגום דורש JavaScript פעיל באתר הזה (הגדרות האתר).';

  @override
  String get translateFailed => 'התרגום נעצר. מוצג המקור.';

  @override
  String translatingFrom(String language) {
    return 'מתרגם מהשפה $language…';
  }

  @override
  String translatedFrom(String language) {
    return 'תורגם מהשפה $language';
  }

  @override
  String get translationLanguages => 'שפות לתרגום';

  @override
  String get translationLanguagesSub => 'הורדו לתרגום בטלפון שלך';

  @override
  String get translationExplain =>
      'ZT Browser מתרגם דפים בטלפון שלך, עם מנוע התרגום של Firefox. כל שפה יורדת פעם אחת, מהגרסאות של ZT Browser ב-GitHub. הטקסט של הדפים שמתרגמים לא נשלח לשום מקום.';

  @override
  String get translationNoneYet =>
      'עדיין אין שפות. הן יורדות בפעם הראשונה שמתרגמים דף.';

  @override
  String translationModelSize(String size) {
    return '$size MB בטלפון';
  }

  @override
  String get translationCredit =>
      'מנוע התרגום: Bergamot (Firefox Translations). מודלי השפה: Mozilla. שניהם ברישיון Mozilla Public License 2.0.';

  @override
  String qrFor(String url) {
    return 'קוד QR עבור $url';
  }

  @override
  String get shareLink => 'שיתוף הקישור';

  @override
  String get scripts => 'סקריפטים';

  @override
  String get scriptsSub => 'סקריפטים משלך שמשנים את המראה וההתנהגות של אתרים';

  @override
  String scriptsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count סקריפטים',
      one: 'סקריפט אחד',
      zero: 'אין עדיין סקריפטים',
    );
    return '$_temp0';
  }

  @override
  String get scriptsExplain =>
      'סקריפטים בפורמט של Tampermonkey ו-Greasemonkey משנים דפים באתרים שהם מציינים: ערכות כהות, הסתרת עומס, כפתורים נוספים. הם מסונכרנים בהצפנה מקצה לקצה למכשירים האחרים שלך. כדאי להוסיף רק סקריפטים שסומכים עליהם: סקריפט יכול לקרוא כל מה שיש באתרים שהוא פועל בהם, כולל מה שמקלידים.';

  @override
  String get addScript => 'הוספת סקריפט';

  @override
  String get addScriptFromLink => 'מקישור';

  @override
  String get addScriptFromFile => 'מקובץ';

  @override
  String get addScriptPaste => 'כתיבה או הדבקה';

  @override
  String get findScripts => 'חיפוש סקריפטים ב-Greasy Fork';

  @override
  String get scriptLinkHint => 'כתובת של קובץ ‎.user.js';

  @override
  String get scriptLinkInvalid => 'זו לא כתובת אינטרנט';

  @override
  String get scriptLoading => 'הסקריפט נטען…';

  @override
  String get scriptNotAScript =>
      'זה לא סקריפט משתמש: חסר בלוק ‎==UserScript==‎ עם ‎@name.';

  @override
  String get scriptDownloadFailed =>
      'לא הצלחנו לטעון את הסקריפט. כדאי לבדוק את הכתובת ואת החיבור.';

  @override
  String scriptDependencyFailed(String url) {
    return 'לא הצלחנו לטעון קובץ שהסקריפט צריך: $url';
  }

  @override
  String get scriptTooLarge =>
      'הסקריפט גדול מדי לסנכרון (יותר מ-700KB עם הקבצים שלו).';

  @override
  String get scriptUnreadable => 'סקריפט לא קריא';

  @override
  String get reviewScript => 'בדיקת הסקריפט';

  @override
  String get installScript => 'התקנה';

  @override
  String get updateScript => 'עדכון';

  @override
  String get scriptWarning =>
      'הסקריפט הזה יכול לקרוא ולשנות כל מה שיש באתרים שלמטה, כולל סיסמאות שמקלידים. כדאי להתקין אותו רק אם סומכים על המקור שלו.';

  @override
  String get scriptRunsOn => 'פועל באתרים';

  @override
  String get scriptAllSites => 'כל אתר שנכנסים אליו';

  @override
  String get scriptEverywhere => 'פועל בכל האתרים';

  @override
  String scriptSitesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'פועל ב-$count אתרים',
      one: 'פועל באתר אחד',
    );
    return '$_temp0';
  }

  @override
  String get scriptSendsTo => 'יכול לשלוח נתונים אל';

  @override
  String get scriptSendsAnywhere => 'כל אתר';

  @override
  String get scriptAlsoCan => 'הוא יכול גם';

  @override
  String get permStorage => 'לשמור נתונים משלו בטלפון הזה';

  @override
  String get permNetwork => 'לשלוח בקשות לאתרים אחרים';

  @override
  String get permTabs => 'לפתוח כרטיסיות חדשות';

  @override
  String get permClipboard => 'להעתיק טקסט ללוח';

  @override
  String get permNotifications => 'להציג הודעות';

  @override
  String get permMenu => 'להוסיף פקודות לתפריט';

  @override
  String get scriptFilesFrom => 'טוען קוד מ';

  @override
  String get scriptUnsupported =>
      'לא זמין ב-ZT Browser (חלקים מהסקריפט עלולים לא לעבוד)';

  @override
  String get scriptContextMenuUnsupported =>
      'עדיין אין תמיכה בסקריפטים שפועלים מתפריט הלחיצה הארוכה';

  @override
  String get scriptSource => 'מקור';

  @override
  String scriptVersion(String version) {
    return 'גרסה $version';
  }

  @override
  String scriptVersionChange(String from, String to) {
    return 'מגרסה $from לגרסה $to';
  }

  @override
  String get scriptNew => 'חדש';

  @override
  String get scriptShowCode => 'הצגת הקוד';

  @override
  String scriptInstalled(String name) {
    return '$name הותקן';
  }

  @override
  String scriptUpdated(String name) {
    return '$name עודכן';
  }

  @override
  String get scriptOn => 'פעיל';

  @override
  String get scriptRunPrivate => 'הפעלה בכרטיסיות פרטיות';

  @override
  String get scriptRunPrivateSub =>
      'כבוי עד שמפעילים אותו. מה שהוא שומר שם לא נשמר.';

  @override
  String get checkForUpdate => 'בדיקת עדכון';

  @override
  String get checkForUpdateSub => 'עדכון אף פעם לא מותקן בלי אישור שלך';

  @override
  String get scriptUpToDate => 'זו הגרסה החדשה ביותר';

  @override
  String get editCode => 'עריכת הקוד';

  @override
  String get newScript => 'סקריפט חדש';

  @override
  String get scriptEditorHint =>
      'אפשר להדביק או לכתוב סקריפט משתמש, שמתחיל ב-‎// ==UserScript==';

  @override
  String deleteScriptQ(String name) {
    return 'למחוק את $name?';
  }

  @override
  String get deleteScriptExplain => 'גם מה שהוא שמר בטלפון הזה יימחק.';

  @override
  String get scriptCommands => 'פקודות של סקריפטים';

  @override
  String scriptNotice(String script, String text) {
    return '$script: $text';
  }

  @override
  String installScriptQ(String host) {
    return 'להתקין את סקריפט המשתמש מ-$host?';
  }

  @override
  String get review => 'בדיקה';

  @override
  String get identity => 'זהות הדפדפן';

  @override
  String get identityExplain =>
      'כל אתר מקבל מידע על הדפדפן והמערכת שלך (ה-\"user agent\"). אפשר לבחור זהות אחרת כדי לקבל את גרסת המחשב של אתר, לפתוח אתר שדוחה את הדפדפן שלך, או לבלוט פחות. כותרת ה-User-Agent, כותרות ה-Client Hints ומה שסקריפטים בדף יכולים לקרוא משתנים יחד, כך שהם תמיד תואמים. אתר שבודק לעומק עדיין יכול לזהות איזה מנוע מציג את הדף.';

  @override
  String get identityDefault => 'ברירת מחדל';

  @override
  String get identityDefaultSub =>
      'Chrome ב-Android, בגרסה האמיתית של הטלפון הזה';

  @override
  String identityOn(String browser, String system) {
    return '$browser ב-$system';
  }

  @override
  String identitySummaryRules(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count אתרים עם זהות משלהם',
      one: 'אתר אחד עם זהות משלו',
    );
    return '$name · $_temp0';
  }

  @override
  String get identityAllSites => 'לכל האתרים';

  @override
  String get identitySites => 'אתרים עם זהות משלהם';

  @override
  String get identitySitesExplain =>
      'אתר ותת-הדומיינים שלו תמיד מקבלים את הזהות שנבחרה עבורו.';

  @override
  String get identityAddSite => 'הוספת אתר';

  @override
  String get identityAddSiteExplain =>
      'יש להקליד את כתובת האתר, ואז לבחור מה ייאמר לו.';

  @override
  String get identityOwn => 'זהויות משלך';

  @override
  String get identityMakeOwn => 'יצירת זהות משלך';

  @override
  String get identityRandom => 'אקראי';

  @override
  String get identityRandomPhone => 'דפדפן אקראי של טלפון';

  @override
  String get identityRandomComputer => 'דפדפן אקראי של מחשב';

  @override
  String get identityRandomAny => 'דפדפן אקראי';

  @override
  String get identityRandomSub => 'אחר לכל אתר, וחדש בכל הפעלה של האפליקציה';

  @override
  String get identityShuffle => 'זהויות אקראיות חדשות עכשיו';

  @override
  String get identityShuffled => 'מעכשיו האתרים מקבלים זהויות אקראיות חדשות';

  @override
  String get identityPhones => 'טלפונים וטאבלטים';

  @override
  String get identityComputers => 'מחשבים';

  @override
  String get identitySeen => 'מה נאמר לאתרים';

  @override
  String identityHintsSame(String brand) {
    return 'גם Client Hints ו-navigator.userAgentData אומרים אותו דבר: $brand.';
  }

  @override
  String get identityHintsNone =>
      'לדפדפן הזה אין Client Hints: הם לא מציינים שום דפדפן, ו-navigator.userAgentData מוסר.';

  @override
  String get identityHintsOld =>
      'מנוע האינטרנט של הטלפון הזה ישן מדי כדי לשנות Client Hints.';

  @override
  String get identitySeenRandom => 'דפדפן אחר לכל אתר.';

  @override
  String get identityThisTab => 'הכרטיסייה הזו';

  @override
  String get identityThisSite => 'האתר הזה';

  @override
  String get identityThisTabSub => 'עד שהכרטיסייה נסגרת';

  @override
  String identityThisSiteSub(String host) {
    return 'בכל פעם ב-$host, בכל כרטיסייה';
  }

  @override
  String get identityAsSettings => 'כמו בהגדרות';

  @override
  String get identityNew => 'זהות חדשה';

  @override
  String get identityEdit => 'עריכת זהות';

  @override
  String get identityUserAgent => 'מחרוזת user agent';

  @override
  String identityUserAgentHelp(String chrome) {
    return '$chrome מייצג את גרסת המנוע של הטלפון הזה, כך שהזהות לא מתיישנת.';
  }

  @override
  String get identityStartFrom => 'להתחיל מדפדפן קיים';

  @override
  String get identityUaEmpty => 'יש להקליד user agent';

  @override
  String get identityUaTooLong => 'ארוך מדי: 512 תווים לכל היותר';

  @override
  String get identityUaNotAscii => 'רק אותיות באנגלית, ספרות וסימני פיסוק';

  @override
  String get identityWorkedOut => 'מה שנגזר ממנה';

  @override
  String get identityBrowserRow => 'דפדפן';

  @override
  String get identitySystemRow => 'מערכת';

  @override
  String get identityUnknown => 'לא מזוהה';

  @override
  String get identityHintsRow => 'רמזי לקוח (Client Hints)';

  @override
  String get identityHintsRowNone => 'אין, כמו בדפדפן האמיתי';

  @override
  String identityDeleteQ(String name) {
    return 'למחוק את $name?';
  }

  @override
  String get identityDeleteExplain =>
      'אתרים וכרטיסיות שמשתמשים בה יחזרו לברירת המחדל.';

  @override
  String get gesturesSection => 'מחוות';

  @override
  String get swipeTabs => 'החלקה למעבר בין כרטיסיות';

  @override
  String get swipeTabsSub =>
      'החליקו את שורת הכתובת או את הסרגל התחתון הצידה לכרטיסייה הבאה, או את הסרגל התחתון למעלה כדי לראות את כל הכרטיסיות';

  @override
  String get pullToRefresh => 'משיכה למטה לטעינה מחדש';

  @override
  String get pullToRefreshSub => 'בראש הדף, משכו למטה כדי לטעון אותו שוב';

  @override
  String get pageBrokenTurnOff => 'הדף לא עובד? כבו את החסימה באתר הזה';

  @override
  String get blockedOnPageTap => 'הקישו כדי לראות מה נחסם';

  @override
  String blockedRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count בקשות',
      one: 'בקשה אחת',
    );
    return '$_temp0';
  }

  @override
  String get allowHost => 'אפשר';

  @override
  String get allowHostSub =>
      '\"אפשר\" מתיר לכתובת הזו להיטען בכל האתרים. אפשר לבטל בהגדרות, כללי החסימה שלך.';

  @override
  String get safeBrowsing => 'אזהרה מפני אתרים מסוכנים';

  @override
  String get safeBrowsingSub =>
      'אתרי פישינג ונוזקות, מרשימה שנבדקת בטלפון שלכם. מתעדכנת מדי יום.';

  @override
  String safeBrowsingSubDated(String date) {
    return 'אתרי פישינג ונוזקות, נבדקים בטלפון שלכם. רשימה מ-$date; הקישו כדי לבדוק אם יש חדשה.';
  }

  @override
  String get checkingSafetyList => 'בודק אם יש רשימה חדשה של אתרים מסוכנים…';

  @override
  String get safetyListUpdated => 'רשימת האתרים המסוכנים עודכנה';

  @override
  String get safetyListUpToDate => 'רשימת האתרים המסוכנים מעודכנת';

  @override
  String get unsafePhishingTitle => 'לפניכם אתר מתחזה';

  @override
  String get unsafePhishingBody =>
      'האתר הזה ידוע בכך שהוא מנסה לגרום לאנשים למסור סיסמאות, מספרי כרטיס או קודים.';

  @override
  String get unsafeMalwareTitle => 'האתר הזה עלול להזיק לטלפון שלכם';

  @override
  String get unsafeMalwareBody =>
      'האתר הזה ידוע בהפצת אפליקציות וקבצים מזיקים.';

  @override
  String get unsafeBack => 'חזרה למקום בטוח';

  @override
  String get unsafeDetails => 'פרטים';

  @override
  String get unsafeDetailsBody =>
      'ZT Browser בדק את הכתובת הזו בטלפון שלכם מול רשימה ציבורית של אתרים מסוכנים. שום דבר לא נשלח. רשימות יכולות לטעות.';

  @override
  String get unsafeProceed => 'לפתוח את האתר בכל זאת (לא בטוח)';

  @override
  String get downloadWarnDangerousSite =>
      'הקובץ מגיע מאתר שידוע בפישינג או בנוזקות.';

  @override
  String get searchDownloads => 'חיפוש בהורדות';

  @override
  String get selectAll => 'בחירת הכול';

  @override
  String get removeFromList => 'הסרה מהרשימה';

  @override
  String selectedCount(int count) {
    return '$count נבחרו';
  }

  @override
  String get clearDownloadList => 'ניקוי הרשימה (הקבצים נשארים)';

  @override
  String get clearDownloadListSub =>
      'רשימת ההורדות שהסתיימו תתנקה. הקבצים נשארים בטלפון, באפליקציית הקבצים. הורדות פרטיות נשארות ברשימה.';

  @override
  String deleteFilesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'למחוק $count קבצים?',
      one: 'למחוק קובץ אחד?',
    );
    return '$_temp0';
  }

  @override
  String get deleteFilesSub => 'הם יימחקו מהטלפון. הורדות שלא הסתיימו יבוטלו.';

  @override
  String get renameFile => 'שינוי שם';

  @override
  String get couldntRename => 'לא ניתן לשנות את שם הקובץ';

  @override
  String get kindImages => 'תמונות';

  @override
  String get kindVideo => 'סרטונים';

  @override
  String get kindAudio => 'שמע';

  @override
  String get kindDocuments => 'מסמכים';

  @override
  String get kindArchives => 'ארכיונים';

  @override
  String get kindApps => 'אפליקציות';

  @override
  String get kindOther => 'אחר';

  @override
  String downloadsUsed(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count הורדות',
      one: 'הורדה אחת',
    );
    return '$_temp0 · $size בטלפון';
  }

  @override
  String get noMatchingDownloads => 'אין הורדות תואמות';

  @override
  String get waitingWifi => 'ממתין ל-Wi-Fi';

  @override
  String get downloadWifiOnly => 'הורדה רק ב-Wi-Fi';

  @override
  String get downloadWifiOnlySub =>
      'בחבילת גלישה ההורדות ממתינות ומתחילות ב-Wi-Fi';

  @override
  String get downloadsAtOnce => 'הורדות בו-זמנית';

  @override
  String downloadsAtOnceValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'עד $count הורדות',
      one: 'הורדה אחת בכל פעם',
    );
    return '$_temp0';
  }

  @override
  String get saveDownloadsTo => 'שמירת הורדות ב';

  @override
  String get phoneDownloadsFolder => 'תיקיית ההורדות של הטלפון';

  @override
  String get chooseAnotherFolder => 'בחירת תיקייה אחרת';

  @override
  String get usePhoneDownloads => 'שימוש בתיקיית ההורדות של הטלפון';

  @override
  String get autoDeleteDownloads => 'מחיקת הורדות ישנות';

  @override
  String get autoDeleteDownloadsSub =>
      'הורדות שהסתיימו ועדיין ברשימה יימחקו מהטלפון אחרי הזמן הזה. קבצים שהסרת מהרשימה נשארים.';

  @override
  String autoDeleteDownloadsValue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'אחרי $days ימים',
      two: 'אחרי יומיים',
      one: 'אחרי יום',
      zero: 'אף פעם',
    );
    return '$_temp0';
  }

  @override
  String get downloadVault => 'כספת הורדות';

  @override
  String get vaultUnlockReason => 'פתיחת כספת ההורדות';

  @override
  String get vaultLocked =>
      'הכספת נעולה. הקבצים בה מוצפנים בתוך ZT Browser, רק בטלפון הזה.';

  @override
  String get vaultExplain =>
      'מוצפנים בתוך ZT Browser. אפליקציית הקבצים ואפליקציות אחרות לא רואות את הקבצים האלה, והם לעולם לא מסונכרנים או מגובים.';

  @override
  String get vaultNoScreenLock =>
      'כדאי להגדיר נעילת מסך בטלפון כדי שהכספת תבקש אותה.';

  @override
  String get vaultEmpty =>
      'אין כאן עדיין כלום. אפשר להעביר לכאן הורדה מהתפריט שלה בדף ההורדות, או להוסיף קבצים מהטלפון.';

  @override
  String get addFromPhone => 'הוספה מהטלפון';

  @override
  String get addToVault => 'הוספת קבצים לכספת';

  @override
  String get vaultMoveFiles => 'העברה';

  @override
  String get vaultMoveFilesSub => 'הקבצים יימחקו מהמקום שבו הם נמצאים עכשיו';

  @override
  String get vaultCopyFiles => 'העתקה';

  @override
  String get vaultCopyFilesSub => 'הקבצים נשארים גם במקום שבו הם נמצאים עכשיו';

  @override
  String vaultAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count קבצים נוספו לכספת',
      one: 'קובץ אחד נוסף לכספת',
    );
    return '$_temp0';
  }

  @override
  String vaultAddedKept(int added, int kept) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added קבצים נוספו',
      one: 'קובץ אחד נוסף',
    );
    String _temp1 = intl.Intl.pluralLogic(
      kept,
      locale: localeName,
      other: '$kept מקורות',
      one: 'מקור אחד',
    );
    return '$_temp0. הטלפון לא איפשר ל-ZT Browser למחוק $_temp1: אפשר למחוק אותם באפליקציית הקבצים.';
  }

  @override
  String get moveToVault => 'העברה לכספת';

  @override
  String movedToVault(String name) {
    return '$name בכספת';
  }

  @override
  String get couldntMoveToVault => 'לא ניתן להעביר את הקובץ לכספת';

  @override
  String get openVault => 'פתיחת הכספת';

  @override
  String get moveToPhone => 'העברה להורדות של הטלפון';

  @override
  String movedToPhone(String name) {
    return '$name הועבר להורדות';
  }

  @override
  String deletedFromVault(String name) {
    return '$name יימחק מהכספת לתמיד.';
  }

  @override
  String get sendFileTo => 'שליחה אל…';

  @override
  String sendFileTitle(String name) {
    return 'שליחת $name';
  }

  @override
  String get sendToNotes => 'פתק ב-ZT Notes';

  @override
  String get sendToNotesSub => 'לפתק חדש, מוצפן על ידי ZT Notes';

  @override
  String get sendFileEncrypted =>
      'מוצפן מקצה לקצה. רק ZT Browser שם יכול לפתוח אותו.';

  @override
  String get fileTooBigToSend => 'אי אפשר לשלוח למכשירים קבצים מעל 20 MB';

  @override
  String get notesNotInstalled => 'ZT Notes לא מותקנת בטלפון הזה';

  @override
  String get notesCantTakeFile => 'ZT Notes עדיין לא יכולה לקבל קובץ מהסוג הזה';

  @override
  String sendingFile(String name) {
    return 'שולח את $name…';
  }

  @override
  String sentFileToDevice(String name, String device) {
    return '$name נשלח אל $device';
  }

  @override
  String get sentFromDevices => 'נשלחו מהמכשירים שלך';

  @override
  String sentFileFrom(String device, String size) {
    return 'מ-$device · $size';
  }

  @override
  String get dismissSentFile => 'סגירה (נמחק מהחשבון שלך)';

  @override
  String get fillCode => 'מילוי קוד';

  @override
  String get fillCodeSub => 'מ־ZT Authenticator';

  @override
  String get fillCodeAsked => 'הדף מבקש קוד כניסה';

  @override
  String get fillCodeFilled => 'הקוד מולא';

  @override
  String get fillCodeMissing => 'כדי למלא קודים יש להתקין את ZT Authenticator';

  @override
  String get fillCodeExpired => 'תוקף הקוד פג לפני שהגיע. אפשר לנסות שוב.';

  @override
  String get fillCodeInvalid => 'לא התקבל קוד מ־ZT Authenticator';

  @override
  String get fillCodeMoved => 'הדף השתנה, ולכן הקוד לא מולא';

  @override
  String get fillCodeNoField =>
      'לא נמצא שדה לקוד. יש להקיש על שדה הקוד ולנסות שוב.';

  @override
  String get fillCodeUnavailable => 'מילוי קוד לא זמין כאן';

  @override
  String get fillCard => 'מילוי כרטיס';

  @override
  String get fillCardSub => 'מ־ZT Wallet';

  @override
  String get fillCardAsked => 'הדף מבקש כרטיס תשלום';

  @override
  String get fillCardFilled => 'הכרטיס מולא. כדאי לבדוק את הפרטים לפני התשלום.';

  @override
  String get fillCardMissing => 'כדי למלא כרטיסים יש להתקין את ZT Wallet';

  @override
  String get fillCardInvalid => 'ZT Wallet לא שלח מספר כרטיס תקין';

  @override
  String get fillCardMoved => 'הדף השתנה, ולכן הכרטיס לא מולא';

  @override
  String get fillCardNoField =>
      'לא נמצאו שדות הכרטיס. יש חנויות שמבקשות את הכרטיס בתיבה מאובטחת נפרדת: אפשר להקיש על מספר הכרטיס שם ולהשתמש בכפתור הכרטיס של ZT Keyboard.';

  @override
  String get fillCardInsecure => 'כרטיסים ממולאים רק בדפים מאובטחים (https)';

  @override
  String get fillCardUnavailable => 'מילוי כרטיס לא זמין כאן';

  @override
  String get assistAsk => 'שאלה ל-ZT Assist';

  @override
  String get assistAskSub => 'סיכום הדף או שאלה עליו, בטלפון שלך';

  @override
  String get assistPagePrivacy =>
      'ZT Assist פועל בטלפון עצמו. הדף לא נשלח לשום מקום.';

  @override
  String get assistSummarizePage => 'סיכום הדף';

  @override
  String get assistAskAboutPage => 'שאלה על הדף';

  @override
  String get assistSend => 'שליחת השאלה';

  @override
  String get assistStarting =>
      'מכינים את ZT Assist. התשובה הראשונה לוקחת כמה שניות יותר.';

  @override
  String get assistStoppedByUser => 'נעצר לפני הסוף.';

  @override
  String get assistReadBeginning => 'הדף ארוך, ולכן נקראה רק ההתחלה שלו.';

  @override
  String get assistCheckAnswer =>
      'נכתב על ידי מודל בינה מלאכותית בטלפון שלך. הוא עלול לטעות: כדאי לבדוק מול הדף את מה שחשוב.';

  @override
  String get assistCopyAnswer => 'העתקת התשובה';

  @override
  String get assistAskSomethingElse => 'שאלה אחרת';

  @override
  String get assistCant => 'בדף הזה אין מאמר ש-ZT Assist יכול לקרוא.';

  @override
  String get assistNotInstalled => 'ZT Assist לא מותקן בטלפון הזה.';

  @override
  String get assistNoModel =>
      'ל-ZT Assist עדיין אין מודל. יש לפתוח את ZT Assist ולהוריד אחד.';

  @override
  String get assistLoadFailed =>
      'ZT Assist לא הצליח לטעון את המודל. ייתכן שחסר זיכרון פנוי בטלפון: כדאי לסגור אפליקציות אחרות ולנסות שוב.';

  @override
  String get assistNeedsUpdate =>
      'צריך לעדכן את ZT Assist כדי שיוכל לעשות את זה.';

  @override
  String get assistStopped => 'ZT Assist נעצר באמצע. אפשר לנסות שוב.';

  @override
  String get assistFailed => 'ZT Assist לא הצליח לענות. אפשר לנסות שוב.';

  @override
  String get groupGeneral => 'כללי';

  @override
  String get groupBlocking => 'חסימה והגנה';

  @override
  String get groupSites => 'אתרים';

  @override
  String get groupStartAndGestures => 'דף הפתיחה ומחוות';

  @override
  String get groupAdvanced => 'מתקדם';

  @override
  String get summaryBlockingOn => 'עוקבים ופרסומות נחסמים';

  @override
  String get summaryBlockingOff => 'חסימת העוקבים כבויה';

  @override
  String get summaryPrivateLocked => 'ננעל כשיוצאים מהאפליקציה';

  @override
  String get summaryPrivateNotLocked => 'לא נעול';

  @override
  String get summaryAskFirst => 'לשאול קודם';

  @override
  String get summaryWifiOnly => 'רק ב-Wi-Fi';

  @override
  String get kwTrackers => 'פרסומות חוסם פרסומות מעקב עוגיות באנר';

  @override
  String get kwDarkPages => 'כהה לילה מצב';

  @override
  String get kwCookies => 'עוגיות קוקיז נתוני אתר התנתקות';

  @override
  String get kwHistory => 'היסטוריה גלישה מחיקה ניקוי';

  @override
  String get kwPrivateLock => 'טביעת אצבע פנים קוד ביומטרי גלישה בסתר';

  @override
  String get kwSearchEngine => 'גוגל דאקדאקגו בינג חיפוש ברירת מחדל';

  @override
  String get kwDns => 'dns doh dns פרטי';

  @override
  String get kwTextSize => 'זום גופן הגדלה הקטנה';

  @override
  String get kwPasswords => 'סיסמה מילוי אוטומטי proton bitwarden';

  @override
  String summaryTextSize(int percent) {
    return 'גודל טקסט $percent%';
  }

  @override
  String summaryShortcuts(int count) {
    return 'קיצורי דרך: $count';
  }
}
