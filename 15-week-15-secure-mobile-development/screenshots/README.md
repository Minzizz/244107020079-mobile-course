# Screenshots Week 15

Lengkapi folder ini dengan bukti pengujian perangkat/emulator (pastikan semua token/kredensial/data pribadi sudah disamarkan):

1. `01_adb_shared_prefs_check.png` — Bukti `adb shell run-as <package_id> cat shared_prefs/FlutterSharedPreferences.xml` pada build debug (memastikan tidak ada token/API key plaintext di `SharedPreferences`).
2. `02_obfuscated_release_build.png` — Terminal hasil `flutter build apk --release --obfuscate --split-debug-info=build/symbols` dan verifikasi aplikasi tetap berjalan normal.
3. `03_security_tests_and_analyze.png` — Bukti terminal `flutter analyze --fatal-infos`, grep secret bersih, dan `flutter test` hijau.
