class AppConstants {
  // App Info
  static const String appName = 'PhoneTracker';
  static const String appVersion = '1.0.0';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String locationsCollection = 'locations';
  static const String trustedContactsCollection = 'trusted_contacts';
  static const String notificationsCollection = 'notifications';
  static const String otpCollection = 'otp_codes';

  // Firestore Fields
  static const String fieldName = 'name';
  static const String fieldEmail = 'email';
  static const String fieldPhone = 'phone';
  static const String fieldDeviceId = 'deviceId';
  static const String fieldTrustedContacts = 'trustedContacts';
  static const String fieldLastKnownLocation = 'lastKnownLocation';
  static const String fieldBatteryLevel = 'batteryLevel';
  static const String fieldFcmToken = 'fcmToken';
  static const String fieldIsLostMode = 'isLostMode';
  static const String fieldCreatedAt = 'createdAt';
  static const String fieldUpdatedAt = 'updatedAt';

  // Location
  static const int regularUpdateIntervalMinutes = 120; // 2 hours
  static const int lostModeUpdateIntervalMinutes = 10; // 10 minutes
  static const int batteryAlertThreshold = 15; // 15%

  // Trusted Contacts
  static const int maxTrustedContacts = 3;
  static const int otpExpiryMinutes = 10;
  static const int otpLength = 6;

  // FCM Topics
  static const String fcmTopicPrefix = 'user_';
  static const String fcmTopicLostMode = '_lost_mode';
  static const String fcmTopicBattery = '_battery_alert';

  // Notification Types
  static const String notifTypeLocationUpdate = 'location_update';
  static const String notifTypeBatteryAlert = 'battery_alert';
  static const String notifTypeLostMode = 'lost_mode';
  static const String notifTypeOffline = 'offline_alert';
  static const String notifTypeContactAdded = 'contact_added';
  static const String notifTypeContactVerified = 'contact_verified';

  // Permission Status
  static const String permissionPending = 'pending';
  static const String permissionApproved = 'approved';
  static const String permissionRevoked = 'revoked';

  // Map
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const double defaultZoom = 15.0;
  static const double minZoom = 5.0;
  static const double maxZoom = 19.0;

  // Routes
  static const String routeSplash = '/';
  static const String routeLogin = '/login';
  static const String routeRegister = '/register';
  static const String routeDashboard = '/dashboard';
  static const String routeContacts = '/contacts';
  static const String routeAddContact = '/add-contact';
  static const String routeVerifyContact = '/verify-contact';
  static const String routeMap = '/map';
  static const String routeNotifications = '/notifications';
  static const String routeLostMode = '/lost-mode';
  static const String routeSettings = '/settings';

  // SharedPreferences Keys
  static const String prefUserId = 'user_id';
  static const String prefUserEmail = 'user_email';
  static const String prefUserName = 'user_name';
  static const String prefIsLoggedIn = 'is_logged_in';
  static const String prefFcmToken = 'fcm_token';
  static const String prefLostModeActive = 'lost_mode_active';
  static const String prefLastLatitude = 'last_latitude';
  static const String prefLastLongitude = 'last_longitude';

  // Background Task Names
  static const String taskLocationUpdate = 'locationUpdateTask';
  static const String taskBatteryCheck = 'batteryCheckTask';
  static const String taskLostModeUpdate = 'lostModeUpdateTask';

  // Durations
  static const Duration splashDuration = Duration(seconds: 6);
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 350);
  static const Duration animationSlow = Duration(milliseconds: 600);
  static const Duration pageTransition = Duration(milliseconds: 400);
}
