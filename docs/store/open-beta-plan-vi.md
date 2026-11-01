# Project Forge: kế hoạch open beta để có khoảng 50 góp ý thật

Bản đầu, 01/11/2026. Viết theo yêu cầu của phiên THE SYSTEM, gửi thay Minh. Lộ trình chung ở [ROADMAP-vi.md](ROADMAP-vi.md).
**Claude không đăng, không gửi, không publish gì.** Mọi bước bên ngoài là việc Minh bấm, ghi rõ ở mục 5.

## 1. "Góp ý thật" là gì

Một góp ý được tính là **thật** khi có ít nhất một trong hai bằng chứng sau.

**(a) Mã hoàn thành hợp lệ.** Mã hiện trên thẻ cuối của game (thẻ "HỒ SƠ KHÉP LẠI"), dạng `FRG-XXXX-XXXX`. Người chơi gõ mã vào form.
- Mã mã hóa 40 bit theo Crockford base32:
  - phiên bản mã;
  - kết thúc đạt được (4 loại);
  - số ca nộp đúng (0–3);
  - số lần ghim bị bảng từ chối, chia nhóm 0 / 1–2 / 3–5 / 6+ (đo cổng 3, "đoán bừa");
  - thời gian chơi, chia nhóm;
  - ngôn ngữ;
  - có dùng tay cầm hay chuột không;
  - một số ngẫu nhiên để mỗi lần chơi ra mã khác nhau;
  - 12 bit kiểm tra.
- **Không chứa dữ liệu cá nhân nào.** Game không gửi gì lên mạng; mã chỉ đi theo đường người chơi tự gõ vào form, đúng như thiết kế gốc cấm telemetry.
- Claude kiểm bằng `tools/check_completion_code.py`, sẽ viết cùng tính năng. Mã gõ bừa hay sửa tay gần như chắc chắn sai bit kiểm tra. Bản web thì ai cũng xem được code, nên đây là bộ lọc spam, không phải bảo mật; với 50 góp ý miễn phí thì như vậy là đủ.
- **Việc code:** làm theo kiểu Foreman. Claude viết test (giải mã ngược đúng, sai một ký tự thì phải bị loại, mã không lộ gì ngoài các trường trên); OpenCode DeepSeek viết code; chấm bằng TESTS, RUN_CERT và MOUSE_CERT. Có thêm 1–2 câu chữ mới, dịch đủ 9 ngôn ngữ. **Chưa làm**: chờ Minh duyệt hướng này.

**(b) Câu hỏi chỉ người đã chơi mới trả lời được**, dành cho ai bỏ dở giữa chừng: "Lệnh đầu ca một bảo bạn đối chiếu mã hàng nào với bản kê khai?" (Đáp án: BIO-6.) Ai nghe hết lời dặn đầu ca một cũng biết, và câu này không làm lộ lời giải.

**Lọc spam trên form:**
- bắt buộc có (a) hoặc (b);
- ô mã kiểm định dạng bằng regex `^FRG-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$`;
- câu trả lời ngắn hơn 20 ký tự ở mọi câu mở thì không tính;
- Claude loại bản trùng: cùng một mã, hoặc cùng lời văn.

## 2. Form góp ý (sửa form nháp trong Drive)

- **Hiện trạng:** trong Drive của Minh chỉ có một form tên "Untitled form" (tạo 17/10, chưa có câu hỏi nào được lưu lại trong repo). Công cụ Drive của Claude không đọc hay sửa được Google Forms.
- **Hai cách, Minh chọn một:**
  - Minh cho phép Claude điền form qua Chrome (khoảng 10 phút, Claude không bấm Publish);
  - hoặc Minh tự dán theo đặc tả dưới đây (khoảng 20 phút).

**Cài đặt:**
- tiêu đề "Project Forge — open beta feedback";
- **không** bật "Collect email addresses";
- không bắt đăng nhập Google;
- mỗi người một lần không bắt buộc (bắt buộc sẽ đòi đăng nhập);
- bảng trả lời để riêng tư.
- Có hai bản: tiếng Anh và tiếng Việt (form riêng, hoặc một form với câu hỏi song ngữ).

**Câu mở đầu:**
> Please fill this in after your first ending, before replaying. There are no wrong answers - I'm testing the game, not you. Privacy: this form does not collect your email or name; answers are read only by the developer (with Claude, the AI assistant the game was made with) and are never sold or shared. Email at the end is optional, only if you want a reply or a credit.

**Câu hỏi (cổng của thiết kế gốc ghi trong ngoặc):**
1. Mã hoàn thành ở thẻ cuối (`FRG-…`). Nếu chưa chơi xong thì để trống và trả lời câu 2.
2. Chỉ khi không có mã: lệnh đầu ca một bảo bạn đối chiếu mã hàng nào với bản kê khai? Bạn dừng ở ca mấy?
3. Việc nào làm thời gian của ca trôi đi? (chọn nhiều: đi lại / đọc chứng cứ đã có / xếp bảng chứng cứ / việc ghi XÁC NHẬN / nói chuyện / không chắc) **(cổng 1)**
4. Ca một, bạn nộp kết luận gì? Viết bằng lời của bạn. Hai chứng cứ nào khiến bạn chọn nó? (Hoặc ghi "tôi đoán".) **(cổng 2)**
5. Có lúc nào bạn thử ghép bừa trên bảng cho tới khi game cho nộp không? (không / một lần / nhiều lần) **(cổng 3, đối chiếu với mã)**
6. Lần đầu nhìn thấy, bạn có nhận ra từng thứ này không: cái máy trạm, Mara, con dấu C-17, trạm giám sát? (có / không / không nhớ, từng cái) **(cổng 5)**
7. Bạn có để ý mức báo động trên tàu thay đổi trong ca không? Lúc nào? **(cổng 6)**
8. Âm nào báo thời gian trôi, âm nào báo có chứng cứ mới? (Có ô "tôi chơi tắt tiếng".) **(cổng 7)**
9. Áp lực khi phải xác nhận một việc, chấm 1 (không có) tới 5 (rất mạnh). **(cổng 8)**
10. Đi lại bình thường có tạo cảm giác bị tính giờ hay bị phạt không? (có / không, kèm vì sao) **(cổng 9)**
11. Trước vụ vỡ, Command có vẻ đã biết hay đang che chắn điều gì? **(cổng 10)**
12. Bạn bị rối hay kẹt ở đâu? (một thuật ngữ, không biết làm gì tiếp, bảng chứng cứ, điều khiển…)
13. Muốn chơi thêm ca không? (1–5) Với bản đủ 5 ca, bạn sẵn sàng trả bao nhiêu? (0 / dưới 5 USD / 5–10 USD / trên 10 USD) **(tín hiệu thị trường)**
14. Nếu được đổi một điều trong game, bạn đổi gì? Báo lỗi (nếu có) ghi ở đây, kèm ảnh chụp màn hình nếu được.
15. Không bắt buộc: email nếu muốn được trả lời hay ghi tên cảm ơn; có cho trích lời ẩn danh không (có / không).

Mười câu đầu đo đúng 10 cổng. Các câu hỏi không gợi ý đáp án đúng, và form không cho chọn sẵn kết luận, vì thứ tự và cách diễn đạt của các lựa chọn tự nó đã là gợi ý (R4, P2). Một lượt điền mất khoảng 7–8 phút.

**Dữ liệu góp ý là dữ liệu khách hàng (loại C):**
- chỉ Claude phân tích, không đưa cho model free;
- Minh tải bảng trả lời về `docs/playtest/` (thư mục này sẽ bị chặn khỏi git để không lộ email);
- email chỉ dùng để trả lời, xong việc thì xóa.

## 3. Kênh tìm người chơi (0 đồng quảng cáo)

Luật đăng bài lấy từ nghiên cứu ngày 17/10 trong `feedback-outreach.md` mục 1, có ghi nguồn ở đó. **Số góp ý là ước đoán, không phải số liệu.**

| Kênh | Luật chính, và cách để không bị coi là spam | Ước đoán góp ý thật |
|---|---|---|
| Bạn bè Việt (bộ tin `gui-ban-be-vi.md`) | Nhắn riêng từng người, không nhắn hàng loạt | 5–10 |
| Nhóm Việt mà Minh đã ở trong (Facebook, Discord) | Đọc luật nhóm trước; một bài; nói rõ có AI; trả lời mọi bình luận | 3–10 |
| itch.io "Get Feedback" | Một chủ đề cho mỗi dự án; ghi rõ cần góp ý gì; không chỉ thả link; nên góp ý cho 2 chủ đề của người khác trước | 2–6 |
| intfiction.org, "Beta Testing Requests" | Tài khoản mới chưa được mở chủ đề ngay (cần nuôi tài khoản 1–2 tuần); tuyển công khai nhưng nhận góp ý riêng; cảm ơn, không cãi | 2–6 (nhưng dài và kỹ) |
| r/playmygame | Phải có link trực tiếp tới game chơi được miễn phí; gắn flair [PC] (Web); phải là người làm game; khoảng một bài mỗi tháng. **UNVERIFIED:** luật lấy gián tiếp, và Reddit chặn đọc tự động (403), nên Minh phải tự đọc sidebar và bài ghim trước khi đăng | 3–8 |
| r/playtesters | Flair "Unpaid Playtest"; viết theo dạng xin người thử, không phải quảng cáo | 2–6 |
| Trang itch khi bật Public ("In development", có thẻ) | Không cần đăng bài; người tự tìm thấy | 0–10 |
| Discord: Twine, inkle, Godot (kênh showcase hoặc testing) | Đọc kênh luật trước; không chưa đọc luật đã thả link | 1–5 |
| CLB phát triển game QUT, buổi chơi thử | Sau kỳ thi; có thể ngừng sinh hoạt trong kỳ nghỉ hè (UNVERIFIED) | 0–6 |
| **Tổng** | | **khoảng 18–67, giữa khoảng 40** |

Muốn chắc có 50 thì cần thêm đợt thứ hai trên itch và Reddit sau lần sửa đầu, đăng vào chủ đề cũ chứ không mở chủ đề mới. Không dùng: r/gamedev (luật tự quảng cáo), r/DestroyMyGame (chỉ chấm video), TIGSource (rất vắng), và mọi kênh trả phí.

## 4. Bài nháp (Minh tự đăng)

Mọi bài đều nói rõ: miễn phí; khoảng 40 phút; chơi trên trình duyệt máy tính, cần bàn phím hoặc tay cầm (hoặc chuột ở bảng chứng cứ); đây là bản beta; **truyện và code viết cùng trợ lý AI Claude**, tranh nền, chân dung và ảnh bìa là ảnh AI (Gemini); bản dịch do máy làm.

### 4a. Nhóm Việt (Facebook, Discord)
```
Chào mọi người. Mình là du học sinh, đang làm một game trinh thám pixel nhỏ tên
Project Forge, làm cùng trợ lý AI (truyện và code viết cùng Claude, tranh nền và
chân dung có dùng AI vẽ). Game miễn phí, chơi trên trình duyệt máy tính, khoảng
40 phút, có tiếng Việt (bản dịch do máy làm).

Bạn là kiểm toán viên ca đêm trên một con tàu di cư: đọc dấu vết, xếp chứng cứ
lên bảng, nộp ba kết luận, và game không nói bạn đúng hay sai cho tới cuối.

Mình đang mở bản thử và cần khoảng 50 người góp ý. Chơi xong, game hiện một mã
ở thẻ cuối, bạn dán mã đó vào form (khoảng 7 phút, không cần email):
Game: [GAME LINK]
Form: [FORM LINK]

Lần đầu mở game chọn Tiếng Việt. Nhớ tắt bộ gõ tiếng Việt (Unikey/EVKey) khi
chơi, vì nó có thể nuốt phím W, S, D, E. Cảm ơn mọi người!
```

### 4b. itch.io "Get Feedback" (cũng dùng cho r/playtesters)
Tiêu đề: `Free browser mystery (~40 min) - looking for 50 playtesters: is the deduction fair?`
```
Project Forge is a short pixel detective game: you audit a night shift on a
generation ship, pin evidence to a case board and file three conclusions - and
the game never tells you if you were right until the end.

What I'd love to know: did you file each conclusion because of the evidence, or
did you guess? Where did you get stuck? A 7-minute form (no email needed); the
game shows a completion code on its last card to paste in.

Game: [GAME LINK]   Form: [FORM LINK]
Free, browser, ~40 min, keyboard or gamepad (mouse works on the board too).
Nine languages (machine-translated). Honest note on how it was made: the story
and code were written with an AI assistant (Claude); the backdrops, portraits
and cover are AI images; music, sound and UI are generated by the game's own
scripts. It's a beta - bug reports are very welcome.
```
Trước khi đăng: góp ý cho 2 chủ đề của người khác trên cùng board, và đính kèm 1 ảnh chụp màn hình bảng chứng cứ.

### 4c. r/playmygame
Tiêu đề: `[PC] (Web) Project Forge - a free 40-minute detective game where nothing tells you if you're right`
Nội dung như 4b, rút còn 5 dòng, kèm 1 ảnh GIF hoặc ảnh chụp. Đăng bằng nút "Make a Post" của subreddit, gắn flair [PC] (Web). Trả lời mọi bình luận trong 24 giờ đầu.

### 4d. intfiction.org (sau khi tài khoản được phép mở chủ đề)
Dùng bản (a) trong `feedback-outreach.md` mục 3, thay `[SECRET LINK]` bằng `[GAME LINK]`, thêm câu về mã hoàn thành và form. Giữ lối viết của diễn đàn: tuyển người công khai nhưng xin góp ý gửi riêng, có ghi chú nội dung và 2–4 câu hỏi đánh số.

## 5. Lịch theo tuần, và việc Minh phải tự bấm

Minh thi tới 06/11 (EFB201). Việc KDP và PIXon cũng dồn vào tuần 09–15/11, nên Forge chỉ nhận việc nhỏ.

| Tuần | AI làm | Minh bấm (ước tính) | Mục tiêu cộng dồn |
|---|---|---|---|
| 02–08/11 (thi) | Mã hoàn thành (Foreman), đặc tả form, chữ trang itch, bài nháp, bảng tổng hợp | Không gì. Tùy ý: trả lời "ok" cho build 62 (1 phút) | 0 |
| 09–15/11 | Ra build beta có mã hoàn thành; chạy thử link ở cửa sổ ẩn danh | (1) Duyệt đẩy build beta lên itch, giữ Draft hoặc Restricted, 2 phút. (2) Làm form, hoặc cho phép Claude điền qua Chrome, 10–20 phút. (3) Publish form, 1 phút. (4) Gửi bộ tin cho 5–10 bạn, 15 phút. (5) Tạo tài khoản intfiction.org, trả lời 2 chủ đề, 15 phút | 5–10 |
| 16–22/11 | Đọc 10 góp ý đầu, sửa lỗi chặn đường chơi, ra build mới | (6) Quyết định bật Public, 2 phút. (7) Đăng nhóm Việt (4a), 5 phút. (8) Góp ý 2 chủ đề rồi đăng itch Get Feedback (4b), 20 phút | 15–20 |
| 23–29/11 | Tổng hợp 10 cổng giữa chừng | (9) Đăng r/playmygame (4c), 10 phút. (10) Đăng r/playtesters (4b), 5 phút | 25–30 |
| 30/11–06/12 | Sửa vòng một nếu trượt cổng | (11) Đăng intfiction.org (4d), 10 phút. (12) Trả lời bình luận, khoảng 15 phút | 33–40 |
| 07–20/12 | Đăng tiếp vào chủ đề cũ (itch, Reddit); chốt số | (13) Đăng tiếp hai chủ đề cũ, 10 phút. (14) Kênh Discord, 10 phút | **khoảng 45–55** |
| khoảng 20/12 | Bảng quyết định theo 10 cổng | (15) Đọc 1 trang tóm tắt, chọn LÀM TIẾP / SỬA / DỪNG, 15 phút | 50 |

Tổng giờ của Minh khoảng 3–4 giờ trong 7 tuần. **Ngày dự kiến có 50 góp ý thật: khoảng 20/12/2026** (ước đoán; sớm nhất khoảng 13/12, muộn thì giữa tháng 1/2027).

## 6. Cổng sau 50 góp ý

Xem bảng ở ROADMAP-vi.md, mốc M3. Tóm tắt:
- **LÀM TIẾP** (ca 4–5, rồi trang Steam): đạt cổng 2 (kết luận có dẫn chứng ≥ 63%) và cổng 3 (đoán bừa ≤ 25%); đạt ≥ 8/9 cổng người chơi; và ≥ 2/3 tín hiệu thị trường (≥ 50% muốn chơi thêm, ≥ 25% sẵn sàng trả từ 5 USD, số mã / lượt chơi trình duyệt ≥ 15%).
- **SỬA MỘT VÒNG** (tối đa 2 vòng, theo thiết kế gốc): trượt cổng 2 hoặc 3, hoặc trượt từ 2 cổng trở lên.
- **DỪNG hoặc ĐỔI HƯỚNG:** sau 2 vòng vẫn trượt; hoặc dưới 20 góp ý thật sau 6 tuần; hoặc tín hiệu thị trường dưới một nửa ngưỡng.

## 7. Checklist trước khi đẩy bản open beta

Hiện trạng: itch đang là build 61 (Draft). Build 62 đã export và kiểm xong, nhưng chưa đẩy. `main` đi trước GitHub nhiều commit, chưa push.

- [ ] **Mã hoàn thành** trên thẻ cuối, kèm `tools/check_completion_code.py`. Câu chữ mới dịch đủ 9 ngôn ngữ, chữ vừa khung.
- [ ] **Dòng mời góp ý trong game:** thẻ cuối ghi "Dán mã này vào form góp ý, link ở trang game". Chưa gắn link cứng vào game, vì link form có thể còn đổi.
- [ ] **Qua đủ cổng kỹ thuật:** TESTS, RUN_CERT (en, pad, vi), WALK_AUDIT, MOUSE_CERT, EXPORT_VERIFIED; nhạc giữ nguyên từng byte.
- [ ] **Trang itch** (sửa từ `itch-page.md`):
  - [ ] Dòng đầu "Open beta: 15–20 minutes of your feedback helps", kèm link form.
  - [ ] Câu viết cùng Claude và đoạn "How it was made" (đã có).
  - [ ] Mục **AI Disclosure** trên trang sửa dự án đã gắn thẻ đúng. Bắt buộc theo itch quality guidelines; thiếu thì có thể bị gỡ.
  - [ ] Ghi chú ngôn ngữ (đã có).
  - [ ] Mục "Lỗi đã biết": mất thẻ "ĐÃ NỘP" hay đoạn kết nếu đóng game đúng lúc đó; nhật ký ca giữ ngôn ngữ lúc viết.
  - [ ] Cách báo lỗi: câu 14 của form, hoặc bình luận trên trang.
  - [ ] Ảnh chụp màn hình mới (bảng chứng cứ có chuột).
- [ ] **Chế độ hiển thị:** Draft chỉ cho chơi trên trình duyệt (bản Windows không tải được) và người lạ không tìm thấy. Open beta cần **Public**, hoặc Restricted có mật khẩu. Minh quyết.
- [ ] **Form:** đã publish và nộp thử một lần bằng mã thật, rồi xóa bản nộp thử. Bảng trả lời để riêng tư. Câu về quyền riêng tư có ở đầu form.
- [ ] **Mở link game ở cửa sổ ẩn danh** (chưa đăng nhập), chơi 1 phút.
- [ ] **Bộ tin cho bạn bè:** thêm câu về mã hoàn thành và link form.
