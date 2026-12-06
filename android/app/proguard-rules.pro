# Keep Remora native entry points, BroadcastReceiver, and Foreground Service.
-keep class com.remora.remora.** { *; }

# Keep Flutter embedding & plugin classes used via reflection/JNI.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Flutter embedding references Play Core deferred components optionally.
-dontwarn com.google.android.play.core.**
