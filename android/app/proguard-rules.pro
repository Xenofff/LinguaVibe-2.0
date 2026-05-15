# Сохраняем критически важные классы Flutter для работы path_provider
-keep class io.flutter.util.PathUtils { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.engine.plugins.** { *; }

# Правила для Isar и JNI библиотек
-keep class dev.isar.isar_flutter_libs.** { *; }
-dontwarn dev.isar.isar_flutter_libs.**

# Сохраняем JNI детали
-keepclasseswithmembernames class * {
    native <methods>;
}