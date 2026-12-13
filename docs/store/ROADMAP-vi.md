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
| 3 | Chỗ bán: **ĐÃ CHỌN Epic Games Store, bản thường (không First Run)** — Minh 12/12 11:40, theo so sánh store-compare-vi.md (Epic thường giữ 100% tới 1 triệu USD/năm; không độc quyền) | Minh | xong | XONG |
| 4 | Giá: **3,99 USD** (Minh 13/12 22:24 ở phiên Asus: "hạ giá 3.99 đô"; có giảm giá ra mắt nữa không: chưa quyết). Trước đó: 4,99 USD, giảm giá ra mắt còn 3,99 USD — Minh 12/12 11:40, theo đề xuất Muse M-PR1 (giả thuyết, 65%; store-compare-vi.md mục Giá). Cổng 26/12 "≥1 người chọn giá từ 5 USD" đổi thành "≥1 người chọn giá từ 4,99 USD" | Minh | xong | XONG |
| 5 | Mã hóa PCK: **BỎ** (Minh 12/12 12:23). Lý do: README của gore (https://github.com/figurophobia/gore) ghi "The Godot exporter embeds the 256 bit pack key inside the game binary", tự dò ra khóa AES, đã thử trên 4.7.1; "almost every commercial Godot game ships unencrypted" (Grok Bot G-PCK1, Asus đọc README). Script dựng template đã chạy thử thật (Grok Build GB-PCK1) để ở nhánh claude/pck-template, dùng lại nếu sau này cần (PR godot #115723 còn mở) | — | 0 giờ | BỎ |
| 6 | Achievements: **KHÔNG làm cho bản phát hành** — Epic bản thường không bắt buộc (chỉ bắt với First Run hoặc khi game có achievements ở cửa hàng PC khác; requirements-overview, đọc 12/12). Lớp trong game (tracker, 13 thành tựu) giữ nguyên, trơ khi thiếu feature. Nhánh claude/eos-backend (backend + test, Grok Build) giữ lại, không gộp; Copilot lưu ý: cần SDK thật mới dùng được | — | 0 giờ | BỎ |
| 7 | Trang cửa hàng: chữ, 5 ảnh 1920×1080, trailer (trailer cần nhạc mới) | Asus + công cụ | 6–8 giờ | nhạc (việc 2) |
| 8 | Tài khoản cửa hàng, phí 100 USD (Epic hoặc Steam), thuế, tài khoản nhận tiền | Minh | 1 giờ; chờ tới 2 tuần (Epic), 30 ngày (Steam) | MINH |

**Minh nghe và chọn 12/12 12:00 (lời Minh):**
- DUYỆT: "Airy" (Dark Sci-Fi Audio Pack) — "có mỗi airy là hợp, các track khác đều có tạp âm, hoặc là quá ngắn, hoặc là không gợi nên cảm giác gì".
- DUYỆT: Dark Ambient Drone #2 — "bài này được, duyệt".
- DUYỆT: Contemplation — "bí ẩn, chậm một cách đáng sợ, thú vị, duyệt".
- DUYỆT: I Do Know — "có vẻ rất hợp khi nhân vật chính bắt đầu suy luận và kết nối mọi thứ lại với nhau được, hoặc như 1 màn trước khi đánh boss, hay, sắc thái đỉnh, duyệt".
- CHƯA QUYẾT: Low Breeze — "nghe thú vị, thay vì bí ẩn thì có chút vui vẻ mới lạ, để ở sảnh chờ hoặc đâu đó khác tùy chọn, tôi chưa quyết".
- LOẠI: Project Utopia — "chẳng nghe thấy gì sau vài giây đầu có tiếng string".

**Nhạc ứng viên (Muse M-MU1 tìm 12/12 01:4x; Asus đọc lại từng trang OpenGameArt 01:5x: cả 6 trang ghi "License(s): CC0", không trang nào nhắc AI).** CC0 thì không bắt ghi công. Rủi ro còn lại: chưa kiểm được Content ID trên YouTube (có người từng đăng ký nhạc CC0 làm của mình); dò lại trước khi phát hành.
1. Dark Sci-Fi Audio Pack (SRG774), 8 bài, nghe "Sector" và "Airy" trước: https://opengameart.org/content/dark-sci-fi-audio-pack
2. Contemplation (Joth): https://opengameart.org/content/contemplation-0
3. I Do Know (Memoraphile, You're Perfect Studio; CC0 hoặc CC-BY 4.0): https://opengameart.org/content/i-do-know
4. Project Utopia, vòng lặp liền (congusbongus): https://opengameart.org/content/project-utopia-seamless-loop
5. Dark Ambient Drone #2 (Tsorthan Grove), có bản loop: https://opengameart.org/content/dark-ambient-drone-2
6. Low Breeze (Tsorthan Grove), có bản loop: https://opengameart.org/content/low-breeze

## 2. Cổng người thật trước khi trả phí cửa hàng
**Cổng (Minh chốt 12/12 12:44, "Theo đề xuất"; thay cổng 18/11):** (1) **≥ 4 người lạ nộp xong ca 1** trên demo web: mốc `shift1-filed` trên GoatCounter, trừ lượt của mình; (2) **≥ 1 người lạ chơi bản đủ 3 ca tới đoạn kết**: một mã `FRG-` hợp lệ trong form (mã hiện ở thẻ ký kết cuối game; đếm bằng `python tools/check_completion_code.py --csv`), không cần sửa code; (3) **≥ 1 người chọn giá từ 3,99 USD** (form câu 13; đổi từ 4,99 ngày 14/12 00:2x theo giá Minh chốt 13/12 22:24, Asus tự đổi theo gợi ý của HP, chờ Minh xác nhận; Asus rà 14/12 00:55: câu 13b trên form hỏi "bản 5 ca" và lựa chọn là 0 / dưới 5 / 5–10 / trên 10 USD, nên KHÔNG đo được "từ 3,99"; nháp câu thay ở form-beta-paste.md, chờ Minh). Bản đủ phát cho khoảng 10 người lạ qua khóa tải itch (bản KHÔNG phải store build, vì store build không hiện mã và form: `main.gd` `_shift_one_code_lines`, `SettingsService.store_build()`). Chi tiết hai phương án: gate-2612-options-vi.md. Người lạ: form câu 1b/1c. Ngày đọc cổng: **T7 26/12/2026**.
Chưa qua cổng thì không trả phí ở đâu; đổi kênh tìm người chơi rồi đo thêm 2 tuần (đọc lại 09/01/2027).
Lưu ý khi đọc GoatCounter: bản web là demo ca 1, nên `ending` chỉ đếm người chơi bản đủ 3 ca; với demo, mốc xa nhất đo được là `shift1-filed` và `form-opened`.

## 3. Ngày phát hành đề xuất: **T5 28/01/2027**, kèm điều kiện
- Chỗ bán (Epic thường) và giá (3,99 từ 13/12; trước là 4,99, ra mắt 3,99) đã chốt. Cổng qua ngày 26/12 → mở tài khoản Epic, trả phí 100 USD 28/12 → giấy tờ xong khoảng 11/01 → nộp build 14/01 → phát hành 28/01.
- Đến 05/01 phải xong: nhạc mới (việc 2; đang trên claude/music-oga). Mã hóa PCK (5) và achievements (6) đã bỏ (Minh 12/12).
- Cổng trượt 26/12 → ngày phát hành lùi theo từng lần đọc cổng, không đặt ngày mới khi chưa có số.

## 4. Dùng hạn mức dư ngay, không chờ người chơi (tuần 30%, Fable 0% lúc 12/12)
1. Mã hóa PCK: BỎ (Minh 12/12).
2. Achievements: BỎ (Epic bản thường không bắt buộc; Minh chọn 12/12).
3. Chọn chỗ bán: XONG 12/12 (Epic thường), không cần phân tích Fable.
4. Kiểm luật từng kênh nhận game có AI (r/aigamedev, r/IndieDev, itch Release Announcements, Playtest & Feedback Exchange Jam #11), soạn sẵn bài để Minh tự dán. Đây là việc đổi được số người thật.
5. Nháp trang cửa hàng (việc 7, trừ trailer).
