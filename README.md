# Mera – Pelacak Haid (offline-first)

## Setup
```bash
chmod +x setup.sh && ./setup.sh
```
Skrip menjalankan `flutter create` (Android), menyalin ikon dari `assets/images/AppIcons/android`, `pub get`, `build_runner`, `flutter analyze`, `flutter test`.

## Patch Android untuk notifikasi (wajib, sekali saja)
1. `android/app/src/main/AndroidManifest.xml`, di dalam `<manifest>`:
```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```
   dan di dalam `<application>`:
```xml
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter>
    <action android:name="android.intent.action.BOOT_COMPLETED"/>
    <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
  </intent-filter>
</receiver>
```
2. `android/app/build.gradle(.kts)`: aktifkan `isCoreLibraryDesugaringEnabled = true` di `compileOptions` dan tambahkan `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")` di `dependencies`.
