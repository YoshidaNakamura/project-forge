# Project Forge: lộ trình tới khi bán (bản 4, 12/12/2026)

Bản 4 thay hẳn bản 3 (06/11). Bản 3 hết hiệu lực: mục tiêu 50 góp ý trước 30/11 thực tế ra 0; mốc 03/12 trôi qua trong đợt gỡ nút thắt; ca 4 bị bỏ theo quyết định của Minh ngày 18/11 (bán 3 ca hiện có, trọn vẹn, không Early Access). Minh hỏi 12/12 00:15: "thế này thì bao giờ release".
Claude không trả phí, không mở tài khoản, không bấm Publish. Mọi việc ra bên ngoài là Minh bấm hoặc Minh nói thẳng với System HP.

## Số người thật lúc viết (nguồn: ô Hiện trạng trên bảng Bộ máy vận hành)
itch 30 ngày tới 11/12: 159 lượt xem, 47 lượt chơi web, 3 lượt tải, 0 góp ý qua form, 0 bình luận. GoatCounter đếm mốc bật từ b103 (itch build 2673496, HP đẩy 11/12 22:4x), chưa có số.

## 1. Còn thiếu gì để bán bản 3 ca
| # | Việc | Ai | Ước | Chờ ai |
|---|---|---|---|---|
| 1 | Người lạ chơi hết game (cổng mục 2) | người thật | 2 tuần đo | NGƯỜI THẬT |
| 2 | Nhạc nền mới (Suno FREE cấm phát hành; Minh 12/12 00:50: KHÔNG mua Suno Pro, nhạc sinh bằng code đã bị chê) | Nhạc người làm, CC0, từ OpenGameArt: Minh nghe và chọn 3–4 bài (danh sách dưới bảng); Asus nhập | Minh 15 phút; Asus 3 giờ | MINH |
| 3 | Chọn chỗ bán: Epic First Run / itch / Steam | Claude soạn so sánh, Minh chọn | Minh 15 phút | MINH, sau cổng |
| 4 | Giá bản 3 ca (đề xuất 5,99 USD, cổng đòi ≥1 người chọn từ 5 USD) | Minh | 5 phút | MINH |
| 5 | Mã hóa PCK + export template riêng (bảo vệ IP trước khi bán). Hiện `encrypt_pck=false` ở mọi preset; khóa phải biên dịch vào template, mà template dựng bằng SCons trong WSL (template web 11/11 dựng trong WSL; Asus không còn WSL từ 05/12) | HP (WSL) + công cụ; Asus kiểm | 6–10 giờ | không |
| 6 | Achievements (chỉ khi chọn Epic First Run). Đã kiểm trên trang chính thức của Epic ngày 05/11: First Run BẮT BUỘC có achievements (docs/store/QUYET-DINH-06-11.md). Lớp trong game đã có: `scripts/app/achievement_tracker.gd` (837eb38), danh sách 13 thành tựu ở `data/achievements.json`, preset có feature `epic_store,epic_achievements`; tracker trơ khi thiếu feature. Còn lại: backend EOS SDK (plugin mã nguồn mở, đọc mã và giấy phép trước), đăng nhập Epic, icon, test; Minh tạo thành tựu trên Dev Portal | Asus + công cụ; Minh 1 giờ 30 | 8–12 giờ | tài khoản Epic (việc 8) |
| 7 | Trang cửa hàng: chữ, 5 ảnh 1920×1080, trailer (trailer cần nhạc mới) | Asus + công cụ | 6–8 giờ | nhạc (việc 2) |
| 8 | Tài khoản cửa hàng, phí 100 USD (Epic hoặc Steam), thuế, tài khoản nhận tiền | Minh | 1 giờ; chờ tới 2 tuần (Epic), 30 ngày (Steam) | MINH |

**Nhạc ứng viên (Muse M-MU1 tìm 12/12 01:4x; Asus đọc lại từng trang OpenGameArt 01:5x: cả 6 trang ghi "License(s): CC0", không trang nào nhắc AI).** CC0 thì không bắt ghi công. Rủi ro còn lại: chưa kiểm được Content ID trên YouTube (có người từng đăng ký nhạc CC0 làm của mình); dò lại trước khi phát hành.
1. Dark Sci-Fi Audio Pack (SRG774), 8 bài, nghe "Sector" và "Airy" trước: https://opengameart.org/content/dark-sci-fi-audio-pack
2. Contemplation (Joth): https://opengameart.org/content/contemplation-0
3. I Do Know (Memoraphile, You're Perfect Studio; CC0 hoặc CC-BY 4.0): https://opengameart.org/content/i-do-know
4. Project Utopia, vòng lặp liền (congusbongus): https://opengameart.org/content/project-utopia-seamless-loop
5. Dark Ambient Drone #2 (Tsorthan Grove), có bản loop: https://opengameart.org/content/dark-ambient-drone-2
6. Low Breeze (Tsorthan Grove), có bản loop: https://opengameart.org/content/low-breeze

## 2. Cổng người thật trước khi trả phí cửa hàng
Giữ cổng Minh chốt 18/11: **≥ 4 người lạ chơi hết** và **≥ 1 người chọn giá từ 5 USD** (form câu 13). Đo hết: mốc `ending` trên GoatCounter, trừ lượt chơi thử của mình; người lạ: form câu 1b/1c. Ngày đọc cổng: **T7 26/12/2026** (2 tuần sau b103).
Chưa qua cổng thì không trả phí ở đâu; đổi kênh tìm người chơi rồi đo thêm 2 tuần (đọc lại 09/01/2027).
Lưu ý khi đọc GoatCounter: bản web là demo ca 1, nên `ending` chỉ đếm người chơi bản đủ 3 ca; với demo, mốc xa nhất đo được là `shift1-filed` và `form-opened`.

## 3. Ngày phát hành đề xuất: **T5 28/01/2027**, kèm điều kiện
- Cổng qua ngày 26/12 → Minh chọn chỗ bán + giá 27/12 → mở tài khoản, trả phí 28/12 → giấy tờ xong khoảng 11/01 → nộp build 14/01 → phát hành 28/01.
- Đến 05/01 phải xong: nhạc mới (việc 2), mã hóa PCK (5); achievements (6) chỉ khi chọn Epic First Run (Epic bản thường đã 100% tới 1 triệu USD, xem store-compare-vi.md 12/12).
- Chọn Steam thì sớm nhất 27/01 (chờ 30 ngày từ lúc trả phí), vẫn kịp 28/01.
- Cổng trượt 26/12 → ngày phát hành lùi theo từng lần đọc cổng, không đặt ngày mới khi chưa có số.

## 4. Dùng hạn mức dư ngay, không chờ người chơi (tuần 30%, Fable 0% lúc 12/12)
1. Mã hóa PCK (việc 5).
2. Achievements: đã kiểm Epic bắt buộc (05/11); việc còn lại là chọn và đọc plugin EOS cho Godot 4.7 (mã, giấy phép), chưa cài (việc 6).
3. Fable: phân tích chọn chỗ bán (Epic First Run / itch / Steam) cho bản 3 ca, để Minh chọn trong 15 phút ngày 27/12.
4. Kiểm luật từng kênh nhận game có AI (r/aigamedev, r/IndieDev, itch Release Announcements, Playtest & Feedback Exchange Jam #11), soạn sẵn bài để Minh tự dán. Đây là việc đổi được số người thật.
5. Nháp trang cửa hàng (việc 7, trừ trailer).
