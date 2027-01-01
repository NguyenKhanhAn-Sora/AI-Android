# 🌙 Lumi Companion - Development Roadmap

## **Version 1.0: Living Character** ✅ (Current Phase)

**Objectives:**
- [x] Flutter project setup with Kotlin integration
- [x] Android Overlay Service implementation
- [x] Permission handling (SYSTEM_ALERT_WINDOW)
- [x] MethodChannel for Flutter ↔ Kotlin communication
- [x] Basic UI with state management
- [ ] Complete overlay rendering with Compose
- [ ] Test overlay on actual Nubia Neo 5 GT device

**Status:** Core infrastructure complete, ready for overlay refinement

---

## **Version 1.1: Draggable & Interactive** 📋 (Next)

**Objectives:**
- [ ] Implement draggable window with touch gestures
- [ ] Save overlay position to preferences
- [ ] Add simple animations (idle, tap feedback)
- [ ] Character state management (awake, sleeping, emotions)
- [ ] Tap detection and response
- [ ] Shake animation on tap
- [ ] Generate Lumi character artwork (PNG/GIF)

**Estimated Time:** 2-3 weeks

**Key Files:**
- `android/app/src/main/kotlin/.../overlay/OverlayViewController.kt` (new)
- `lib/services/overlay_state_manager.dart` (new)
- Update `OverlayService.kt` with drag handling

---

## **Version 2.0: AI Intelligence** 🧠 (Future)

**Objectives:**
- [ ] Integrate Gemini/GPT API
- [ ] Speech-to-Text (Android STT)
- [ ] Text-to-Speech (Vietnamese voice)
- [ ] Basic conversation system
- [ ] Chat history storage (SQLite)
- [ ] Real-time response handling

**Components:**
- Backend: Optional NestJS for stateful conversations
- Database: SQLite (on-device) or Firebase Firestore
- API: Gemini API (free tier) or OpenAI

---

## **Version 3.0: Memory & Personality** 💾

**Objectives:**
- [ ] Long-term memory system
- [ ] Personality traits & preferences
- [ ] Contextual responses based on user history
- [ ] Time-based greetings (morning/evening/night)
- [ ] Habit tracking
- [ ] Mood system

---

## **Version 4.0: System Awareness** 📱

**Objectives:**
- [ ] Battery level monitoring
- [ ] Charging state detection
- [ ] Time-aware notifications
- [ ] App usage detection
- [ ] Network status awareness
- [ ] Device temperature sensing

---

## **Version 5.0: Autonomous Companion** 🤖

**Objectives:**
- [ ] Proactive conversations
- [ ] Screen content analysis (with permission)
- [ ] Gaming companion features
- [ ] Productivity assistance
- [ ] Customizable reminder system
- [ ] Multi-device sync (Android + Windows)

---

## **Technical Decisions**

### **Architecture:**
```
┌─────────────────────────────────────┐
│   Flutter UI (Settings, Info)       │
└────────────┬────────────────────────┘
             │ MethodChannel
             ▼
┌─────────────────────────────────────┐
│   Kotlin Overlay Service            │
│  - Window Management                │
│  - Touch Handling                   │
│  - State Persistence                │
└────────────┬────────────────────────┘
             │ Local notifications
             │ SharedPreferences
             ▼
┌─────────────────────────────────────┐
│   SQLite (Local Storage)            │
│  - Conversation History             │
│  - User Preferences                 │
│  - Character State                  │
└─────────────────────────────────────┘

Optional (V2+):
┌─────────────────────────────────────┐
│   NestJS Backend (Stateless)        │
│  - AI Response Generation           │
│  - Personality Engine               │
└─────────────────────────────────────┘
```

### **Storage Strategy:**
- **V1:** SharedPreferences (position, state)
- **V2+:** SQLite (conversations, history)
- **Optional:** Firebase Firestore (cloud sync)

### **Deployment:**
- **Development:** Flutter run on USB-connected device
- **Production:** APK build without Google Play
- **Future:** GitHub Releases for updates

---

## **Technology Stack**

| Layer | Technology | Version | Purpose |
|-------|-----------|---------|---------|
| Frontend | Flutter | 3.0+ | UI & state management |
| Native | Kotlin | 1.7+ | Overlay service & Android integration |
| Database | SQLite | Latest | Local data persistence |
| API (V2) | Gemini/GPT | API v1 | AI response generation |
| TTS (V2) | Google TTS | Built-in | Vietnamese speech |
| STT (V2) | Android STT | Built-in | Voice input |
| Backend (V3+) | NestJS | Optional | Personality & memory engine |

---

## **Performance Targets**

- **Overlay startup:** < 1 second
- **Memory usage:** < 50 MB at idle
- **Battery drain:** < 2% per hour
- **Frame rate:** 60 FPS for animations
- **API response:** < 3 seconds (with network)

---

## **Testing Strategy**

### **Unit Tests:**
- Overlay service lifecycle
- State management logic
- Permission handling

### **Integration Tests:**
- Flutter ↔ Kotlin communication
- Permission flow
- Overlay visibility

### **Manual Testing:**
- Real device (Nubia Neo 5 GT)
- Multiple apps (Messenger, Chrome, etc.)
- Edge cases (low battery, no network)

---

## **Known Limitations & Future Considerations**

| Issue | Impact | Workaround | V? |
|-------|--------|-----------|-----|
| No system-level API access like Demi | Cannot analyze app content | Screen sharing permission (V5) | 5.0 |
| Battery drain from persistent overlay | Normal for always-on companion | Power optimization in V4 | 4.0 |
| Voice recognition accuracy | Non-native speaker may struggle | Local TTS training (future) | TBD |
| No root access required | Good for privacy | Standard Android APIs only | N/A |

---

## **Milestones & Timeline**

```
Q1 2027:
  Week 1-2: V1.0 - Overlay Core ✅
  Week 3-4: V1.1 - Draggable UI 📌
  Week 5-6: V1.1 Testing on Nubia

Q2 2027:
  Week 1-2: V2.0 - AI Chat Integration
  Week 3-4: V2.0 - Voice Input/Output
  Week 5-6: V2.0 - History & Persistence

Q3 2027:
  Week 1-2: V3.0 - Memory System
  Week 3-4: V3.0 - Personality Engine

Q4 2027+:
  V4.0 - System Awareness
  V5.0 - Full Autonomy
  Cross-platform (Windows companion)
```

---

## **Contributing**

Development follows a feature-branch workflow:
```bash
git checkout -b feat/v1.1-draggable
# Work on feature
git commit -m "feat: Add draggable overlay"
git push origin feat/v1.1-draggable
# Create PR/merge to main
```

Each commit includes:
- Feature description
- Test results
- Performance impact
- Co-authored-by: Copilot trailer

---

## **Notes**

- All development is **personal-use only** for Nubia Neo 5 GT
- No commercial goals - just a fun AI companion
- Privacy-first: All data stays on-device (SQLite) until explicitly synced
- Always comply with Android guidelines and user privacy

**Remember:** The goal is to make Lumi feel alive and personal. Every interaction should feel intentional and caring! 💜

---

*Last Updated: January 1, 2027*
*Project Maintainer: Ân*
