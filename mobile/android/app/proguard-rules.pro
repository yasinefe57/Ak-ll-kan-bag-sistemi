# Flutter & R8 Release Sertleştirme Kuralları (Akıllı Kan Bağışı)
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Firebase & Local Notifications
-keep class com.google.firebase.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Flutter embedding opsiyonel Play Core deferred component referansları
-dontwarn com.google.android.play.core.**

# Release APK içinde hassas debug/verbose Android log çağrılarını temizle
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
