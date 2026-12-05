/// Shared Arabic terms used on more than one screen. Screen-specific copy
/// stays next to its widget. The app is Arabic only, so there is no
/// translation layer yet.
class S {
  S._();

  static const appName = 'صنعة';
  static const appTagline = 'صنايعية موثوقين لطلاب جامعة قنا';

  // Roles
  static const roleUser = 'عميل';
  static const roleCraftsman = 'صنايعي';
  static const roleAdmin = 'مشرف';

  // Generic actions
  static const save = 'حفظ';
  static const cancel = 'إلغاء';
  static const add = 'إضافة';
  static const delete = 'حذف';
  static const send = 'إرسال';
  static const next = 'التالي';
  static const confirm = 'تأكيد';
  static const all = 'الكل';
  static const logout = 'تسجيل الخروج';

  // Currency
  static const currency = 'ج.م';

  // Request status
  static const statusOpen = 'مفتوح';
  static const statusInProgress = 'قيد التنفيذ';
  static const statusDone = 'تم التنفيذ';
  static const statusCancelled = 'ملغي';
  static const statusExpired = 'منتهي الصلاحية';

  // Offer status
  static const offerPending = 'في الانتظار';
  static const offerAccepted = 'تم اختياره';
  static const offerRejected = 'غير مختار';
  static const offerWithdrawn = 'تم سحبه';

  // Craftsman status
  static const craftsmanPending = 'قيد المراجعة';
  static const craftsmanApproved = 'معتمد';
  static const craftsmanRejected = 'مرفوض';
  static const craftsmanSuspended = 'موقوف';

  // Payment
  static const payCash = 'كاش';
  static const payOnline = 'أونلاين';
}
