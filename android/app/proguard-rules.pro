# ─────────────────────────────────────────────────────────────
# 스케줄관리 (com.ym.schedule_hj) R8 / ProGuard 규칙
# ─────────────────────────────────────────────────────────────

# Flutter 엔진
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**
# Flutter 지연 컴포넌트(Play Core)를 쓰지 않으므로 경고 무시
-dontwarn com.google.android.play.core.**

# ── flutter_local_notifications ──
# 예약 알림을 Gson으로 직렬화해 저장하므로 클래스/필드명이 바뀌면
# 재부팅 후 알림 복원이 실패하거나 "Missing type parameter" 오류가 남
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod,InnerClasses

# ── Gson ──
-dontwarn sun.misc.**
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class * implements com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# ── image_picker ──
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class androidx.core.content.FileProvider { *; }

# ── WorkManager ──
# 현재 WorkManager를 쓰는 패키지(home_widget, workmanager 등)는 없지만,
# 나중에 추가해도 Worker 생성자가 제거되지 않도록 미리 포함
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.Worker
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-dontwarn androidx.work.**

# ── Kotlin ──
-dontwarn kotlin.**
-keep class kotlin.Metadata { *; }
