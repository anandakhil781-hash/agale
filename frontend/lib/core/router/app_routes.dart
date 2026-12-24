/// Central route path constants for the Nikkoo Curtains platform.
abstract final class AppRoutes {
  static const String home = '/';
  static const String catalogue = '/catalogue';
  static const String productDetail = '/products/:idOrSlug';
  static String productDetailPath(String idOrSlug) => '/products/$idOrSlug';
  static const String curtains = '/curtains';
  static const String romanBlinds = '/roman-blinds';
  static const String pvcBlinds = '/pvc-blinds';
  static const String woodenBlinds = '/wooden-blinds';
  static const String projects = '/projects';
  static const String about = '/about';
  static const String contact = '/contact';
  static const String booking = '/book-consultation';
  static const String adminLogin = '/admin/login';
  static const String admin = '/admin';
  static const String adminLeads = '/admin/leads';
  static const String adminAppointments = '/admin/appointments';
  static const String adminAppointmentVisit = '/admin/appointments/:id/visit';
  static String adminAppointmentVisitPath(String id) => '/admin/appointments/$id/visit';
  static const String adminQuotations = '/admin/quotations';
  static const String adminQuotationNew = '/admin/quotations/new';
  static const String adminQuotationDetail = '/admin/quotations/:id';
  static String adminQuotationDetailPath(String id) => '/admin/quotations/$id';
  static const String adminQuotationEdit = '/admin/quotations/:id/edit';
  static String adminQuotationEditPath(String id) => '/admin/quotations/$id/edit';
  static const String adminTeam = '/admin/team';
  static const String adminOrders = '/admin/orders';
  static const String adminNotifications = '/admin/notifications';
  static const String team = '/team';
}
