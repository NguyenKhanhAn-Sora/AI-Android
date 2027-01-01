# 🧪 HƯỚNG DẪN TEST HOẠT CẢM LUMI

## 1. Chuẩn bị môi trường

### Bước 1: Chạy ứng dụng
```bash
cd C:\Users\admin\Desktop\MyProject\AI-Android\lumi_companion
flutter run
```

### Bước 2: Chờ ứng dụng khởi động
- Nếu chưa kết nối thiết bị, hãy kết nối Android qua USB Debugging
- Hoặc chạy trên Android Emulator

## 2. Test các tính năng hoạt cảm

### A. Kiểm tra giao diện chính
✅ **Hiển thị Lumi**: Ảnh nhân vật nên được hiển thị trên màn hình chính
✅ **Nút bật/tắt Overlay**: Có nút "Hiển thị Lumi" / "Ẩn Lumi"
✅ **Nút Chat**: Có nút "Chat" để truy cập ChatScreen
✅ **Thông báo API Key**: Nếu đã lưu, sẽ hiển thị "API Key đã được lưu ✓"

### B. Kiểm tra ChatScreen
1. **Bấm nút "Chat"** trên trang chính
2. **Kiểm tra thanh tiêu đề**:
   - Phải có "💜 Chat với Lumi"
   - Phải có emoji cảm xúc đang thay đổi

3. **Kiểm tra lịch sử chat**:
   - Lời chào ban đầu của Lumi: "Chào bạn! 💜 Mình là Lumi..."
   - Tin nhắn của bạn ở bên phải (màu tím)
   - Tin nhắn của Lumi ở bên trái (màu xám)

4. **Kiểm tra toggle giọng nói**:
   - Bấm icon loa ở góc phải của AppBar
   - Biểu tượng sẽ thay đổi (🔊 -> 🔇)

### C. Test hoạt cảm cảm xúc

1. **Gõ tin nhắn kích hoạt cảm xúc "vui"**:
   ```
   "Cảm ơn Lumi, cậu giúp mình rất nhiều!"
   ```
   - **Kỳ vọng**: Lumi sẽ trả lời với "vui", emoji ở AppBar sẽ thay đổi thành 😊

2. **Gõ tin nhắn kích hoạt cảm xúc "buồn"**:
   ```
   "Mình buồn quá, không biết làm sao"
   ```
   - **Kỳ vọng**: Lumi sẽ trả lời với "buồn", emoji thay đổi thành 😢

3. **Gõ tin nhắn kích hoạt cảm xúc "ngạc nhiên"**:
   ```
   "Wow, thật sao?"
   ```
   - **Kỳ vọng**: Emoji thay đổi thành 😮

4. **Gõ tin nhắn bình thường**:
   ```
   "Hôm nay thời tiết thế nào?"
   ```
   - **Kỳ vọng**: Lumi sẽ trả lời, emoji ở 😐 (trung lập)

### D. Test hoạt cảm chạm vào

1. **Trên trang chính**:
   - Bấm vào ảnh Lumi
   - **Kỳ vọng**: Ảnh sẽ co lại một chút
   - Sẽ có SnackBar: "Chạm vào Lumi! 👋"

2. **Trên ChatScreen**:
   - Nếu có hiển thị Lumi ở phần trên
   - Bấm vào Lumi
   - **Kỳ vọng**: Ảnh sẽ co lại

### E. Test giọng nói (TTS)

1. **Bật giọng nói** (bấm icon loa)
2. **Gõ tin nhắn**:
   ```
   "Xin chào Lumi"
   ```
3. **Kỳ vọng**:
   - Lumi sẽ trả lời
   - Sẽ có tiếng phát từ thiết bị (tiếng Việt)
   - Nếu không có âm thanh, kiểm tra:
     - Âm lượng thiết bị có bật không
     - Quyền TTS có được cấp không

## 3. Test trên trang chính

### Kiểm tra trạng thái Lumi
- **Khi Overlay chưa bật**: "Lumi đang ngủ 💤"
- **Khi bật Overlay**: "Lumi đang theo dõi! 👀"

### Thông tin phiên bản
- Phải hiển thị: "Version 1.0 - Living Character"
- Danh sách tính năng đã hoàn thành

## 4. Xử lý sự cố

### Vấn đề: Flutter analyze có lỗi
**Giải pháp**: 
- Chạy `flutter pub get` lại
- Chạy `flutter clean && flutter pub get`
- Khởi động lại IDE

### Vấn đề: Lumi không hiển thị ảnh
**Kiểm tra**:
- Ảnh PNG đã được copy vào `assets/images/` chưa?
- File đó có tên là gì? (cập nhật trong LumiCharacter)
- pubspec.yaml đã khai báo asset chưa?

### Vấn đề: Giọng nói không phát
**Kiểm tra**:
- Thiết bị có chế độ im lặng không?
- Quyền TTS được cấp chưa?
- Chọn ngôn ngữ `vi-VN` trong TTSService

### Vấn đề: Cảm xúc không thay đổi
**Kiểm tra**:
- Tin nhắn có chứa từ khóa trong `_determineEmotionFromResponse()`?
- Thêm console log để debug (sử dụng `print()`)

## 5. Lệnh hữu ích

```bash
# Chạy ứng dụng
flutter run

# Chạy với hot reload
flutter run -v

# Kiểm tra lỗi
flutter analyze

# Clean project
flutter clean

# Build APK release
flutter build apk --release

# Test trên thiết bị cụ thể
flutter run -d <device_id>

# Liệt kê thiết bị sẵn có
flutter devices
```

## 6. Ghi chú quan trọng

⚠️ **Chưa test hoạt động thực tế**:
- Tất cả code mới được viết
- Cần test trên thiết bị thực Nubia Neo 5 GT
- Có thể có lỗi runtime chưa phát hiện

✅ **Đã kiểm tra**:
- Phân tích code (flutter analyze)
- Cấu trúc project
- Import/export các packages

🔧 **Tiếp theo cần test**:
1. Chạy trên emulator
2. Chạy trên thiết bị thực
3. Kiểm tra hiệu năng hoạt cảm
4. Kiểm tra tích hợp Gemini API
5. Kiểm tra TTS tiếng Việt
