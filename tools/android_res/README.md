# Android açılış ekranı kaynakları

Gradle yapısı (export_presets: gradle_build/use_gradle_build=true) için:
1. `android/build` klasörünü Godot 4.5 şablonundan aç: `android_source.zip` → `android/build`, `android/.build_version` içine `4.5.stable`, `android/build/.gdignore` oluştur.
2. Bu klasördeki `values/` ve `drawable-xxxhdpi/` dosyalarını `android/build/res/` içine kopyala.
3. Açılış teması export_presets.cfg içindeki `gradle_build/custom_theme_attributes` ile bu kaynaklara bağlı (mor zemin + yuvarlak köşeli simge).
`android/` klasörü depoya konmaz (çok büyük).
