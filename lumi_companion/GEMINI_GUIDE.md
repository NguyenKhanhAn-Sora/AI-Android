# 🌙 Lumi Companion - Gemini AI + TTS Integration Guide

## **What's New in This Update** 🚀

✅ **Gemini API Integration** - AI chat powered by Google's Gemini Pro
✅ **Vietnamese TTS** - Lumi speaks Vietnamese!
✅ **Secure API Key Storage** - Your API key is encrypted
✅ **Beautiful Chat UI** - Real-time message streaming
✅ **Auto-speak Feature** - Toggle voice responses on/off

---

## **How to Use** 🎯

### **Step 1: Get Your API Key** 🔑

1. Go to: https://aistudio.google.com/app/apikey
2. Click **"Create API Key"** → **"Create API key in new project"**
3. Copy the API key (keep it secret!)

### **Step 2: Add API Key to App**

1. Open Lumi Companion app
2. Click **"Add API Key"** button
3. Paste your Gemini API key
4. Click **"Save"**
5. Done! API key is now encrypted in device storage

### **Step 3: Start Chatting** 💬

1. Click **"Chat"** button
2. Type a message to Lumi
3. Wait for Lumi to respond (she's thinking!)
4. (Optional) Click voice icon to enable/disable TTS

### **Step 4: Hear Lumi's Voice** 🔊

- **Toggle Voice Button:** Top-right of chat screen
- **Enabled (🔊):** Lumi speaks in Vietnamese
- **Disabled (🔇):** Only text responses

---

## **Architecture Overview**

```
┌─────────────────────────────────────────────┐
│          Main Home Screen (main.dart)        │
│  - Show Lumi character image                 │
│  - Overlay toggle                            │
│  - API key management                        │
│  - Chat navigation                           │
└──────────────┬──────────────────────────────┘
               │ "Chat" button
               ▼
┌─────────────────────────────────────────────┐
│          Chat Screen (chat_screen.dart)      │
│  - Display chat messages                     │
│  - Input text field                          │
│  - Voice toggle                              │
└──────┬──────────────────┬────────────────────┘
       │                  │
       ▼                  ▼
┌─────────────────┐  ┌──────────────┐
│ GeminiService   │  │ TTSService   │
│  - Gemini API   │  │  - Speak()   │
│  - Chat history │  │  - Stop()    │
│  - Prompts      │  │  - Pause()   │
└────────┬────────┘  └────────┬─────┘
         │                    │
         ▼                    ▼
   [Gemini API]        [Google TTS]
   (Cloud)             (Device)
```

---

## **File Structure**

```
lib/
├── main.dart
│   └── HomePage - Home screen with overlay & chat buttons
│
├── screens/
│   └── chat_screen.dart
│       └── ChatScreen - Full chat interface with messages
│
├── services/
│   ├── gemini_service.dart
│   │   └── GeminiService - AI chat backend
│   └── tts_service.dart
│       └── TTSService - Text-to-speech Vietnamese
│
└── models/
    └── message_model.dart
        └── Message - Chat message structure
```

---

## **Features Explained** ✨

### **1. Gemini AI Chat** 🧠
- Powered by Google's Gemini Pro model
- Vietnamese language support
- Lumi has a custom system prompt for personality
- Messages are stored in chat history
- Responses are contextual and personal

### **2. Vietnamese TTS** 🗣️
- Uses Google Text-to-Speech
- Vietnamese language (vi-VN)
- Adjustable speech rate (currently 0.5)
- Auto-play when voice toggle is ON
- Can stop/pause at any time

### **3. Secure Storage** 🔐
- API key encrypted using Flutter Secure Storage
- Stored locally on device
- Never sent to Lumi servers (only Gemini API)
- Can be edited anytime in app

### **4. Real-time Chat** 💬
- Messages stream in real-time
- Typing indicator while Lumi thinks
- Beautiful Material 3 UI
- Bubble design (purple for user, gray for Lumi)

---

## **How to Run** 🏃

```bash
cd C:\Users\admin\Desktop\MyProject\AI-Android\lumi_companion

# Install dependencies
flutter pub get

# Run on device
flutter run

# Or build APK
flutter build apk --release
```

---

## **First Run Checklist** ✅

- [ ] Device connected (USB debugging)
- [ ] `flutter pub get` successful
- [ ] No build errors
- [ ] App launches on device
- [ ] Add Gemini API key
- [ ] Click "Chat" button
- [ ] Send message to Lumi
- [ ] See response appear
- [ ] Toggle voice icon
- [ ] Hear Lumi speak Vietnamese!

---

## **Troubleshooting** 🔧

### **"API key invalid" error**
- Double-check your key from https://aistudio.google.com/app/apikey
- Make sure it's the full key (should be ~40 characters)
- Try removing and re-adding the key

### **Chat loading forever**
- Check internet connection
- Check if API key is correct
- Try a simpler message first (e.g., "Chào")

### **TTS not working**
- Check device's TTS settings in Android Settings
- Some devices require TTS engine installation
- Try disabling and re-enabling voice toggle

### **App crashes on startup**
- Run `flutter clean`
- Delete `pubspec.lock`
- Run `flutter pub get` again
- Rebuild and test

---

## **Gemini API Limits (Free Tier)** ⚠️

- **Rate:** 60 requests per minute
- **Monthly:** No hard limit (but usage-based)
- **Cost:** Free while in free tier
- **When to upgrade:** After 1000+ API calls/month

Monitor usage at: https://console.cloud.google.com

---

## **Customizing Lumi's Personality** 🎀

Edit the system prompt in `gemini_service.dart`:

```dart
Content.text(
  'Bạn là Lumi, một AI companion dễ thương và thân thiện. '
  'Bạn có tính cách vui vẻ, yêu cầu, và luôn sẵn sàng giúp người dùng. '
  // ← Change this to customize Lumi's personality!
  '...'
),
```

Examples:
- Make her more professional: "Bạn là Lumi, trợ lý AI chuyên nghiệp..."
- Make her more playful: "Bạn là Lumi, một girl AI vui nhộn, hay trêu..."
- Give her interests: "Bạn yêu thích anime, manga, coding..."

---

## **Security Notes** 🛡️

1. **API Key is encrypted locally** - Uses Flutter Secure Storage
2. **Key never logged** - No print/log statements with key
3. **Only sent to Google** - Never transmitted to Lumi backend
4. **Can be deleted anytime** - Click edit button to update

---

## **What's in Gemini's System Prompt** 📝

Lumi's personality is defined by:
- Cute and friendly demeanor
- Vietnamese language focus
- Short, concise responses (< 150 words)
- Emoji for emotions
- Companion mindset (not just answering questions)

---

## **Next Steps - V1.1** 🚀

Coming soon:
- [ ] Draggable overlay with persistence
- [ ] Character animations (idle, tap, sleep/wake)
- [ ] Gesture interactions
- [ ] Lumi character artwork in overlay
- [ ] System awareness (battery, time, etc.)

---

## **API Costs Estimate** 💰

- **Free Tier:** Up to ~1000 API calls/month free
- **Usage:** ~0.5-5 KB per chat message
- **Cost (if paid):** $0.00075 per 1K input tokens, $0.003 per 1K output tokens

You probably won't hit paid limits unless Lumi gets very popular! 😄

---

## **Support & Help** 💜

If something breaks:
1. Check SETUP.md for general Flutter help
2. Check git history: `git log --oneline`
3. Revert to working state: `git revert <commit>`
4. Run `flutter clean` and rebuild

---

**Congratulations!** 🎉

Lumi is now powered by Gemini AI and can speak Vietnamese!

**Try saying to Lumi:**
- "Chào Lumi! Cậu khỏe không?" (Hello Lumi! How are you?)
- "Cậu tên gì?" (What's your name?)
- "Cậu thích gì?" (What do you like?)
- "Kể chuyện cho tớ nghe đi" (Tell me a story)
- "Cậu có thể giúp tớ không?" (Can you help me?)

She'll respond in Vietnamese with personality! 💜✨

---

*Version: 1.0 with Gemini + TTS*
*Last Updated: January 1, 2027*
*By: Copilot*
