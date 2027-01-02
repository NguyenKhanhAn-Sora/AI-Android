# Bàn giao dự án Lumi AI

> Cập nhật: 02/01/2027. Đây là ảnh chụp trạng thái tại thời điểm bàn giao; kiểm tra lại Git và mã nguồn trước khi tiếp tục. Tài liệu này không chứa khóa, token, mật khẩu hay nội dung hội thoại riêng tư.

## 1. Mục tiêu

Lumi AI là trợ lý đồng hành Android do người dùng tự thiết kế, ưu tiên giao diện và hội thoại tiếng Việt. Nhân vật cần hiện nổi trên ứng dụng khác, có thể tương tác, trò chuyện, biểu lộ cảm xúc và hỗ trợ các chức năng thiết thực như lời nhắc.

Thiết bị mục tiêu là Nubia Neo 5 GT, Android 16/API 36. Không yêu cầu root. Tương lai người dùng muốn có nhiều ngoại hình để lựa chọn, nhưng hiện chưa yêu cầu triển khai kho model hay chức năng import.

## 2. Yêu cầu và giới hạn quan trọng

- Ưu tiên giải pháp **miễn phí**, không tự bật thanh toán, mua model hoặc dịch vụ. Gemini có hạn mức miễn phí tùy thời điểm/tài khoản; không hứa mọi lượt gọi đều miễn phí.
- Giao diện tiếng Việt, hiện đại, chuyên nghiệp; người dùng thích tông tím tối. Các nút chọn chỉ đổi màu, không hiện dấu tick làm thay đổi kích thước.
- Không phô bày công nghệ phía sau trong giao diện nhập/sửa API key. Vẫn phải giải thích trung thực việc dữ liệu được gửi đi và xin chấp thuận khi cần.
- **Không tự đọc API key, dữ liệu chat hoặc thông tin riêng tư trên thiết bị; không tự gửi Gemini, thu âm giọng thật, tạo lời nhắc/báo thức thử.** Người dùng tự thao tác kiểm thử những việc đó.
- Trước **mỗi lần cài đè APK lên điện thoại**, xin phép rõ ràng và cảnh báo phiên Lumi sẽ dừng, bản nháp chưa gửi có thể mất. Không gỡ ứng dụng, xóa dữ liệu hay tự cấp quyền. Sự đồng ý lần trước không áp dụng cho lần sau.
- Không đưa bí mật hoặc nội dung chat vào mã nguồn, log, tài liệu hay hệ thống bên thứ ba. Không yêu cầu người dùng gửi API key.
- Người dùng từng muốn tạm dừng tính năng mới để tập trung giao diện và hoạt ảnh. Không tự mở rộng phạm vi. Trước đây người dùng không muốn liên tục cập nhật tài liệu Markdown cũ; file bàn giao này là yêu cầu cụ thể.

## 3. Kiến trúc hiện tại

- Dự án Flutter nằm tại [`lumi_companion/`](lumi_companion/). Flutter phụ trách giao diện, hồ sơ, chat, quản lý trạng thái và một phần xử lý hội thoại; Kotlin phụ trách tích hợp Android.
- `OverlayService` là foreground service dùng `WindowManager` và `TYPE_APPLICATION_OVERLAY`. Cửa sổ nổi thực sự là **native Android**, không phải widget Flutter trong màn hình chính. Khung chat nổi có `FlutterEngine`/`FlutterView` riêng.
- `VoiceConversationService` là foreground service micro. Đối thoại dùng Android `SpeechRecognizer` → Dart/Gemini → Android TTS → tiếp tục nghe; dừng và xử lý lỗi theo vòng đời service. Chế độ nghe câu gọi dùng Sherpa-ONNX trên thiết bị và chỉ bật theo lựa chọn của người dùng.
- [`main.dart`](lumi_companion/lib/main.dart) có entrypoint ứng dụng chính, chat nổi và voice headless. Flutter/native giao tiếp qua `MethodChannel`; [`MainActivity.kt`](lumi_companion/android/app/src/main/kotlin/com/example/lumi_companion/MainActivity.kt) xử lý channel chính.
- Gemini được gọi trực tiếp từ app qua `google_generative_ai`; **không có backend NestJS hiện tại**. API key dùng `flutter_secure_storage`; hồ sơ và lịch sử hội thoại dùng SQLite qua `sqflite`. Ký ức hiện là phần tổng hợp theo quy tắc từ lịch sử, không nên mô tả như hệ trí nhớ dài hạn hoàn chỉnh.
- Lời nhắc có SQLite và scheduler Android riêng, dùng `AlarmManager`, notification và receiver. Báo thức được chuyển sang ứng dụng Đồng hồ qua Android intent, không phải lịch báo thức tự lưu của Lumi.
- Flutter chat có đường TTS riêng trong [`tts_service.dart`](lumi_companion/lib/services/tts_service.dart); voice overlay dùng Android TTS trong `VoiceConversationService`. Không mặc định coi hai đường này là một.
- Phân tích/chụp màn hình, đặc quyền hệ thống như trợ lý cài sẵn của nhà sản xuất và khả năng tự chọn nhiều model **chưa được triển khai**.

## 4. Chức năng đã có

### Giao diện và khởi động

- Tên hiển thị **Lumi AI**, icon riêng; màn hình chờ có ảnh Lumi, tông tối và hoạt ảnh xuất hiện nhẹ, không thêm thời gian chờ giả.
- Luồng: cá nhân hóa → nhập API key nếu chưa có → dashboard. Có lựa chọn xưng hô tự nhập; người đã có key không phải nhập lại. Nhập key hiện chỉ kiểm tra không rỗng, không tự xác thực qua mạng.
- Dashboard thiết kế lại, không hiện banner DEBUG, thông tin phiên bản hay thông báo key đã lưu. Có mục đổi key trong cài đặt và các lối vào chat, nhân vật nổi, lời nhắc, cảm xúc và thông tin thiết bị.
- `TONG_KET_VIET.md` và nhiều tài liệu cũ có trạng thái đã lỗi thời; không dùng làm nguồn chân lý.

### Chat, voice và ngữ cảnh

- Overlay kéo thả, lưu vị trí, chạm mở menu chat/đối thoại, có nút ẩn. Chat nổi hỗ trợ bàn phím, Back/thu nhỏ và giữ bản nháp trong vòng đời engine.
- Chat, giọng nói tiếng Việt, lịch sử SQLite, hồ sơ và ngữ cảnh pin/giờ đã có. Wake word “Lumi”/“Lumi ơi” chỉ chạy khi bật chủ động, có thông báo và nút dừng; kết quả thực tế phụ thuộc thiết bị, tiếng ồn và dịch vụ nhận dạng.
- Sau câu gọi, người dùng đợi Lumi đáp rồi mới nói yêu cầu. Nhận câu gọi được xử lý trên máy; nhận dạng tiếng nói sau đó có thể dùng dịch vụ trực tuyến, còn nội dung/ngữ cảnh cần thiết được gửi tới Gemini. Có thể tiêu hạn mức.
- Trong wake mode, nút Dừng đối thoại trả micro về chế độ chờ câu gọi; tắt chế độ nghe riêng sẽ dừng hẳn. Tránh để wake detector, SpeechRecognizer và TTS tranh micro.
- Người dùng đã xác nhận một số luồng chat nổi, bàn phím, wake word và báo thức ở các bản trước. Điều đó **không chứng minh** toàn bộ thay đổi Iki mới hoạt động trên máy.

### Báo thức và lời nhắc

- Báo thức voice yêu cầu làm rõ/xác nhận trước khi mở ứng dụng Đồng hồ. Với báo thức một lần, chỉ chuyển khi ngày yêu cầu tương ứng lần xuất hiện tiếp theo của giờ đó; không khẳng định đã lưu chỉ vì intent mở thành công.
- Lời nhắc có thể tạo bằng voice sau xác nhận hoặc tạo thủ công từ danh sách. Có xem, xóa có xác nhận, sửa nội dung, ngày/giờ và tần suất: một lần, mỗi ngày hoặc các thứ được chọn; các thứ tiếp tục lặp mỗi tuần.
- Lời nhắc một lần đã thông báo được giữ cho tới khi người dùng chọn **Đã xong**; **Nhắc lại 10 phút** hoãn lượt đó. Đây là cách thực tế đã thống nhất, không phải xóa ngay khi notification vừa xuất hiện.
- Lịch lặp dùng bản ghi lịch cha và lượt thông báo con. Đã xong/xóa lượt con không xóa lịch cha; sửa nội dung lịch cha áp dụng cho các lượt tương lai, không tự sửa lượt đã thông báo/đang hoãn.
- Có chế độ nhắc yên lặng bật/tắt thủ công; không tự theo dõi game/cuộc gọi. Có xử lý quyền nhắc đúng giờ, quyền thông báo và khôi phục lịch. Android/OEM có thể ảnh hưởng thời điểm hoặc cách hiển thị.

## 5. Hoạt ảnh Iki: quyết định và trạng thái mới nhất

Người dùng tự tạo model bằng **Iki**, giữ nguyên ngoại hình Lumi và đặt tài nguyên trong [`assets/Lumi-Animation/`](lumi_companion/assets/Lumi-Animation/). Đây là định dạng `.iki`, **không phải Live2D Cubism** (`.moc3`). Không cần Cubism SDK để chạy model này.

- [`lumi.iki`](lumi_companion/assets/Lumi-Animation/lumi.iki) là JSON chứa texture nhúng; model có 11 biểu cảm, 12 motion và 3 loop riêng, cộng Idle. Các PNG, bản nháp và script trong cùng thư mục là tài nguyên người dùng/nguồn làm model: **giữ nguyên**, không dọn/xóa tùy tiện.
- Runtime [`@ikijs/engine`](https://github.com/zeikar/iki) và `@ikijs/format` dùng MIT; phải giữ thông báo bản quyền/giấy phép kèm bản phân phối. Giấy phép runtime không tự cấp quyền với artwork hoặc model của bên khác.
- `iki_runtime/package.json` ghim engine `0.18.1`, format `0.21.0`, esbuild `0.28.2`; có lockfile. `src/player.js` được bundle thành `android/app/src/main/assets/iki/player.js`; `index.html` và `LICENSE.txt` nằm cạnh bundle.
- `IkiCharacterView.kt` dùng WebView/WebGL2 trong suốt, tải HTML, JavaScript và model từ tài nguyên cục bộ thông qua host ảo `https://lumi.local`; host này là định tuyến nội bộ, không phải dịch vụ bên ngoài. Chặn các request không thuộc tài nguyên cho phép; cho phép `data:` để giải mã texture nhúng. Nếu khởi tạo lỗi, app báo lỗi và dùng ảnh PNG cũ.
- `OverlayService.kt` gắn renderer vào cửa sổ nổi, giữ thao tác kéo/chạm và mở bảng **Hoạt ảnh**. Bảng cho thử toàn bộ biểu cảm, motion và loop. Model gốc không bị thay đổi.
- Người dùng thấy hai động tác vẫy tay chưa đẹp: `WaveR`/`WaveL` **chỉ được chọn thủ công**, không đưa vào danh sách AI tự chọn.
- Idle của Iki cung cấp chớp mắt, hơi thở, chuyển động nhẹ và physics. Trạng thái nghe/suy nghĩ/nói của **voice native** được nối tới Iki. Miệng đang dùng dao động mô phỏng khi TTS đang phát, **không phải lip-sync theo âm lượng hay từng âm**.
- Với voice thông thường, Gemini được yêu cầu trả JSON `text`, `expression`, `motion` trong **chính lượt trả lời hiện có**, không gọi thêm lượt AI riêng. Metadata được kiểm tra whitelist, tách khỏi nội dung nói/lưu và áp dụng khi TTS bắt đầu. Điều này có thể dùng thêm token, chọn sai cảm xúc hoặc lỗi nếu API không trả đúng schema.
- Giải pháp hiện chọn một biểu cảm/motion cho **mỗi lượt trả lời**, không điều khiển ngữ nghĩa theo từng câu theo thời gian thực. Các luồng báo thức/nhắc việc có câu trả lời riêng. Chat chữ và Flutter TTS trong app chưa được nối đầy đủ với hệ biểu cảm Iki theo ngữ cảnh; đừng tuyên bố đã hỗ trợ.
- Các lựa chọn thủ công:
  - Biểu cảm: `smile`, `laugh`, `wink`, `angry`, `sad`, `surprised`, `shy`, `nervous`, `relieved`, `smug`, `unimpressed`, và dừng biểu cảm.
  - Motion: `Nod`, `Shake`, `Tilt`, `Flinch`, `Bounce`, `Droop`, `Wink`, `Giggle`, `Bow`, `TurnAway`, `WaveR`, `WaveL`.
  - Loop: `Idle`, `Listening`, `Thinking`, `Swaying`.

## 6. File cần biết

### Các file đang sửa, chưa commit tại thời điểm bàn giao

- [`OverlayService.kt`](lumi_companion/android/app/src/main/kotlin/com/example/lumi_companion/overlay/OverlayService.kt): gắn Iki, fallback PNG, menu/bảng hoạt ảnh, kéo thả và lifecycle overlay/chat.
- [`VoiceConversationService.kt`](lumi_companion/android/app/src/main/kotlin/com/example/lumi_companion/overlay/VoiceConversationService.kt): nhận metadata và chuyển trạng thái nghe/suy nghĩ/nói, bắt đầu/kết thúc TTS.
- [`gemini_service.dart`](lumi_companion/lib/services/gemini_service.dart): cấu hình JSON schema tùy chọn cho voice, tách lời nói khỏi metadata.
- [`voice_conversation.dart`](lumi_companion/lib/services/voice_conversation.dart): chuyển metadata sang native, giữ đường lưu/đọc nội dung sạch và luồng nhắc việc/báo thức.
- [`pubspec.yaml`](lumi_companion/pubspec.yaml): khai báo riêng `lumi.iki` để đóng gói.
- [`voice_conversation_test.dart`](lumi_companion/test/voice_conversation_test.dart): kiểm thử phân tách metadata và hồi quy voice.

### File/thư mục mới chưa được Git theo dõi

- [`IkiCharacterView.kt`](lumi_companion/android/app/src/main/kotlin/com/example/lumi_companion/overlay/IkiCharacterView.kt): WebView, định tuyến tài nguyên, bridge và xử lý lỗi.
- [`android/app/src/main/assets/iki/`](lumi_companion/android/app/src/main/assets/iki/): HTML, bundle runtime và giấy phép Iki.
- [`iki_runtime/`](lumi_companion/iki_runtime/): nguồn JavaScript, dependency manifest/lockfile, lệnh build và test model. `node_modules/` là dependency cục bộ bị ignore, không phải source để commit.
- [`animated_reply.dart`](lumi_companion/lib/models/animated_reply.dart) và [`animated_reply_test.dart`](lumi_companion/test/animated_reply_test.dart): parse/validate câu trả lời có hoạt ảnh.
- [`assets/Lumi-Animation/`](lumi_companion/assets/Lumi-Animation/): model và tài nguyên do người dùng cung cấp. Hiện chỉ `lumi.iki` được khai báo đóng gói qua Flutter; cả thư mục vẫn chưa được Git theo dõi.
- Tại gốc còn có `chat.json` chưa được theo dõi, không thuộc thay đổi Iki. **Không đọc, chỉnh sửa, gửi đi hoặc commit tự động**; có thể chứa dữ liệu riêng tư. Không dùng `git add .` một cách mù quáng.

### Các điểm vào hiện có

- UI: [`setup_screen.dart`](lumi_companion/lib/screens/setup_screen.dart), [`api_key_setup_screen.dart`](lumi_companion/lib/screens/api_key_setup_screen.dart), [`lumi_home_dashboard.dart`](lumi_companion/lib/widgets/lumi_home_dashboard.dart), [`lumi_splash_screen.dart`](lumi_companion/lib/widgets/lumi_splash_screen.dart).
- Chat: [`chat_screen.dart`](lumi_companion/lib/screens/chat_screen.dart), [`overlay_chat_screen.dart`](lumi_companion/lib/screens/overlay_chat_screen.dart), [`database_service.dart`](lumi_companion/lib/services/database_service.dart), [`memory_service.dart`](lumi_companion/lib/services/memory_service.dart).
- Câu gọi: [`WakeWordDetector.kt`](lumi_companion/android/app/src/main/kotlin/com/example/lumi_companion/overlay/WakeWordDetector.kt), tài nguyên `android/app/src/main/assets/wake_word/` và `android/app/build.gradle.kts` (Sherpa-ONNX).
- Lời nhắc: [`reminder_list_screen.dart`](lumi_companion/lib/widgets/reminder_list_screen.dart), [`reminder_service.dart`](lumi_companion/lib/services/reminder_service.dart), [`ReminderScheduler.kt`](lumi_companion/android/app/src/main/kotlin/com/example/lumi_companion/reminder/ReminderScheduler.kt), `ReminderStore.kt`, `ReminderReceiver.kt`.
- Widget nhân vật Flutter cũ và `animation_service.dart` vẫn tồn tại; sửa chúng không tự thay đổi overlay native.

## 7. Kiểm thử, build và cài đặt gần nhất

- Build APK debug thành công; APK chứa model `.iki`, HTML, JavaScript runtime và giấy phép. APK ở `lumi_companion/build/app/outputs/flutter-apk/app-debug.apk`.
- Đã chạy **21 test Flutter** liên quan `animated_reply`, `voice_conversation`, `overlay_chat`: đạt. Phân tích Dart các file thay đổi: không có lỗi. Đây là test giả lập/mock, không chứng minh Android overlay hay API thật.
- `npm test` đạt: model được runtime đọc và nhận các ID biểu cảm/motion/loop. Trình duyệt desktop trên máy chạy model qua server chỉ-lắng-nghe-localhost, kiểm tra các lệnh và quan sát ảnh; server kiểm thử đã dừng.
- Bản debug đã được **người dùng đồng ý riêng** cho cài, cài thành công và đối chiếu trùng APK đã build. Hai lần thử truyền trước đó gặp lỗi ADB/EOF, sau kiểm tra kết nối đã cài thành công. Không gỡ app hoặc xóa dữ liệu.
- **Chưa có xác nhận người dùng về việc bản Iki chạy đúng trên Nubia.** Không tự mở micro, gửi Gemini hay thao tác nội dung thật để kiểm thử. Biểu mẫu xin phản hồi kiểm thử sau khi cài đã bị hủy; không suy đoán đó là xác nhận thành công hay thất bại.
- Cảnh báo build có sẵn: plugin `flutter_tts` dùng Kotlin Gradle Plugin; không đồng nghĩa build thất bại. API/SDK Gemini và hỗ trợ JSON schema với tài khoản/model thực tế chưa được xác minh trong lượt này.

## 8. Việc còn dở, rủi ro và bước tiếp theo

1. Nhờ người dùng **tự kiểm tra** trên điện thoại: bật Lumi nổi, chạm nhân vật → **Hoạt ảnh**, thử trong suốt, chớp mắt, kéo thả, menu, các biểu cảm/motion và hai vẫy tay thủ công. Sau đó, nếu người dùng chủ động muốn, thử voice và mô tả kết quả. Không tự ghi âm/gửi tin nhắn.
2. Xác minh WebView/WebGL2 trong overlay thực tế trên Android 16, kể cả khi thay đổi hướng, ẩn/hiện, chơi game, ứng dụng khác chiếm micro, dừng service, nền trong suốt, pin/nhiệt và hiệu năng. Browser desktop không thay thế test thiết bị. Nếu lỗi, xử lý nguyên nhân và xin phép lại trước mỗi lần cài APK mới.
3. Kiểm tra Gemini chọn biểu cảm theo ngữ cảnh thật, schema tương thích và không lộ metadata trong text/lịch sử/TTS. Lỗi hoặc JSON không hợp lệ hiện có thể kết thúc phiên voice với thông báo lỗi. Không dùng key hoặc nội dung của người dùng để tự kiểm thử.
4. Kiểm tra độ tự nhiên: hiện miệng dao động giả lập, biểu cảm áp dụng theo lượt, và wave không tự phát. Chỉ thay đổi chiến lược/lip-sync sau khi thống nhất; không hứa đồng bộ từng âm khi chưa có dữ liệu âm thanh phù hợp.
5. Nếu người dùng muốn trạng thái/cảm xúc tự động cả trong chat chữ hoặc Flutter TTS, cần kết nối đường đó riêng và kiểm thử; hiện chưa hoàn tất. Tránh phá chat, lời nhắc, wake word hoặc hành vi cấp quyền.
6. Rà soát vòng đời renderer và khả năng báo lỗi lệnh: lệnh JavaScript gửi qua `evaluateJavascript` hiện không kiểm tra kết quả từng lệnh; hành vi khi WebView bị hệ thống hủy hoặc tài nguyên bị thu hồi cần kiểm thử thực tế.
7. Tương lai nhiều ngoại hình: cần thiết kế lựa chọn, vòng đời và bản quyền model theo yêu cầu cụ thể. Không suy diễn mọi model Iki hoặc model Live2D khác đều tương thích. Nếu sau này dùng Cubism, xem giấy phép SDK/model riêng, bao gồm điều kiện ứng dụng có thể mở rộng.
8. Giữ nguyên thay đổi chưa commit và tài nguyên của người dùng. Không tự commit, revert hoặc dọn các file chưa rõ nguồn gốc.

## 9. Lệnh hữu ích trên máy Windows

Trong `lumi_companion` (nếu `flutter` chưa có trên PATH, Flutter từng được dùng tại `F:\Code\Flutter\flutter\bin\flutter.bat`):

```powershell
flutter test test\animated_reply_test.dart test\voice_conversation_test.dart test\overlay_chat_test.dart
flutter build apk --debug
```

Trong `lumi_companion\iki_runtime`:

```powershell
npm test
npm run build
```

Nếu dependency runtime chưa có, cài theo lockfile bằng `npm ci` trước khi build/test. Sau khi đổi nguồn runtime, phải rebuild bundle rồi build lại APK. Các lệnh build/test không được tự dùng API key thật, dữ liệu chat thật hoặc tạo lời nhắc thật.

Môi trường từng dùng ADB tại `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`. Kiểm tra đúng thiết bị trước mọi thao tác; chỉ cài khi đã có đồng ý cụ thể và không xóa dữ liệu.
