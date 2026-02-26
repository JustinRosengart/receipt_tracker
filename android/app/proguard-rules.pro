# Google ML Kit Text Recognition rules
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }

# Optional: Disable warnings for missing classes that are not actually used
-dontwarn com.google.mlkit.vision.text.**
