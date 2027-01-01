# 🚀 Lumi Companion - Cách Test & Deploy (Tiếng Việt)

**Phiên bản:** V1.0  
**Ngày:** 2027-01-01  
**Trạng thái:** Sẵn sàng test trên Nubia

---

## 📱 Yêu Cầu Trước Khi Test

### **Cần Có:**
- ✅ Nubia Neo 5 GT đã bật lên
- ✅ Cáp USB để kết nối máy tính ↔ Nubia
- ✅ API key từ Google Gemini (https://aistudio.google.com/app/apikey)
- ✅ Cài Flutter (cậu đã có rồi)

### **Setup Nubia:**
1. Mở **Settings** trên Nubia
2. Đi **About Phone** → Chạm nút "Build Number" 7 lần
3. Quay lại, vào **Developer options**
4. Bật **USB Debugging**
5. Cắm USB vào máy tính

---

## 🔌 Kết Nối Nubia & Máy Tính

### **Bước 1: Check Thiết Bị**

Mở PowerShell (hoặc Terminal), chạy:

```bash
adb devices
```

Kết quả sẽ như thế này:

```
List of attached devices:
abc123def456  device
```

✅ Nếu thấy `device`, tức kết nối thành công!  
❌ Nếu không thấy hoặc `unauthorized`, thử bước 2.

### **Bước 2: Cho Phép USB Debugging (Nếu Cần)**

Trên Nubia sẽ hiện dialog:
```
Allow USB Debugging?
```
→ Chạm **Allow** hoặc **Always allow**

Sau đó chạy lại:
```bash
adb devices
```

---

## ✨ Chạy App Trên Nubia (Flutter Run)

### **Bước 1: Mở Terminal**

Vào thư mục dự án:

```bash
cd C:\Users\admin\Desktop\MyProject\AI-Android\lumi_companion
```

### **Bước 2: Cài Dependencies (Nếu Chưa)**

```bash
flutter pub get
```

Chờ tới khi thấy "Got dependencies!"

### **Bước 3: Chạy App**

```bash
flutter run
```

Chờ dòng này xuất hiện:

```
Launching lib/main.dart on ... in debug mode...
```

Chờ app khởi động trên Nubia (2-5 phút lần đầu).

### **Kết Quả:**

Màn hình Nubia sẽ hiển thị:
```
┌─────────────────────────────────┐
│   Lumi Companion v1.0           │
│                                 │
│          [Ảnh Lumi]             │
│                                 │
│   [Hiển thị Lumi] [Chat]        │
└─────────────────────────────────┘
```

✅ Thành công!

---

## 💬 Test Chat Với Lumi

### **Bước 1: Thêm API Key**

1. Trên Nubia, bấm nút **"Thêm API Key"**
2. Dialog hiện lên, dán API key:
   ```
   sk-proj-abc123xyz...
   ```
3. Bấm **"Lưu"**

✅ Sẽ hiện "API Key lưu thành công!"

### **Bước 2: Chat**

1. Bấm **"Chat"**
2. Màn hình chat hiện lên
3. Nhập tin nhắn (ví dụ):
   ```
   Chào Lumi! Cậu tên gì?
   ```
4. Bấm nút gửi (icon paper plane)

### **Bước 3: Đợi Phản Hồi**

Lumi sẽ:
1. Suy nghĩ 2-5 giây (Loading...)
2. Trả lời tin nhắn

Ví dụ tin nhắn:
```
Chào bạn! 💜 Mình là Lumi. Cậu khỏe không? 
Có gì mình có thể giúp cậu không?
```

### **Bước 4: Nghe Giọng Lumi**

1. Bấm icon **🔊** (volume) ở trên cùng bên phải
2. Icon chuyển thành **🔊** (highlighted)
3. Giờ mỗi khi Lumi trả lời, nó sẽ nói tiếng Việt tự động

🎉 **Chúc mừng! Chat thành công!**

---

## 🎮 Test Overlay (Hiển Thị Lumi Nổi)

### **Bước 1: Quay Lại Màn Hình Chính**

1. Bấm nút **< Back** hoặc bấm nút Android Back
2. Về lại màn hình chính

### **Bước 2: Bấm "Hiển Thị Lumi"**

1. Bấm nút **"Hiển Thị Lumi"**
2. Status thay đổi:
   ```
   Lumi đang theo dõi! 👀
   ```

### **Bước 3: Kiểm Tra Overlay**

1. Rời khỏi app Lumi (bấm Home hoặc mở app khác)
2. Cậu sẽ thấy Lumi hiển thị nổi trên màn hình! 💜

### **Bước 4: Ẩn Lumi**

1. Quay lại app Lumi
2. Bấm **"Ẩn Lumi"**
3. Overlay biến mất

✅ Overlay hoạt động!

---

## 🐛 Xử Lý Sự Cố

### **Sự Cố: Flutter Run Không Thấy Thiết Bị**

```bash
# Lệnh:
adb devices
# Kết quả: (empty hoặc offline)
```

**Giải Pháp:**
1. Ngắt cáp USB, chờ 3 giây
2. Cắm lại cáp USB
3. Trên Nubia, cho phép USB Debugging lại
4. Chạy lại: `flutter run`

---

### **Sự Cố: App Crash Khi Vào Chat**

```
E/flutter: [ERROR] ...
```

**Giải Pháp:**
1. API key chưa thêm → Thêm API key trước
2. Internet chưa kết nối → Bật WiFi/4G trên Nubia
3. API key sai → Lấy key mới từ aistudio.google.com

---

### **Sự Cố: TTS Không Nghe Tiếng**

**Giải Pháp:**
1. Kiểm tra volume Nubia (+ button)
2. Kiểm tra toggle 🔊 trong app có bật không
3. Thử nghe audio khác để đảm bảo Nubia có sound

---

### **Sự Cố: Lumi Không Trả Lời**

```
Loading...
(chờ rồi lỗi)
```

**Giải Pháp:**
1. Kiểm tra internet Nubia
2. Kiểm tra API key (copy đầy đủ chưa?)
3. Xem terminal có lỗi gì:
   ```bash
   flutter logs
   ```

---

## 📊 Log & Debug

### **Xem Log Real-time**

```bash
flutter logs
```

Output sẽ hiện:
```
I/flutter: Message sent
I/flutter: Waiting for response...
I/flutter: Response received
```

### **Stop & Restart**

Trong terminal chạy `flutter run`:
- **r** = Reload app (hot reload)
- **R** = Restart app (hot restart)
- **q** = Thoát

---

## 🏗️ Build APK (Lần Sau)

### **Bước 1: Build Release APK**

```bash
cd C:\Users\admin\Desktop\MyProject\AI-Android\lumi_companion
flutter build apk --release
```

Chờ dòng này:
```
Built build/app/outputs/flutter-apk/app-release.apk
```

### **Bước 2: Copy APK vào Nubia**

APK nằm ở:
```
C:\Users\admin\Desktop\MyProject\AI-Android\lumi_companion\build\app\outputs\flutter-apk\app-release.apk
```

2 cách cài:

**Cách 1: Qua ADB**
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

**Cách 2: Copy File Thủ Công**
1. Copy file APK vào Nubia qua cáp USB
2. Mở File Manager trên Nubia
3. Tìm file APK
4. Chạm vào, chọn "Install"

### **Bước 3: Khởi Chạy**

Vào app drawer, tìm "Lumi Companion", chạm để mở.

✅ Xong!

---

## 📝 Checklist Test

| Bước | Mục Tiêu | Status |
|------|----------|--------|
| 1 | Kết nối Nubia qua USB | ⬜ |
| 2 | `adb devices` thấy thiết bị | ⬜ |
| 3 | `flutter run` khởi chạy app | ⬜ |
| 4 | Thêm API key thành công | ⬜ |
| 5 | Chat được với Lumi | ⬜ |
| 6 | Nghe giọng Lumi tiếng Việt | ⬜ |
| 7 | Bấm "Hiển Thị Lumi" | ⬜ |
| 8 | Thấy Lumi nổi trên màn hình | ⬜ |
| 9 | Ẩn Lumi thành công | ⬜ |
| 10 | Toàn bộ tính năng hoạt động | ⬜ |

Khi tất cả ✅ = **TEST THÀNH CÔNG!** 🎉

---

## 🎓 Lệnh Hữu Ích

```bash
# Kiểm tra thiết bị
adb devices

# Khởi chạy app
flutter run

# Xem logs
flutter logs

# Build APK release
flutter build apk --release

# Clean build
flutter clean

# Cài dependencies
flutter pub get

# Phân tích code
flutter analyze

# Cài APK vào Nubia
adb install build/app/outputs/flutter-apk/app-release.apk

# Gỡ app khỏi Nubia
adb uninstall com.example.lumi_companion
```

---

## 💡 Mẹo & Thủ Thuật

1. **Hot Reload:** Bấm **r** trong terminal để reload code mà không cần rebuild (nhanh!)
2. **Hot Restart:** Bấm **R** để restart app (chậm hơn nhưng dùng khi hot reload fail)
3. **Logs:** Dùng `flutter logs` để xem lỗi chi tiết
4. **USB Debugging:** Nếu Nubia "offline", thử ngắt/cắm lại cáp
5. **API Key:** Giữ bí mật, không share qua email/chat

---

## 🎯 Tiếp Theo

Sau khi test xong:

1. ✅ Test thành công → Chuẩn bị build APK lần đầu
2. ✅ Thêm features V1.1 (dragging, animations)
3. ✅ Chia sẻ với bạn bè thử
4. ✅ Lên kế hoạch V2.0 (memory, personality)

---

**Chúc cậu test vui! Good luck! 🍀**

Nếu có vấn đề, check `GEMINI_GUIDE.md` hoặc `AUDIT_REPORT.md` để tìm lời giải!
