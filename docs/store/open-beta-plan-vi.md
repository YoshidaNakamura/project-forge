# Project Forge: open beta, ≥ 50 góp ý thật trước 30/11/2026 (bản 3, 01/11/2026)

Bản 2 theo chốt của Minh ngày 01/11, do phiên THE SYSTEM chuyển. **Bản 3 (01/11, 23:30):** 50 góp ý thật phải xong trong tháng 11 (30/11), chọn chỗ bán 23/11, đăng thêm lên mạng xã hội. Lộ trình chung ở [ROADMAP-vi.md](ROADMAP-vi.md).
**Claude không đăng, không gửi, không publish, không trả tiền.** Mọi bước ra ngoài là việc Minh bấm, có ngày ở mục 5.

## 1. Góp ý thật = có mã hoàn thành hợp lệ

**Mã hoàn thành.** Mã hiện trên thẻ cuối của game ("HỒ SƠ KHÉP LẠI"), dạng `FRG-XXXX-XXXX`; người chơi dán mã vào form.
- Mã mang 40 bit:
  - kết thúc đạt được;
  - số ca nộp đúng (0–3);
  - số lần ghim bị bảng từ chối, chia nhóm (dùng đo cổng 3, "đoán bừa");
  - ngôn ngữ;
  - có dùng tay cầm không;
  - một số ngẫu nhiên, để mỗi lần chơi ra mã khác nhau;
  - 12 bit kiểm tra.
- Không có dữ liệu cá nhân. Game không gửi gì lên mạng.
- **Bản tham chiếu và bộ kiểm:** `tools/check_completion_code.py`. Lệnh `python tools/check_completion_code.py --csv <file trả lời> --column <cột mã>` in từng mã hợp lệ hay không, và đánh dấu mã trùng.
- **Độ tin:**
  - Gõ sai một ký tự thì mã bị loại. Đã thử trên 3 mã mẫu: cả 744 biến thể sai đều bị bắt.
  - Bản web thì ai cũng đọc được code, nên đây là bộ lọc lỗi gõ và mã bịa, không phải bảo mật.
- **Trạng thái 01/11:** đang làm theo kiểu Foreman. Test và bản tham chiếu do Claude viết; code trong game do worker viết. Qua đủ cổng thì commit; không đẩy itch, không push.

**Đếm mỗi ngày từ ngày mở beta** (lệnh "tổng lực" 05/11), không chờ mốc 20/11:
- form ghi câu trả lời vào một Google Sheet của Minh;
- mỗi tối Claude đọc sheet qua kết nối Drive, chạy `python tools/check_completion_code.py --csv <file> --column <cột mã>` và báo dòng `SUMMARY valid=… invalid=… duplicate=…`.

**Mốc 50 chỉ đếm người có mã hợp lệ, mỗi mã một lần.** Người bỏ dở giữa chừng vẫn được góp ý qua form, nếu trả lời đúng câu chỉ người đã chơi mới biết ("Lệnh đầu ca một bảo bạn đối chiếu mã hàng nào với bản kê khai?", đáp án BIO-6). Những góp ý này được đọc và dùng để sửa game, nhưng không tính vào 50.

**Lọc spam:**
- ô mã kiểm định dạng bằng regex `^FRG-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$` (không phân biệt hoa thường);
- Claude kiểm bit kiểm tra và loại mã trùng;
- câu mở trả lời dưới 20 ký tự thì không chấm.

## 1b. Giá beta: hai phương án, Minh chọn ngày 08/11

**Minh chọn ngày 06/11: A, miễn phí; mở 07/11** (D1, D2). Beta trên itch là **beta có giới hạn thời gian**: trang ghi rõ "Open beta: 7–30 November 2026", và sau 30/11 thì đóng nếu chọn Epic First Run. Theo FAQ của Epic (Claude đọc ngày 03/11), một beta có hạn ở cửa hàng khác không chặn First Run, miễn bản đầy đủ ra mắt ở Epic trước.

| | A. Miễn phí (THE SYSTEM đề xuất) | B. Trả tiền tùy ý, tối thiểu 0, gợi ý 5 USD |
|---|---|---|
| Đường Epic First Run | Giữ an toàn: đúng kiểu "limited-time beta" trong FAQ | Có rủi ro: người chơi trả tiền có thể bị coi là đã bán, tức đã phát hành; FAQ không nói (UNVERIFIED) |
| Đo sẵn lòng trả tiền | Chỉ qua form câu 13 (lời nói, không phải tiền) | Có tiền thật, nhưng tín hiệu yếu: chơi trên trình duyệt không cần trả |
| Việc 07/11 (cài nhận tiền itch) | Chưa cần cho beta; vẫn nên làm để bán trên itch về sau | Bắt buộc trước 09/11 |
| Claude đề xuất | **Chọn A**, nếu Minh còn muốn giữ đường Epic First Run | Chọn B nếu Minh đã bỏ ý First Run |

## 2. Form góp ý

- **Hiện trạng:** Drive của Minh chỉ có một form tên "Untitled form", tạo ngày 17/10. Công cụ Drive của Claude không đọc hay sửa được Google Forms.
- **Ngày 08/11 Minh chọn một trong hai cách:**
  - cho phép Claude điền form qua Chrome (10 phút; Claude không bấm Publish);
  - hoặc tự dán theo đặc tả dưới đây (20 phút).

**Cài đặt:**
- tiêu đề "Project Forge — open beta feedback";
- **không** bật "Collect email addresses";
- không bắt đăng nhập Google;
- bảng trả lời để riêng tư.
- Câu hỏi song ngữ Anh và Việt trong cùng một form.

**Câu mở đầu:**
> Please fill this in after your first ending, before replaying. There are no wrong answers - I'm testing the game, not you. Privacy: this form does not collect your email or name; answers are read only by the developer (with Claude, the AI assistant the game was made with) and are never sold or shared. Email at the end is optional, only if you want a reply or a credit.

**Câu hỏi** (cổng của thiết kế gốc ghi trong ngoặc):
1. Mã hoàn thành ở thẻ cuối (`FRG-…`). Nếu chưa chơi xong thì để trống và trả lời câu 2.
2. Chỉ khi không có mã: lệnh đầu ca một bảo bạn đối chiếu mã hàng nào với bản kê khai? Bạn dừng ở ca mấy?
3. Việc nào làm thời gian của ca trôi đi? (chọn nhiều: đi lại / đọc chứng cứ đã có / xếp bảng chứng cứ / việc ghi XÁC NHẬN / nói chuyện / không chắc) **(cổng 1)**
4. Ca một, bạn nộp kết luận gì? Viết bằng lời của bạn. Hai chứng cứ nào khiến bạn chọn nó? (Hoặc ghi "tôi đoán".) **(cổng 2)**
5. Có lúc nào bạn thử ghép bừa trên bảng cho tới khi game cho nộp không? (không / một lần / nhiều lần) **(cổng 3)**
6. Lần đầu nhìn thấy, bạn có nhận ra từng thứ này không: cái máy trạm, Mara, con dấu C-17, trạm giám sát? (có / không / không nhớ, từng cái) **(cổng 5)**
7. Bạn có để ý mức báo động trên tàu thay đổi trong ca không? Lúc nào? **(cổng 6)**
8. Âm nào báo thời gian trôi, âm nào báo có chứng cứ mới? (Có ô "tôi chơi tắt tiếng".) **(cổng 7)**
9. Áp lực khi phải xác nhận một việc, chấm 1 (không có) tới 5 (rất mạnh). **(cổng 8)**
10. Đi lại bình thường có tạo cảm giác bị tính giờ hay bị phạt không? (có / không, kèm vì sao) **(cổng 9)**
11. Trước vụ vỡ, Command có vẻ đã biết hay đang che chắn điều gì? **(cổng 10)**
12. Bạn bị rối hay kẹt ở đâu?
13. Muốn chơi thêm ca không? (1–5) Với bản đủ 5 ca, bạn sẵn sàng trả bao nhiêu? (0 / dưới 5 USD / 5–10 USD / trên 10 USD)
14. Nếu được đổi một điều, bạn đổi gì? Báo lỗi (nếu có) ghi ở đây.
15. Không bắt buộc: email nếu muốn được trả lời hay được ghi tên cảm ơn; có cho trích lời ẩn danh không (có / không).

Form không cho chọn sẵn kết luận, vì thứ tự và cách diễn đạt của các lựa chọn tự nó đã là gợi ý (R4, P2). Một lượt điền mất 7–8 phút.

**Dữ liệu góp ý là dữ liệu khách hàng (loại C):**
- chỉ Claude phân tích, không gửi cho model free;
- bản tải về để trong `docs/playtest/`, thư mục này đã bị chặn khỏi git;
- email chỉ dùng để trả lời, xong việc thì xóa.

## 3. Kênh (0 đồng quảng cáo)

Luật đăng lấy từ nghiên cứu ngày 17/10 (`feedback-outreach.md` mục 1). Luật Reddit **UNVERIFIED**, vì Reddit chặn đọc tự động; Minh tự đọc sidebar trước khi đăng. Số góp ý là ước đoán.

| Kênh | Luật chính | Ước đoán mã hợp lệ |
|---|---|---|
| Bạn bè Việt (`gui-ban-be-vi.md`) | Nhắn riêng từng người | 5–10 |
| Nhóm Việt Minh đã ở trong | Đọc luật nhóm; một bài; nói rõ có AI; trả lời mọi bình luận | 3–10 |
| itch "Get Feedback" | Một chủ đề cho mỗi dự án; nói rõ cần góp ý gì; góp ý 2 chủ đề của người khác trước | 2–6 |
| itch, trang Public (mục "In development") | Không cần đăng; người tự tìm thấy | 0–10 |
| r/playmygame, flair [PC] (Web) | Link trực tiếp tới game chơi miễn phí; phải là người làm game; một bài mỗi tháng | 3–8 |
| r/playtesters, flair "Unpaid Playtest" | Viết dạng xin người thử, không quảng cáo | 2–6 |
| intfiction.org "Beta Testing" | Tài khoản mới phải tương tác trước mới được mở chủ đề; nhận góp ý qua tin nhắn riêng | 2–6 |
| Discord: Twine, inkle, Godot forum showcase | Đọc kênh luật trước | 1–5 |
| Nhóm Facebook "Vibe Coding is Life" (facebook.com/groups/vibecodinglife) | Nhóm của người làm sản phẩm bằng công cụ AI (Claude Code, Codex, Cursor), thành viên đăng dự án và xin góp ý. The Hive Index (nguồn thứ cấp) ghi nhóm có 350.000 thành viên, số do chính trang đó ước. THE SYSTEM thấy trong nhóm có bài đăng game trình duyệt trên itch xin góp ý thẳng (01/11). Bài phải nói rõ làm cùng Claude; Minh đọc luật nhóm trước | 3–10 |
| Discord "Detection Club" của Mystery Gamedev (mysterygamedev.substack.com) | Cộng đồng người làm và người chơi game trinh thám, suy luận (bài giới thiệu 11/07/2023). Trang không ghi luật đăng game: vào rồi đọc kênh luật trước | 1–5 |
| Diễn đàn Adventure Game Hotspot, mục Adventure Games (community.adventuregamehotspot.com/forumdisplay.php?fid=4) | Đã có nhà làm game xin người chơi thử ở mục này. Luật đăng chưa đọc được: Minh đọc trước | 1–4 |
| Nhóm fan game trinh thám, giải đố người Việt | Nguồn công khai không tìm ra nhóm cụ thể (tìm 01/11). Minh tự tìm trên Facebook: "game trinh thám", "giải đố", "escape room Việt Nam"; đọc luật nhóm, nói rõ có AI | 0–5 |
| Nhóm Facebook Việt về AI và làm game | Minh chọn trong các nhóm Minh đã ở trong (Claude không đọc được Facebook nên không nêu tên nhóm; UNVERIFIED). Đọc luật nhóm; một bài mỗi nhóm; nói rõ có AI | 2–8 |
| TikTok hoặc YouTube Shorts | **Minh chưa có tài khoản** (tới 14/10). Tạo trước 12/11 thì đăng 2 clip dọc 20 giây quay từ chính game (4h); không tạo thì bỏ kênh này. Luật nhãn nội dung AI của từng nền tảng: UNVERIFIED, Minh đọc khi đăng; chú thích vẫn ghi rõ làm cùng AI | 0–6 |
| **Tổng** | | **25–99** |

Ước đoán thấp nhất (25) còn dưới 50, và hạn 30/11 chỉ cho 3 tuần. Claude ước đoán khả năng đủ 50 trước 30/11 là 40–50%; Vibe Coding is Life và Reddit quyết định phần lớn. Vì vậy mọi kênh dồn vào 10 ngày đầu, và phương án dự phòng ở mục 6 dựng sẵn từ đầu.

## 4. Bài nháp (Minh tự đăng)

Mọi bài đều nói rõ:
- miễn phí, trả tiền tùy ý;
- chơi xong trong 40 phút;
- chơi trên trình duyệt máy tính;
- đây là bản beta;
- **truyện và code viết cùng trợ lý AI Claude;** tranh nền, chân dung và ảnh bìa là ảnh AI (Gemini);
- bản dịch do máy làm.

### 4a. Nhóm Việt
```
Chào mọi người. Mình là du học sinh, đang làm một game trinh thám pixel nhỏ tên
Project Forge, làm cùng trợ lý AI (truyện và code viết cùng Claude, tranh nền và
chân dung có dùng AI vẽ). Game miễn phí (ai muốn ủng hộ thì tùy), chơi trên
trình duyệt máy tính, 40 phút, có tiếng Việt (bản dịch do máy làm).

Bạn là kiểm toán viên ca đêm trên một con tàu di cư: đọc dấu vết, xếp chứng cứ
lên bảng, nộp ba kết luận, và game không nói bạn đúng hay sai cho tới cuối.

Mình cần 50 người chơi thử trước 30/11. Chơi xong, thẻ cuối hiện một mã
FRG-…, bạn dán mã vào form (7 phút, không cần email):
Game: [GAME LINK]
Form: [FORM LINK]

Lần đầu mở game chọn Tiếng Việt, và tắt bộ gõ (Unikey/EVKey) khi chơi vì nó có
thể nuốt phím W, S, D, E. Cảm ơn mọi người!
```

### 4b. itch "Get Feedback" (dùng cả cho r/playtesters)
Tiêu đề: `Free browser mystery (40 min) - looking for 50 playtesters: is the deduction fair?`
```
Project Forge is a short pixel detective game: you audit a night shift on a
generation ship, pin evidence to a case board and file three conclusions - and
the game never tells you if you were right until the end.

What I'd love to know: did you file each conclusion because of the evidence, or
did you guess? Where did you get stuck? The last card shows a completion code;
paste it into a 7-minute form (no email needed).

Game: [GAME LINK]   Form: [FORM LINK]
Free (pay what you want), browser, 40 min, keyboard or gamepad, mouse on the
board. Nine languages (machine-translated). How it was made: the story and code
were written with an AI assistant (Claude); the backdrops, portraits and cover
are AI images; the music is four CC0 tracks from OpenGameArt; sound and UI come from the game's own scripts. It's a
beta - bug reports are very welcome.
```
Trước khi đăng: góp ý cho 2 chủ đề của người khác trên cùng board; đính kèm 1 ảnh bảng chứng cứ.

### 4c. r/playmygame
Tiêu đề: `[PC] (Web) Project Forge - a free 40-minute detective game where nothing tells you if you're right`
Nội dung như 4b, rút còn 5 dòng, kèm 1 ảnh. Gắn flair [PC] (Web). Trả lời mọi bình luận trong 24 giờ đầu.

### 4d. intfiction.org
Dùng bản (a) trong `feedback-outreach.md` mục 3, thay link bằng `[GAME LINK]`, thêm câu về mã hoàn thành và form.

### 4f. Nhóm "Vibe Coding is Life"
```
I built a small pixel detective game with Claude (Claude Code wrote the code with me; the story
too). It's free in the browser, about 40 minutes, nine languages - and I need 50 honest
playtesters by 30 November.

You audit a night shift on a generation ship, pin evidence to a case board and file three
conclusions; nothing tells you if you were right until the end. The last card shows a
completion code - paste it into a 7-minute form (no email needed).

Game: [GAME LINK]   Form: [FORM LINK]
Blunt feedback welcome, especially: did the deduction feel fair, or did you guess?
(Backdrops, portraits and cover are AI images too; the music is four CC0 tracks from OpenGameArt; sound and UI come from the game's own scripts.)
```

### 4g. Nhóm fan cùng thể loại (Detection Club, Adventure Game Hotspot, nhóm Việt)
Dùng 4b (tiếng Anh) hoặc 4a (tiếng Việt). Mở bằng một câu cho người mê truyện trinh thám: "A short deduction game in the spirit of filing a case, not finding pixels." Không nêu tên game của hãng khác trong bài.

### 4h. Clip dọc 20 giây (TikTok hoặc YouTube Shorts, chỉ khi đã có tài khoản)
Claude dựng trước 08/11 từ chính hình của game: quay bằng `tools/capture_trailer_video.gd`, khung 1080×1920, game ở giữa, chữ lớn trên dưới. Không dùng video do AI tạo.
- 0–4 giây: tấm bảng chứng cứ, chữ: "Bạn có 40 phút để buộc tội đúng người"
- 4–12 giây: ghim chứng cứ, nộp báo cáo, dấu FILED; chữ: "Game không nói bạn đúng hay sai"
- 12–20 giây: thẻ "HỒ SƠ KHÉP LẠI"; chữ: "Miễn phí trên trình duyệt. Link ở bio"

Chú thích (Việt): `Game trinh thám pixel mình làm cùng trợ lý AI Claude. Miễn phí, 40 phút, có tiếng Việt. Cần 50 người chơi thử trước 30/11, link ở bio. #indiegame #gametrinhtham #pixelart`

Caption (English): `A pixel detective game I made with the AI assistant Claude. Free, 40 min, in your browser. Looking for 50 playtesters by Nov 30 - link in bio. #indiegame #detective #pixelart`

Clip thứ hai (17/11): cùng khung, đổi cảnh mở bằng cuộc hỏi chuyện Mara.

### 4e. Tin nhắc lại cho người đã chơi (dùng ở phương án dự phòng)
```
Cảm ơn bạn đã chơi Project Forge! Mình còn thiếu [N] người nữa để đủ 50 góp ý
trước 30/11. Nếu bạn có một người bạn thích truyện trinh thám, gửi giúp
mình link này nhé: [GAME LINK]. Ai gửi mã hoàn thành sẽ được ghi tên cảm ơn
trong game (nếu muốn) và được tặng nhạc cùng artbook của game khi bản đầy đủ ra.
```

## 5. Lịch cố định, và việc Minh bấm

| Ngày | Claude làm | Minh bấm (phút) | Mục tiêu mã hợp lệ cộng dồn |
|---|---|---|---|
| T2 02/11 – T6 06/11 (thi) | Build beta (mã hoàn thành đã xong); chữ trang itch bản 2; form; bài nháp; ảnh 1920×1080; 2 clip dọc (4h) | Không gì | 0 |
| **T7 07/11** | — | **(1)** Cài nhận tiền trên itch (PayPal hoặc Stripe) và mẫu thuế (15 phút) | 0 |
| CN 08/11 | Gửi Minh bản tóm tắt 1 trang | **(2)** Duyệt build beta, chữ trang itch, form; chọn beta Public hay Restricted (20 phút) | 0 |
| **T2 09/11** | Đẩy build beta lên itch sau khi Minh nói "ok"; kiểm link ở cửa sổ ẩn danh | **(3)** Bật Public, đặt giá theo mục 1b (miễn phí hoặc trả tiền tùy ý), ghi hạn beta 9–30/11 trên trang. **(4)** Publish form. **(5)** Gửi bạn bè. **(6)** Đăng nhóm Việt thứ nhất (4a). **(7)** Đăng Vibe Coding is Life (4f). **(8)** Tạo tài khoản intfiction.org, trả lời 2 chủ đề (3 + 1 + 15 + 5 + 5 + 15 phút) | 6 |
| T3 10/11 | — | **(9)** Góp ý 2 chủ đề, rồi đăng itch Get Feedback (4b). **(10)** Đăng nhóm Việt về AI hoặc làm game (4a) (20 + 5 phút) | 10 |
| T4 11/11 | — | **(11)** Đăng r/playmygame (4c) và r/playtesters (4b); đọc sidebar trước (15 phút) | 14 |
| T5 12/11 | — | **(12)** Vào Detection Club, đọc luật, đăng; đăng diễn đàn Adventure Game Hotspot (4g). **(13)** Đăng một nhóm fan trinh thám hoặc giải đố người Việt (4g). **(14)** Clip 1 lên TikTok hoặc Shorts, nếu đã có tài khoản (4h) (10 + 5 + 10 phút) | 18 |
| T2 16/11 | Build sửa lần 1 từ góp ý đầu | **(15)** Duyệt đẩy build. **(16)** Trả lời bình luận (1 + 10 phút) | 22 |
| T3 17/11 | — | **(17)** Kênh Discord Twine và Godot forum mục showcase. **(18)** Clip 2, nếu đã có tài khoản (10 + 10 phút) | 25 |
| T5 19/11 | — | **(19)** Đăng intfiction.org (4d), nếu tài khoản đã được mở chủ đề (10 phút) | 27 |
| **T6 20/11** | **Đếm mã. Dưới 25 thì chạy mục 6** | (theo mục 6) | 28 |
| **T2 23/11** | Bảng chọn chỗ bán, cộng số liệu beta | **(20)** Chọn chỗ bán (store-compare-vi.md) (15 phút) | 33 |
| T3 24/11 | Soạn sẵn chữ và ảnh trang bán | **(21)** Mở tài khoản chỗ bán đã chọn, tự trả phí đăng nếu có, dựng trang (30 phút) | 35 |
| T4 25/11 | — | **(22)** Đăng tiếp vào chủ đề cũ trên itch và Reddit (không mở chủ đề mới) (10 phút) | 40 |
| T6 27/11 | Báo số còn thiếu | **(23)** Gửi 4e cho người đã chơi có để lại email (10 phút) | 45 |
| **T2 30/11** | **Chốt: ≥ 50 mã hợp lệ** | **(23b)** Nếu đã chọn Epic First Run: chuyển trang itch về Draft, beta đóng (2 phút) | **50** |
| T5 03/12 | Bảng quyết định theo 10 cổng (ROADMAP) | **(24)** Chọn LÀM TIẾP / SỬA / DỪNG (15 phút) | — |

**Việc đầu tiên Minh bấm: Thứ Bảy 07/11/2026.** Tổng giờ của Minh từ 07/11 tới 03/12 là 4 giờ 27 phút (25 việc trên, tính cả việc đóng beta ngày 30/11). Trong đó 20 phút là 2 clip, chỉ tính khi đã có tài khoản. Chưa tính phương án dự phòng.

## 6. Phương án dự phòng: Thứ Sáu 20/11 mà chưa được 25 mã hợp lệ

Vẫn 0 đồng quảng cáo. Mỗi việc có ngày:
- **T7 21/11:**
  - gửi 4e cho mọi người đã chơi có để lại email, nhờ mỗi người rủ 1 bạn; nhờ 5 bạn đã chơi chia sẻ lên trang cá nhân (Minh, 15 phút);
  - đưa ưu đãi lên trang itch và mọi chủ đề cũ: ai gửi mã hợp lệ được ghi tên cảm ơn trong game (nếu muốn), và được tặng nhạc cùng artbook của gói "Case Files" khi bản 1.0 ra, bằng mã tải miễn phí của itch (Minh, 10 phút);
  - ưu đãi chỉ gắn với góp ý qua form, **không bao giờ** gắn với đánh giá trên bất kỳ cửa hàng nào.
- **CN 22/11:** đăng 2 nhóm Facebook Việt mới (AI, làm game hoặc trinh thám); đăng r/indiegames với flair "Public Game Test"; đăng Godot forum mục showcase (Minh, 25 phút).
- **T3 24/11:** rút form xuống 5 câu bắt buộc (câu 1, 3, 4, 11, 13), các câu khác để tùy chọn. Claude soạn sẵn, Minh bấm đổi (5 phút).
- **T5 26/11 (tùy chọn, tốn giờ):** đổi góp ý trong Vibe Coding is Life: Minh chơi thử 3 dự án của thành viên khác và nhờ họ chơi lại Forge (90 phút). Minh quyết có làm không.
- **T2 30/11:** vẫn dưới 50 thì quyết định ngày 03/12 dùng số thật đang có, ghi rõ là độ tin thấp. Dưới 25 thì theo ROADMAP là DỪNG, vì không tìm được người chơi miễn phí; đó cũng là một kết quả cần biết.

## 7. Checklist trước khi đẩy bản beta (Claude làm trước 08/11, Minh duyệt ngày 08/11)

Hiện trạng: itch là build 61 (Draft); build 62 đã export và kiểm xong nhưng chưa đẩy; `main` chưa push.

- [ ] **Mã hoàn thành** trên thẻ cuối, kèm `tools/check_completion_code.py`; 2 câu chữ mới dịch đủ 9 ngôn ngữ và vừa khung.
- [ ] **Qua đủ cổng kỹ thuật:** TESTS, RUN_CERT (en, pad, vi), WALK_AUDIT, MOUSE_CERT, EXPORT_VERIFIED; nhạc giữ nguyên từng byte.
- [ ] **Trang itch bản 2:**
  - [ ] dòng đầu về open beta, kèm link form;
  - [ ] câu viết cùng Claude và đoạn "How it was made" (đã có);
  - [ ] mục **AI Disclosure** đã gắn thẻ;
  - [ ] ghi chú ngôn ngữ (đã có);
  - [ ] mục "Lỗi đã biết": mất thẻ "ĐÃ NỘP" hay đoạn kết nếu đóng game đúng lúc đó; nhật ký ca giữ ngôn ngữ lúc viết;
  - [ ] cách báo lỗi: form câu 14, hoặc bình luận trên trang;
  - [ ] ảnh chụp mới (bảng chứng cứ có chuột);
  - [ ] giá theo mục 1b (miễn phí hoặc trả tiền tùy ý);
  - [ ] dòng đầu ghi rõ: "Open beta: 7–30 November 2026" (beta có hạn, để giữ đường Epic First Run);
  - [ ] dòng © ở cuối trang (D4).
- [ ] **Chế độ hiển thị: Public** (ngày 07/11, Minh bấm). Draft không cho tải bản Windows, và người lạ không tìm thấy.
- [ ] **Form:** đã publish và nộp thử bằng một mã thật, rồi xóa bản nộp thử. Bảng trả lời riêng tư. Câu về quyền riêng tư nằm ở đầu form.
- [ ] **Mở link game ở cửa sổ ẩn danh**, chơi 1 phút.
- [ ] **Trang chỗ bán** (sau ngày chọn 23/11; nếu là Steam thì dùng `steam-page.md`):
  - [ ] mô tả ngắn và dài;
  - [ ] ảnh chụp **1920×1080 trở lên**, khung 16:9. Steam đòi tối thiểu cỡ này, mà công cụ chụp hiện lưu 1280×720, nên phải chụp lại ở 3 lần cỡ gốc 640×360;
  - [ ] ảnh capsule đúng 8 cỡ bắt buộc của Steam (xem `steam-page.md`);
  - [ ] khai báo AI trong Content Survey;
  - [ ] câu viết cùng Claude.
- [ ] **Bộ tin cho bạn bè:** thêm câu về mã hoàn thành và link form.
