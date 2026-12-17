# ML Kit text recognition: the plugin references optional script recognizers
# (Chinese, Japanese, Korean, Devanagari) that are not bundled. Ignore them.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Tesseract OCR (JNI): keep the native bridge classes.
-keep class com.googlecode.tesseract.android.** { *; }
-keep class cz.adaptech.tesseract4android.** { *; }
-dontwarn com.googlecode.tesseract.android.**

# Scheduled notifications are stored with Gson and need generic type details
# in release builds.
-keepattributes Signature,*Annotation*
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
