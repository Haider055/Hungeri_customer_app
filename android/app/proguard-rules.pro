# Pusher Channels (pusher_channels_flutter): the Java client parses events
# with Gson reflection, which R8 would otherwise strip in release builds.
-keep class com.pusher.** { *; }
-keep class com.pusher.client.** { *; }
-dontwarn com.pusher.**
-keep class com.google.gson.** { *; }
-keepattributes Signature, *Annotation*

# pusher-websocket-java logs through slf4j; its optional binder is absent.
-dontwarn org.slf4j.**
