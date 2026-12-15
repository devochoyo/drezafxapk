# DrezaFx

Flutter WebView wrapper for https://freedrezafx.onrender.com — package `com.drezafx.fx`.

```
lib/main.dart            app entry
lib/screens/app.dart     WebView + connectivity watcher
lib/screens/internet.dart  animated "No internet connection" screen
```

## GitHub secrets (Settings → Secrets → Actions)
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`

Push to `main` (or run the workflow manually) → signed APK + AAB are uploaded as artifacts.
Play Store icon (512x512): `store/play_store_icon_512.png`.
