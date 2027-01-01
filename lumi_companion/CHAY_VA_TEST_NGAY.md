# 🎯 HƯỚNG DẪN CÓ TRONG TỰ: CHẠY VÀ TEST LUMI NGAY

## 1️⃣ CHUẨN BỊ (2 PHÚT)

### ✅ Kiểm tra chuẩn bị
```bash
# Mở PowerShell/Terminal
# Chuyển vào thư mục dự án
cd C:\Users\admin\Desktop\MyProject\AI-Android\lumi_companion

# Cài dependencies mới (nếu chưa)
flutter pub get
```

### ⚠️ Yêu cầu:
- Android Emulator đang chạy HOẶC thiết bị Nubia kết nối USB Debugging
- API Key Gemini đã lưu trong ứng dụng
- Ảnh Lumi PNG đã copy vào `assets/images/`

---

## 2️⃣ CHẠY ỨNG DỤNG (1 PHÚT)

### Lệnh chạy:
```bash
flutter run
```

### Chờ:
- Biên dịch code (~30-60 giây)
- Cài APK vào device (~10-20 giây)
- Khởi động ứng dụng (~5 giây)

### Kỳ vọng:
✅ Ứng dụng mở lên
✅ Thấy HomePage với ảnh Lumi
✅ Nút "Hiển thị Lumi" hoạt động

---

## 3️⃣ TEST TÍNH NĂNG (5 PHÚT)

### ✨ Test 1: HomePage
```
1. Ứng dụng mở lên
2. Thấy ảnh Lumi ở giữa
3. Thấy text "Lumi đang ngủ 💤"
4. Có 2 nút: "Hiển thị Lumi" + "Chat" / "Thêm API Key"
5. Có thông tin version
```
✅ **Kết quả mong muốn**: Giao diện tiếng Việt, ảnh Lumi hiển thị

---

### 👋 Test 2: Chạm vào Lumi
```
1. Ở HomePage
2. Bấm vào ảnh Lumi
3. Quan sát hành động
```
✅ **Kết quả mong muốn**:
- Ảnh co lại một chút
- SnackBar hiển thị "Chạm vào Lumi! 👋"

---

### 💬 Test 3: Mở ChatScreen
```
1. Bấm nút "Chat" (hoặc "Thêm API Key" nếu chưa)
2. Chờ chuyển sang ChatScreen
3. Quan sát giao diện
```
✅ **Kết quả mong muốn**:
- AppBar có: "💜 Chat với Lumi" + emoji cảm xúc
- Lời chào từ Lumi: "Chào bạn! 💜..."
- Phần nhập tin nhắn ở dưới
- Nút icon loa ở góc phải

---

### 😊 Test 4: Phát hiện Cảm xúc
```
1. ChatScreen
2. Gõ tin nhắn kích cảm xúc:
   - "Cảm ơn, bạn giúp mình rất tốt!" (vui)
   - "Mình buồn quá" (buồn)
   - "Wow, thật sao?" (ngạc nhiên)
3. Quan sát emoji ở AppBar
```
✅ **Kết quả mong muốn**:
- Emoji thay đổi theo nội dung:
  - "tốt/vui" → 😊 (vàng)
  - "buồn/xin lỗi" → 😢 (xanh)
  - "wow/thật sao" → 😮 (hồng)

---

### 🔊 Test 5: Giọng Nói Tiếng Việt
```
1. ChatScreen
2. Bấm icon loa ở AppBar (chuyển sang ON)
3. Gõ: "Xin chào Lumi"
4. Bấm gửi
5. Nghe kỹ
```
✅ **Kết quả mong muốn**:
- Nghe Lumi nói tiếng Việt
- Phát âm rõ ràng
- Nếu không nghe: kiểm tra âm lượng device

---

## 4️⃣ KIỂM TRA HOẠT CẢM

### 🫁 Hoạt cảm Thở (Idle)
```
1. ChatScreen
2. Để Lumi 5 giây không chat
3. Quan sát
```
❓ **Kỳ vọng**: Ảnh Lumi to/nhỏ từ từ (nếu có hiển thị Lumi)

---

### ✨ Hoạt cảm Cảm xúc
```
1. Mỗi khi bạn gữi tin nhắn
2. Lumi phản ứng
3. Emoji thay đổi
```
✅ **Kết quả mong muốn**: Emoji và màu sắc khác nhau

---

## 5️⃣ GIAO DIỆN TIẾNG VIỆT

### Kiểm tra tất cả text:
```
✅ Button: "Gửi" / "Chat" / "Ẩn Lumi" / "Hiển thị Lumi"
✅ Placeholder: "Nói với Lumi..."
✅ AppBar: "💜 Chat với Lumi"
✅ Message: Toàn tiếng Việt
```

---

## ❌ NẾU CÓ LỖI

### Lỗi 1: Ứng dụng không chạy
```bash
# Chạy lệnh này:
flutter clean
flutter pub get
flutter run -v
```

### Lỗi 2: Ảnh Lumi không hiển thị
```
Kiểm tra:
1. Ảnh PNG đã copy vào assets/images/?
2. Tên file đúng chưa?
3. Cập nhật path trong LumiCharacter chưa?
```

### Lỗi 3: Giọng nói không phát
```
Kiểm tra:
1. Âm lượng device bật chưa?
2. Chế độ im lặng (mute) chưa?
3. Ngôn ngữ device là Tiếng Việt chưa?
```

### Lỗi 4: API Key lỗi
```
Kiểm tra:
1. API Key đúng chưa?
2. Từ https://aistudio.google.com/app/apikey?
3. Copy đúng không có dấu cách?
```

---

## 📊 DANH SÁCH KIỂM TRA

| Chức năng | Status | Ghi chú |
|-----------|--------|---------|
| Ứng dụng mở được | [ ] | Chạy `flutter run` |
| HomePage hiển thị | [ ] | Thấy ảnh Lumi |
| Chạm Lumi phản ứng | [ ] | Ảnh co lại |
| ChatScreen mở | [ ] | Chuyển sang chat |
| Lumi chào hỏi | [ ] | Thấy tin nhắn đầu |
| Cảm xúc thay đổi | [ ] | Emoji thay đổi |
| Giọng Việt phát | [ ] | Nghe tiếng nói |
| UI tiếng Việt | [ ] | Tất cả text Việt |

---

## 📞 HOTLINE HỖ TRỢ

Nếu gặp vấn đề:

1. **Đọc file này lại** - Chắc chắn kiểm tra "NẾU CÓ LỖI"
2. **Xem TEST_HOAT_CAM_VIET.md** - Hướng dẫn chi tiết hơn
3. **Chạy flutter analyze** - Kiểm tra lỗi code
4. **Chạy flutter clean + pub get** - Reset project

---

## 🎯 SỰ KIỆN SAU THÀNH CÔNG

Khi test xong thành công:
1. ✅ Báo lại kết quả
2. ✅ Chúng ta sẽ làm Bước 3: Memory & Personality
3. ✅ Thêm SQLite, lưu ký ức, phát triển tính cách

---

## ⏱️ THỜI GIAN DỰ KIẾN

- Chuẩn bị: 2 phút
- Chạy: 2 phút
- Test: 5 phút
- **Tổng cộng: ~10 phút**

---

## 📌 NHẮC NHỞ QUAN TRỌNG

🔴 **Chưa test trên device thực** - Có thể có lỗi runtime
⚠️ **Cần kiểm tra trước chạy** - Ảnh, API Key, device
✅ **Code đã kiểm tra thành công** - flutter analyze 0 lỗi

---

## 🎉 TIẾP THEO

Sau khi test xong ✅, chúng ta sẽ:

**Bước 3: Memory & Personality**
- Lưu ký ức (SQLite)
- Phát triển tính cách
- Nhớ sở thích

🎯 Thời gian: 2-3 giờ
📊 Độ khó: Trung bình

---

**Sẵn sàng? Hãy chạy: `flutter run` 🚀**

Good luck! 💜
