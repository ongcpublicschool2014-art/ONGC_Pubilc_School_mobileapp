# R8 rules for the release build (Flutter's own rules come with its Gradle
# plugin). Classes the plugins load by name or through reflection stay.

# awesome_notifications: its notification models are rebuilt by reflection
-keep class me.carda.awesome_notifications.** { *; }
-dontwarn me.carda.awesome_notifications.**

# smart_auth (pinput's dependency): the Google Play Services credentials API it may call
-dontwarn com.google.android.gms.auth.api.credentials.**

# Flutter's deferred components (not used here) refer to Play Core
-dontwarn com.google.android.play.core.**
