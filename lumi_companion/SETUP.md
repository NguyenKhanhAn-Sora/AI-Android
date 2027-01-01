# 🚀 Lumi Companion - Setup & Development Guide

## **Quick Start**

### **Prerequisites**
- Nubia Neo 5 GT (or any Android 7.0+ device)
- PC/Mac with Windows (or Linux/Mac for dev)
- Flutter SDK 3.0+
- Kotlin 1.7+
- Android SDK (API 24+)
- USB Cable for device connection

### **Installation Steps**

#### **1. Clone & Setup Project**
```bash
cd C:\Users\admin\Desktop\MyProject\AI-Android\lumi_companion
flutter pub get
```

#### **2. Enable USB Debugging on Nubia**
1. Open **Settings** → **About phone**
2. Tap **Build number** 7 times to unlock Developer Mode
3. Go back, find **Developer options**
4. Enable **USB Debugging**
5. Connect Nubia to PC via USB
6. Tap **Allow** on device when prompted

#### **3. Verify Device Connection**
```bash
flutter devices
# Should show your Nubia device in the list
```

#### **4. Run App on Device**
```bash
flutter run
# App launches on Nubia with hot reload enabled
```

#### **5. Grant Required Permissions**
When app starts:
1. Tap "Show Lumi" button
2. App asks for overlay permission
3. Go to **Settings** → **Apps** → **Lumi Companion**
4. Find **"Display over other apps"** permission
5. Toggle **ON**

---

## **Development Workflow**

### **Hot Reload & Testing**
```bash
# Terminal 1: Start app
flutter run

# Terminal 2: Make code changes (while app running)
# Changes auto-reload on save
```

### **Debug Output**
```bash
# View logs in real-time
flutter logs

# Clear logs
flutter logs --clear
```

### **Stop & Restart**
```bash
# In Flutter terminal, press 'r' for reload
# Press 'R' for full restart
# Press 'q' to quit
```

---

## **File Structure Explanation**

### **Dart Side (Flutter UI)**

**`lib/main.dart`** - Main app entry
- `MyApp` - Root widget with Material 3 theme
- `HomePage` - Settings screen where users toggle overlay
- Calls Kotlin via MethodChannel

### **Kotlin Side (Overlay Service)**

**`MainActivity.kt`** - Bridge between Flutter & Android
- Receives method calls from Flutter ("startOverlay", "stopOverlay")
- Manages OverlayService lifecycle
- Checks SYSTEM_ALERT_WINDOW permission

**`OverlayService.kt`** - Runs as Android Service
- Uses WindowManager to add overlay view
- Composable UI using Jetpack Compose
- Handles touch/gesture input (placeholder)
- Can run independently from main app

**`AndroidManifest.xml`** - App configuration
- Declares OverlayService
- Requests SYSTEM_ALERT_WINDOW permission
- Foreground service for background execution

---

## **First Run Checklist**

- [ ] Device connected via USB
- [ ] USB Debugging enabled on device
- [ ] `flutter devices` shows Nubia
- [ ] Run `flutter run` successfully
- [ ] App launches on Nubia
- [ ] "Show Lumi" button visible
- [ ] Tap button → app requests overlay permission
- [ ] Grant permission in settings
- [ ] Lumi appears as floating window
- [ ] Tap close button → Lumi disappears

If all ✅, **Version 1.0 is working!**

---

## **Troubleshooting**

### **"No devices found"**
```bash
# Restart Flutter
flutter devices

# Restart adb
adb kill-server
adb start-server

# Check device actually connected
adb devices
```

### **"Permission denied" on startup**
- Check Settings → Apps → Lumi Companion → Permissions
- Manually grant "Display over other apps"
- Restart app

### **App crashes when showing Lumi**
- Check logcat for errors: `flutter logs`
- Verify Compose dependencies in `build.gradle.kts`
- Check Android API level compatibility

### **Overlay appears but won't respond to touches**
- Overlay has `FLAG_NOT_TOUCHABLE` set (placeholder)
- This will be fixed in V1.1
- Currently just for visual testing

---

## **Building APK for Distribution**

### **Development APK (debug)**
```bash
flutter build apk --debug
# File: build/app/outputs/flutter-apk/app-debug.apk
# Install: adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

### **Release APK (optimized)**
```bash
flutter build apk --release
# File: build/app/outputs/flutter-apk/app-release.apk
```

### **Install APK on Device**
```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
# App installed and ready to use
```

---

## **V1.1 Development Preview**

Next version will add:
- ✅ Draggable overlay (WindowManager updates on drag)
- ✅ Position persistence (saved between app launches)
- ✅ Character animations (awake/sleeping states)
- ✅ Tap interactions (shake effect)
- ✅ Lumi character artwork

### **Starting V1.1**
Create new branch:
```bash
git checkout -b feat/v1.1-draggable
# Make changes
git commit -m "feat: Implement draggable overlay for V1.1"
```

---

## **Key Kotlin Concepts for Overlay**

### **WindowManager LayoutParams**
```kotlin
val params = WindowManager.LayoutParams().apply {
    type = WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
    format = PixelFormat.TRANSLUCENT
    flags = FLAG_NOT_FOCUSABLE or FLAG_NOT_TOUCHABLE
    width = 200
    height = 300
    x = 100  // X position
    y = 200  // Y position
}
windowManager.addView(overlayView, params)
```

### **MethodChannel Communication**
```dart
// Dart side
await platform.invokeMethod('startOverlay');

// Kotlin side
when (call.method) {
    "startOverlay" -> startOverlayService()
}
```

### **Jetpack Compose in Service**
```kotlin
ComposeView(context).setContent {
    Box(modifier = Modifier.size(200.dp, 300.dp)) {
        // Composable UI here
    }
}
```

---

## **Performance Tips**

1. **Battery:** Overlay uses ~2-3% per hour at idle
2. **Memory:** Keep overlay size reasonable (200x300 is good)
3. **CPU:** Compose handles rendering efficiently
4. **Network:** V2 API calls should be throttled

---

## **Next Steps After V1.0**

1. ✅ Test overlay on real Nubia device
2. ✅ Confirm permission flow works
3. 📋 Start V1.1: Implement dragging
4. 📋 Generate Lumi character artwork
5. 📋 Add simple animations

---

## **Useful Commands**

```bash
# Clean build
flutter clean

# Update dependencies
flutter pub upgrade

# Analyze code
flutter analyze

# Run tests
flutter test

# View device logs
flutter logs

# Monitor performance
flutter run --profile

# Build split APKs by architecture
flutter build apk --split-per-abi
```

---

## **Emergency Recovery**

If app won't start:
```bash
# Force stop and clear cache
adb shell am force-stop com.example.lumi_companion
adb shell pm clear com.example.lumi_companion

# Reinstall
adb uninstall com.example.lumi_companion
flutter run
```

---

**🎉 Ready to bring Lumi to life on your Nubia?**

Start with: `flutter run`

Good luck! 💜✨
