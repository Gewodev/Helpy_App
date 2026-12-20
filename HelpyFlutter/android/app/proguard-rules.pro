# Helpy uses the bundled Latin recognizer. The Flutter plugin also references
# these optional models, which are intentionally excluded from the APK.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder

# Keep app entrypoints and Health Connect rationale activity
-keep class com.example.helpy_flutter.** { *; }

# Keep Health Connect client and Flutter health plugin reflection/IPC types
-keep class androidx.health.connect.client.** { *; }
-keep class cachet.plugins.health.** { *; }
-dontwarn androidx.health.connect.client.**

# Keep ML Kit & CameraX / Mobile Scanner classes accessed via reflection
-keep class com.google.mlkit.** { *; }
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Kotlin metadata and coroutines for Android plugins
-keep class kotlin.Metadata { *; }
-keepnames class kotlinx.coroutines.internal.MainDispatcherFactory {}
-keepnames class kotlinx.coroutines.CoroutineExceptionHandler {}
