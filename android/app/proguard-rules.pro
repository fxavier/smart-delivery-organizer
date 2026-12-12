# google_mlkit_text_recognition references every script's recogniser options,
# but the app bundles only the Latin model. These classes are intentionally
# absent; tell R8 not to fail on them.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
