# Trang cửa hàng Epic: yêu cầu chữ và ảnh (việc 7)

Nguồn: Grok Bot G-EP1 12/12/2026 12:2x, đọc docs dev.epicgames.com (nhãn SEEN/INFERRED của Grok). Asus tự đọc lại phần giá (đánh dấu ASUS).

| Mục | Bắt buộc? | Cỡ / định dạng | Giới hạn chữ, ghi chú | Nhãn |
|---|---|---|---|---|
| Product Logo | bắt buộc | 960×540 PNG, ≤1 MB | "Your product logo must be in English" | SEEN |
| Offer image ngang | bắt buộc | 2560×1440 (16:9), jpg/png | logo ở giữa, đọc được | SEEN |
| Offer image dọc | bắt buộc | 1200×1600 (3:4), jpg/png | hiện ở checkout và wishlist | SEEN |
| Library images (ngang + dọc) | bắt buộc với game gốc | như offer image | "You must also add at least one library image in landscape and one library image in portrait" | SEEN |
| Media carousel (ảnh chụp) | bắt buộc, ≥1 | 1920×1080, ≤4 MB, jpg/png/gif | Epic khuyên đặt video ở đầu | SEEN (cỡ: INFERRED) |
| Trailer | khuyên có | MP4 1920×1080, 30/60 fps, ≤300 MB, AAC stereo 48 kHz | tiếng Anh hoặc phụ đề Anh | SEEN fps / INFERRED phần còn lại |
| About section | bắt buộc | "a block of text and a minimum of one asset"; "10,000 characters or 30 images" | chỉ tả gameplay, không nhắc cửa hàng khác | SEEN |
| Additional images | tùy chọn | jpg 1920×1080, ≤20 ảnh | cuối trang | SEEN |
| Social preview | tùy chọn | 1200×1200 jpg, ≤4 MB | | SEEN |
| Short description | bắt buộc | | "280 characters across all languages… English text to roughly 200" | SEEN |
| Tên, Developer, Publisher | bắt buộc | | | SEEN |
| Genres / Features | bắt buộc | | "Select up to three genres" | SEEN |
| Ngôn ngữ hỗ trợ | bắt buộc (Text) | | Epic hỗ trợ 32 locale | SEEN |
| Yêu cầu hệ thống | bắt buộc | | chỉ bật nền tảng hỗ trợ lúc phát hành | SEEN |
| Footer pháp lý / hỗ trợ | bắt buộc: URL hoặc email hỗ trợ; EULA nếu có điều khoản riêng; không có privacy policy thì Epic khuyên có trang nói rõ | | | SEEN |
| Xếp hạng tuổi IARC | trên thực tế bắt buộc | | "You cannot push your product to the Stage sandbox until you complete the IARC questionnaire"; nội dung trang ≤ IARC 12, offer image ≤ IARC 7 | SEEN |
| Giá | bắt buộc với game trả phí | giá gốc USD, Epic tự tính 43 loại tiền | xem dưới | ASUS |
| Khai AI | không có trường riêng (Grok, nguồn thứ cấp 15/10/2026) | | vẫn khai trong About/credits như itch | INFERRED |

**Giá (ASUS đọc 12/12 trên pricing-overview và manage-discounts):**
- "If you change an offer or web shop item price, you cannot change it again within 30 days."
- "For custom discounts and preset campaigns, the discount rate must be a value between 5% and 95%." ; "Post-release discounts cannot exceed 30 consecutive days." ; "You can't discount an offer for more than 46 days total during any 90-day window."
- CẬP NHẬT 14/12: Minh chốt giá 3,99 USD ngày 13/12 22:24 (giảm giá ra mắt: chưa quyết). Giá gốc trên Epic sẽ là 3,99; mọi con số "4,99" trong file này và trong epic-page-copy.md là phân tích theo giá cũ, giữ làm lịch sử. Theo số đã có ở dưới: 3,99 cho khoảng 40 phút (ước lượng, chưa đo) là 5,99 USD/giờ, vẫn cao hơn trung vị khoảng 3 USD/giờ của mẫu 3 game. Chữ trang cửa hàng (epic-page-copy.md) không nêu giá nên không phải sửa.
- (Cũ) Hệ quả cho kế hoạch Minh (4,99, ra mắt 3,99): đặt giá gốc 4,99 và một đợt giảm 20% từ ngày phát hành, tối đa 30 ngày. Hợp lệ. Sau đợt giảm phải nghỉ ít nhất bằng độ dài đợt đó (đợt 8 ngày trở lên).
Nguồn: https://dev.epicgames.com/docs/epic-games-store/requirements-guidelines/content-ratings/pricing-overview , https://dev.epicgames.com/docs/epic-games-store/sales-and-marketing/sales/manage-discounts

**Dễ sai nhất (Grok):** quên library images; ảnh offer và key art vượt IARC 7 (cảnh máu/xác bị trả về); short description 280 ký tự gồm mọi ngôn ngữ, bản Anh nên ~200; logo/chữ trên trang/âm thanh trailer phải tiếng Anh; làm IARC xong trong 3 giờ.
Chưa kiểm (INFERRED): cỡ ảnh carousel, giới hạn trailer, dung lượng offer image. Xác nhận khi Minh mở Developer Portal.

## Bảng hỏi IARC: chuẩn bị (Grok Bot G-EP2 12/12/2026 + Asus đếm trong game)
Quy tắc Epic (Grok đánh dấu SEEN): bắt đầu rồi phải xong trong 3 giờ; chưa xong thì không đẩy lên Stage được; trước khi bấm Finished thì bấm Back sửa được; làm lại khi build đổi nội dung. Offer image và tên offer phải ≤ IARC 7 / ESRB E10+; trang sản phẩm ≤ rating của game và ≤ IARC 12. Nguồn: https://dev.epicgames.com/docs/epic-games-store/requirements-guidelines/content-ratings/iarc-ratings , .../store-presence/regions-ratings , .../content-ratings/content-guidelines

| Phần | Trả lời | Asus kiểm trong game (localization/content/en/*.json, 12/12) |
|---|---|---|
| Violence | No | 0 lần: blood, corpse, killed, murder, death, died, suicide, gun. "dead" 2, "kill" 1, "weapon" 1: Asus đã đọc cả 4, đều nói về cây trồng và mã hồ sơ ("dead substrate", "dead VG prefix", "Kill Growth Ring B tonight", "The ring was the weapon and the lungs"), không có bạo lực với người |
| Fear / Horror | có thể Yes, nhẹ | chưa kiểm: nhạc ca 3 (Dark Ambient Drone) và cảnh có giật mình không |
| Language | No | 0 lần: damn, hell, bastard, shit, fuck, crap, bloody, god, piss, ass. (Asus đã ghi nhầm cho Grok là có "damn"; dự đoán PEGI 12 của Grok dựa trên chữ đó, bỏ đi thì Grok đoán PEGI 7) |
| Sexuality / Substances / Gambling / Crude humor | No | 0 lần: drunk, drug, alcohol |
| Users interact / Shares location / In-game purchases | No | bản bán không có form, không GoatCounter (milestone_ping.gd:7) |
| Unrestricted internet | No | kiểm lại: bản Epic không được có link mở trình duyệt |

Dự đoán rating của Grok đều là INFERRED, không dùng để hứa. ClassInd, ACB, GRAC: NOT FOUND.

## Thể loại, tính năng, hoàn tiền (Grok Bot G-EP4, 12/12/2026 13:2x)
- Luật chọn (Grok ghi SEEN): "Select up to three genres"; không liệt kê tính năng game chưa có. Nguồn: https://dev.epicgames.com/docs/epic-games-store/store-presence/store-config
- Danh sách thể loại: Epic không đăng danh sách chính thức; Grok lấy từ trang bên thứ ba egdata.app/genres (INFERRED). Xác nhận trong Developer Portal.
- Grok đề xuất: **Puzzle, Narration, Indie** (thay thế: Retro). Tính năng: **Single Player**. Không tick: Achievements, Cloud Saves, Cross Platform, VR.
- **Controller Support: Asus KHÔNG theo Grok.** Grok hiểu nhầm câu "mouse only in menus" thành menu bắt buộc dùng chuột. Game có gate chứng nhận tay cầm (RunCertPad trong release_gates.ps1). Tick được nếu gate đó qua trên bản Windows sẽ bán; CHƯA KIỂM trên bản Epic.
- 5 game gần nhất trên Epic (thể loại do Grok đọc từ snippet; giá hầu hết NOT FOUND vì store.epicgames.com chặn 403): The Case of the Golden Idol (Puzzle), The Operator (Indie, Narration, Puzzle), Tales of the Neon Sea, Arsene Lupin - Once a Thief (Adventure, Puzzle), Shadows of Doubt (24,99 USD, INFERRED). Lớp 3 về giá vẫn dựa trên store-compare-vi.md, chưa có thêm số.
- **Hoàn tiền (SEEN):** "PC and Mac products are eligible for a refund within 14 days of purchase... you must have less than 2 hours of runtime on record." Nguồn: https://legal.epicgames.com/store/refund-policy . Hệ quả (INFERRED, Asus đồng ý): game khoảng 40 phút thì người mua chơi xong vẫn đủ điều kiện hoàn tiền. Trang phải ghi "About 40 minutes" ngay câu mô tả ngắn (bản D đã có) để người mua biết trước. Rủi ro này Minh cần biết trước khi trả 100 USD phí Epic.

## Lớp 3, lượt đầu (Grok Bot G-L3, 12/12 15:18): giá 4,99 so với game cùng loại

Lời Grok kèm nguồn; Asus CHƯA mở trang cửa hàng nào trong bảng. Giá ghi SEEN là Grok đọc trên trang Steam hoặc itch.

| Game | Giá gốc USD | Độ dài | Số review |
|---|---|---|---|
| CARIMARA (2025, solo, có publisher CRITICAL REFLEX) | 4,99 | "30m and 1h" | 1.467 |
| Murder at Ironwood Inn (2025) | 4,99 | "two 45-minute mysteries" | NOT FOUND |
| No Murders in Grimwick (10/2026, itch) | không đọc được trong ảnh | "approx. 1-2 hours" | NOT FOUND |
| Golden Idol Mysteries: Spider of Lanka (DLC, 2023) | 5,99 | NOT FOUND | 397 |
| Pixel P.I. (2025, Early Access, solo, không publisher) | 5,99 | NOT FOUND | 5 |
| MAKOTO WAKAIDO Trilogy (2023) | 12,99 | "around 50 to 60 minutes" (có thể là mỗi vụ) | 260 |
| Ngoài ngưỡng 2 giờ: No Case Should Remain Unsolved 6,99; Duck Detective 9,99 | | "2-3 hour" | |

- Giá theo giờ chơi (INFERRED): Grok tính trung vị 4,00 USD/giờ trên 7 game; một bot khác trong nhóm sửa lại, chỉ lấy 5 game dưới 2 giờ: trung vị 4,66 USD/giờ.
- 4,99 cho khoảng 40 phút = 7,49 USD/giờ, nằm phía đắt của khoảng; 3,99 = 5,99 USD/giờ. Tính theo giá tuyệt đối thì 4,99 trùng 3 trong 7 game.
- Hoàn tiền: tỷ lệ hoàn tiền thật của game ngắn: NOT FOUND. Chỉ có một số gần: Frog Detective 3, "42% of its reviews were written inside Steam's two-hour refund window" (videogamebacklog.com), là tỷ lệ review, không phải tỷ lệ hoàn tiền.
- Nhu cầu khi chưa có khán giả: số wishlist hay doanh số: NOT FOUND. Hai mốc: CARIMARA 1.467 review (có publisher), Pixel P.I. 5 review (không publisher).
- Kết luận của Grok (70%): 4,99 nằm trong khoảng giá phổ biến; rủi ro thật là chưa có khán giả và cửa sổ hoàn tiền 2 giờ, đổi giá không giải quyết được hai rủi ro đó. Grok đề xuất: trước khi trả 100 USD cho Epic, đo tỷ lệ chơi hết ca 1 của demo web (GoatCounter).
- Lớp 3 vẫn CHƯA ĐỦ: bằng chứng nhu cầu cho chính game này chỉ có thể là số người thật (cổng 26/12).
