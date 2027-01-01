# 🌙 Lumi Companion - Version 1.0
## An AI Companion with Floating Overlay Character for Android

### Project Structure

```
lumi_companion/
├── lib/
│   └── main.dart              # Flutter main app UI
├── android/
│   └── app/src/main/
│       ├── kotlin/
│       │   └── com/example/lumi_companion/
│       │       ├── MainActivity.kt        # Flutter activity + MethodChannel
│       │       └── overlay/
│       │           └── OverlayService.kt  # Overlay service
│       └── AndroidManifest.xml            # Permissions & service registration
├── assets/
│   ├── images/                # Lumi character images
│   └── animations/            # Animation files (future)
└── pubspec.yaml              # Flutter dependencies
```

### Features - Version 1.0: Living Character ✓

- [x] Flutter base app with Kotlin integration
- [x] Overlay Service for floating window
- [x] Android Overlay permission handling
- [x] MethodChannel for Flutter ↔ Kotlin communication
- [ ] Draggable character (in development)
- [ ] Basic animations (in development)
- [ ] Gesture interactions (in development)

### Requirements

- Flutter 3.0+
- Kotlin 1.7+
- Android 7.0+ (API 24)
- Permission: `SYSTEM_ALERT_WINDOW`

### Setup & Build

```bash
# Install dependencies
cd lumi_companion
flutter pub get

# Run on device with USB Debugging
flutter run

# Build APK for release
flutter build apk --release
# APK location: build/app/outputs/flutter-apk/app-release.apk
```

### Permissions

The app requires the following Android permissions:
- `SYSTEM_ALERT_WINDOW` - Display overlay window on other apps
- `FOREGROUND_SERVICE` - Keep service running in background
- `POST_NOTIFICATIONS` - Send notifications (for future features)

User must grant `SYSTEM_ALERT_WINDOW` permission in:
**Settings → Apps & notifications → Special app access → Display over other apps**

### Next Steps - Version 1.1

- [ ] Implement draggable overlay with WindowManager updates
- [ ] Add character state management (sleeping/awake)
- [ ] Add simple touch interactions (tap feedback)
- [ ] Add basic animations using AnimatedBuilder
- [ ] Generate Lumi character artwork

### Version Roadmap

| Version | Feature | Status |
|---------|---------|--------|
| 1.0 | Base overlay + Flutter UI | ✓ In Progress |
| 1.1 | Draggable & interactive | 📋 Planning |
| 2.0 | AI chat + voice (V2) | 📋 Future |
| 3.0 | Memory & personality (V3) | 📋 Future |
| 4.0 | System awareness (V4) | 📋 Future |
| 5.0 | Full autonomous companion (V5) | 📋 Future |

### Notes

- Lumi doesn't need root access to display overlay
- Service runs independently from main app
- All code uses standard Android APIs

### Author
Created for Nubia Neo 5 GT personal use

---

**Commit:** Initial setup for Lumi Companion V1.0

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>
