# Flutter engine
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# Keep Play Core and SplitInstallManager classes to prevent R8 errors
-keep class com.google.android.play.** { *; }
-dontwarn com.google.android.play.**

# Optional: Avoid issues with Kotlin Metadata
-keep class kotlin.Metadata { *; }

# Prevent shrinking of Flutter deferred components if accidentally referenced
-keep class io.flutter.embedding.engine.deferredcomponents.** { *; }
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# Keep Firebase classes (good practice with shrinking enabled)
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
