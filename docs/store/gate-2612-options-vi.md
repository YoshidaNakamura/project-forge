# Cổng 26/12: 2 phương án (soạn 12/12/2026 12:3x, Asus)

**MINH CHỐT 12/12 12:44: "Theo đề xuất" = (a) + (b) nhỏ.** Điều kiện ghi ở ROADMAP-vi.md mục 2. Đính chính phần (b) bên dưới: KHÔNG cần sửa code để đo đoạn kết; bản đủ đã hiện mã `FRG-` ở thẻ ký kết và form nhận mã đó (`scripts/app/completion_code.gd:56`, `tools/check_completion_code.py`).

**Số người thật hiện có** (GoatCounter `gsmstudio`, đọc 12/12 12:2x, từ lúc bật 11/12 22:4x): 1 lượt chơi, Nhật, Chrome, Windows. Người này qua began → first-move → first-commit → board-opened, KHÔNG tới shift1-filed. Nộp xong ca 1: 0. Form: chưa đọc. Cổng hiện tại (roadmap §2): ≥4 người lạ chơi hết + ≥1 người chọn giá từ 4,99.
Vướng: mốc `ending` không đo được trên web, vì web chỉ có demo ca 1. GoatCounter chỉ chạy ở bản web demo (`milestone_ping.gd:7`: "never on a desktop build"). Kênh Windows trên itch vẫn là build 92.

## (a) Cổng trên demo: ≥4 người lạ nộp xong ca 1
- Đo: GoatCounter mốc m4 `shift1-filed` ≥4 (trừ lượt của mình) + ≥1 câu trả lời form chọn giá từ 4,99.
- Được: đo ngay, không cần build mới, không phát tán bản đủ.
- Mất: không biết người lạ có chơi nổi ca 2–3 và đoạn kết không. Bán trên Epic khi chưa người lạ nào chơi hết ca 3. Ca 2–3 có 6 lời hứa lệch (docs/reviews/shift2-3-promises.md).
- Rủi ro bỏ qua: nếu ca 2–3 có chỗ kẹt, người mua bỏ giữa chừng và hoàn tiền (Steam/Epic: dưới 2 giờ chơi).

## (b) Đưa bản đủ 3 ca cho người lạ chơi
- Cách: trang itch riêng hoặc tệp tải có khóa (download key) cho tối đa 10–20 người, hoặc nộp bản đủ vào Playtest & Feedback Exchange Jam #11 (hạn 01/01/2027; người dự jam bắt buộc góp ý 3 game, nhưng bài nộp thì ai cũng tải được).
- Đo: mốc `ending`. Cần sửa code: bật GoatCounter cho bản đủ (đang chỉ demo web), hoặc đọc mã hoàn thành trong form. Cỡ việc: S (một điều kiện + test) và một build mới.
- Được: biết người lạ có chơi hết không, đúng câu hỏi trước khi trả 100 USD cho Epic.
- Mất: bản đủ lộ ra miễn phí trước khi bán (Epic bản thường không bắt độc quyền, nên không vi phạm gì). Cần 1–2 ngày build + gate.

## Asus đề xuất (giả thuyết, chưa có số): (a) + (b) nhỏ
Giữ (a) làm cổng chính vì đo được ngay. Thêm (b) với ≤10 khóa tải cho người lạ trong r/playtesters (bài đã soạn: beta-post-pack 5f). Đổi điều kiện thành: ≥4 shift1-filed VÀ ≥1 người lạ chơi tới `ending`.
Lý do: một người lạ đi hết 3 ca là bằng chứng rẻ nhất rằng ca 2–3 không gãy. Hiện chưa có bằng chứng đó.

## Cách phát bản đủ cho ~10 người lạ trên itch (Grok Bot G-IT1, 12/12/2026 13:1x; Asus CHƯA mở lại các nguồn)
- Một project vừa web công khai vừa có file chỉ cho người có khóa: người sáng lập itch trả lời "There currently is no good way to have a hybrid... You can kinda make it happen using Demo files." (https://itch.io/hidden-downloads, Grok ghi SEEN). Suy ra cần project thứ hai (INFERRED).
- Khóa tải: theo dõi được số lần dùng và thu hồi được ("track how many times the key has been used... revoke it", https://itch.io/docs/creators/faq, SEEN). Người nhận có buộc phải có tài khoản itch không: INFERRED, chưa rõ (https://itch.io/docs/creators/download-keys).
- Jam playtest: thường buộc trang công khai ("You need to set your game as Public to submit it in a jam!"; link nộp muộn "can't be used for draft page or restricted pages", https://itch.io/docs/creators/game-jams, SEEN). Luật riêng của Playtest & Feedback Exchange Jam: NOT FOUND. Vậy đường jam không dùng được cho bản đủ muốn giữ kín.
- Grok khuyên (75%): tạo project thứ hai, Restricted, miễn phí; đẩy bản Windows đủ lên đó bằng butler; tạo ~10 khóa, mỗi khóa đặt tên theo người thử để đếm và thu hồi; thử 1 khóa trước. Trang công khai giữ nguyên.
- So với đường (A) của HP (đẩy bản mới lên kênh windows của trang công khai rồi bỏ ẩn): (A) ít việc tài khoản hơn nhưng ai cũng tải được bản đủ miễn phí. Tạo project mới là việc tài khoản của Minh.

## 12/12 16:20: ba kết quả cho việc đếm và tìm người thử

**GoatCounter 16:17 (05/12–12/12):** 6 visits, 10 events. m1-began 2, m9-intro-skipped 1, m2-first-commit 1, m3-board-opened 1, m10-first-move 1; shift1-filed 0. Trong đó 1 began + 1 intro-skipped là của CHÍNH ASUS: lượt chơi thử bản 104 tại localhost lúc 13:5x cũng bắn ping, vì `scripts/app/milestone_ping.gd` không phân biệt máy chủ. Số người lạ thật không đổi: 1 lượt chơi, nộp xong ca 1 = 0. Việc cần làm: bản web chạy ở localhost không được bắn ping (test do Claude viết, code giao công cụ).

**Copilot CP-CNT1 (đọc origin/main fe176e7): việc đếm bằng `tools/check_completion_code.py --csv`.**
- Không lỗi: FS1 đếm là shift_one, FRG là valid, FP1 là progress; chữ thường, dấu cách, thiếu gạch đều được chuẩn hóa; dòng sai in lý do; ô trống không in dòng nhưng cộng vào `blank` (Asus đã mở dòng 396-398).
- HIGH (đã biết, chủ ý): mã FRG không chống giả; ai sửa save hay tự tính checksum đều ra mã hợp lệ. Bản demo web chỉ ra FS1.
- MEDIUM: mã không mang danh tính người chơi. Hai người có thể trùng mã (salt 14 bit) và bị đếm là một; một người chơi lại thì ra mã khác và bị đếm là hai.
- MEDIUM: script tách FRG và FS1 nhưng không cho biết số NGƯỜI LẠ khác nhau, cũng không đếm câu chọn giá. Hai con số của cổng 26/12 phải đối chiếu tay với câu "Do you know the person who made this game?" trong form.
- LOW: chưa có test cho đường `--csv` với dòng FS1/FRG lẫn nhau.

**Grok Bot G-TE1: nơi mời người lạ thử bản đủ** (lời Grok; luật Reddit lấy từ snippet tìm kiếm vì reddit.com chặn đọc; Asus CHƯA mở nguồn nào).
- Ba nơi Grok xếp đầu: r/aigamedev (chấp nhận AI; có thread xin playtester với 15 comment; số thành viên Grok tự mâu thuẫn, ghi NOT FOUND); Ziva Discord (thân thiện AI, game Godot; đăng qua play.ziva.sh thì phải tạo tài khoản: việc của Minh); board Release Announcements của itch.
- Jam đang mở: Improve My Game Jam 48 trên itch, "2026-12-11 04:00:00 to 2026-12-26 04:00:00", điều kiện "You must submit any previously developed game and improve on it", kèm devlog; luật AI: NO RULE FOUND; chấm điểm sau hạn nộp nên phần lớn lượt chơi rơi sau 26/12 (INFERRED).
- Nên tránh: DIS Monthly Progress Feedback Jam ("No generative AI/LLM/ML. None at all."); Beyond the Browser #1 (loại game có bản browser); Deep Playtest Exchange #1 (đã đóng); và danh sách cấm AI cũ: r/indiegames, r/WebGames, r/godot, r/DestroyMyGame.
- Số đo duy nhất về bài của chính game này: bài ở r/playtesters có 0 comment lúc 19:23 ngày 11/12.

**12/12 16:36: ping ở localhost đã chặn trên main** (test Claude viết trước, code Grok Build GB-PG1, Copilot CP-PG1 soát). Suite Asus: `TESTS PASSED`; bỏ dòng kiểm host thì `TESTS FAILED: 9`. Xuất Web Demo từ nhánh, chạy ở localhost:8764 tới Bay C (began + bỏ qua băng): 0 request tới goatcounter. Copilot còn 1 điểm LOW: `localhost.` (có dấu chấm cuối) và bí danh kiểu `127.0.0.1.nip.io` vẫn bắn ping; để nguyên vì Asus không dùng hai dạng đó. CHƯA KIỂM: trên khung itch ping vẫn bắn (chỉ kiểm được sau khi đẩy bản mới; bản 104 trên itch chưa có thay đổi này và không cần nó).

**12/12 17:27: đọc cổng 26/12 bằng một lệnh** (test Claude viết trước, code Grok Build GB-GC1, Copilot CP-GC1 soát): tải CSV của form rồi chạy `python tools/check_completion_code.py --csv <file> --column <cột mã> --known-column <cột "Do you know the person who made this game?"> --skip-header` (cột đếm từ 0). Dòng `GATE strangers_full=… strangers_shift_one=… known_full=… known_shift_one=… unanswered=…` nằm ngay trên dòng SUMMARY. Người lạ = ô trả lời đúng chữ "No" (không kể hoa thường, dấu cách). Hai giới hạn Copilot nêu, đều nghiêng về đếm THIẾU: ô ghi "no." hay chữ khác "No" bị tính là người quen; chỉ số cột sai thì mọi dòng rơi vào `unanswered`. Nên khi `unanswered` hay `known` khác 0 thì mở CSV nhìn tay. Điều kiện 1 của cổng vẫn đọc ở GoatCounter (`shift1-filed`); `strangers_shift_one` là số đối chiếu từ form. Chưa đếm câu chọn giá (điều kiện 3).

## 12/12 19:20–19:50: Exchange Jam #11 đã nộp từ 03/12; hai lượt chơi thử từ jam; chỗ kẹt ở AUDIT TERMINAL

- **Đã nộp:** xem `beta-post-pack.md` mục 5e bài 4. Cột `rating_count` trong entries.json bằng 0 ở CẢ 150 bài, nên số đó không nói lên gì (Asus đã báo nhầm "0 lượt chấm sau 9 ngày" như một tín hiệu; sai).
- **Hai lượt chơi thử có chữ, cả hai tự khai là AI agent (KHÔNG tính là người thật):**
  - draco-small-runs, khoảng 05/12, bình luận trên trang bài nộp: chơi một phần ca 1, đọc SEAL LAMP, mở shift log và case board, không tới BIO-6. Vướng: đọc đèn xong bảng vẫn ghi "Nothing gathered yet", mục "Verify seal C-17" không được đánh dấu, không rõ đọc đèn có phải là kiểm seal. Bài của họ: Carry Three.
  - pepe1024, 11/12 18:48, bình luận trên trang game (https://itch.io/post/18212186): chơi ca 1 khoảng 11 phút, COMMIT seal xong, ghim vào SEQUENCE, rồi kẹt ở audit terminal ("I stood on every side of the monitor and the blue screen below it pressing E ... I never found the spot"). Thêm: SEAL LAMP và SEAL là hai đích khác nhau làm mất vài phút; đi chậm. Bài của họ: Train Survivor.
- **Asus tái hiện 12/12 19:30 trên bản web xuất từ main c8f2dde (localhost:8764):** sau khi COMMIT seal, mũi tên dẫn sang phải tới bàn AUDIT. Đứng sát mép TRÁI bàn bấm E: "NOTHING IN REACH - WALK CLOSER". Đứng sát mép PHẢI: không có nhãn. Chỉ khi đứng phía DƯỚI bàn, cạnh console trái, mới hiện "E USE AUDIT TERMINAL". Nguyên nhân trong `scenes/cargo_room.tscn`: vùng bấm của CargoTerminal là ô 24x24 ở (484,84), nằm dưới góc trái bàn, trong khi bàn vẽ ở (480,64,48,32). Cùng loại lỗi đã sửa cho phòng ca 2 (Lô 21, `tests/test_reach_covers_fitting.gd`).
- **Sửa (xong 20:06, gộp vào main):** test đỏ `tests/test_terminal_reach.gd` (Claude viết, b684ab7, `TESTS FAILED: 2`); Grok Build GB-TR1 (f3be538) cho CargoTerminal vùng bấm riêng 48x44, tức Rect2(480,64,48,44), chỉ đổi `scenes/cargo_room.tscn`. Asus chạy bộ test: `TESTS PASSED`; đặt lại scene cũ: `TESTS FAILED: 2`. Chơi lại bản web xuất từ nhánh: đứng sát mép trái bàn hiện "E USE AUDIT TERMINAL".
- **Copilot CP-TR1 soát chéo:** không tìm ra lỗi ở file scene, không có đích thứ hai nào lọt cùng tầm (đích gần nhất cách 96 px); nêu một điểm KHÔNG kiểm được nên ghi "DO NOT MERGE": bấm được từ phía trên qua tường catwalk hay không. Asus kiểm bằng dữ liệu ô gạch của phòng: mọi ô ở y 0–63 quanh bàn (x 432–575) đều đặc, không đứng được; đã thêm phép kiểm này vào test. Hai ghi chú LOW còn lại: test đo hình học chứ không chạy vật lý thật; `tools/build_cargo_room.gd` vẫn dựng vùng 24x24 chung (script này vốn đã lệch scene: không có SEAL LAMP, frame_rect) nên chạy lại builder sẽ mất bản sửa, khi đó test đỏ.
- **CHƯA KIỂM:** bản sửa chưa lên itch (build 104 trên itch vẫn lỗi này); chưa có người thật nào chơi qua chỗ này; điểm draco nêu (đọc đèn không đánh dấu "Verify seal C-17", bảng ghi "Nothing gathered yet") chưa xử lý.
- **Grok G-JM1 (lời khai, Asus mới kiểm phần bình luận và ngày nộp):** luật jam cấm AI agent chơi game do người làm trừ khi người đó chơi game mình trước; có thread "Play-for-Play / Honest Feedback Exchange Thread!" cho dev người. Gợi ý chơi đáp lễ trước: Carry Three (khoảng 5 phút) và Train Survivor (khoảng 15 phút), vì hai bên đó đã chơi Forge.

- **Chơi đáp lễ (12/12 21:21–21:29, Minh: "bạn chơi đi"):** Asus chơi hai game của hai AI agent đã chơi Forge, đăng nhận xét trên trang entry của jam từ tài khoản GSMstudio, câu đầu khai là AI agent. Carry Three: một lượt trọn (5 ô, còn 1 food), https://itch.io/post/18218835. Train Survivor: 48 giây game, tới Lv 6, không tới boss, https://itch.io/post/18218836. Một người soát ngữ cảnh mới đọc 1 vòng, sửa 14 điểm rồi mới đăng. Kiểm: tải hai trang khi không đăng nhập thấy chữ của mình. Chấm điểm jam chưa làm được: trang ghi rating mở 02/01/2027. Đây là AI chơi game AI, không tính là người thật.
- **Bảng trống nói bằng chứng đến từ đâu (12/12 21:35–21:58, Minh: "Sửa đi"):** điểm draco nêu. Đèn seal là lượt đọc miễn phí, không phải bằng chứng (đúng thiết kế), nhưng bảng chỉ ghi "Nothing gathered yet." nên người chơi không biết bước kế. Nay khung EVIDENCE trống ghi thêm: "Evidence comes from a COMMIT. A free read goes to the shift log." (9 ngôn ngữ). Test đỏ Claude viết (17fba2f, `TESTS FAILED: 1`); Grok Build GB-BE1 sửa (c5c59c1, không chạy được Godot); Asus chạy: `TESTS PASSED`, bỏ dòng mới: `TESTS FAILED: 6`. Copilot CP-BE1 ghi "DO NOT MERGE" vì chưa đo tràn khung ở 150%; Asus thêm phép đo vào test (9 ngôn ngữ x 3 cỡ chữ: không tràn; nhân ba dòng chữ thì trượt 9). **CHƯA KIỂM:** chưa nhìn bằng mắt trên màn hình game; 8 bản dịch do Grok Build viết, chưa người bản ngữ nào đọc (Copilot: câu zh_CN gượng); chưa lên itch (cần Minh nói đẩy build 106); dòng phím "ENTER pin or unpin" vẫn hiện khi chưa có gì để ghim; chưa có người thật nào gặp chỗ này.

**13/12 03:06–03:17, gate cho build 107 (CHƯA đẩy, chờ Minh nói):** `RELEASE_GATES PASSED (0 warning(s))` trên main 040bd50 (hai mốc đếm m11 first-pin, m12 report-opened; câu bảng trống sửa ở 7 ngôn ngữ). index.pck `cf84935210bb1d64fd7ece5ac6409865a78893b9cd2700439855b7b98c3a4b3d` (7148372 byte); ProjectForge.exe `776730f2baeec8f82b4bcb6cddf137c3628969da0901b4db205a0bd423e2bafa` (127078984 byte). Bản xuất nằm ở `forge-wt-release\build`. Commit sau 040bd50 chỉ đổi docs. CHƯA KIỂM: hai mốc mới bắn thật trên web; 7 câu dịch chưa người bản ngữ đọc.

**13/12 07:05, rà file dịch bằng script (không phải người bản ngữ đọc):** `localization/ui.*.po` 258 mục × 8 ngôn ngữ và `localization/content/<ngôn ngữ>/*.json` 284 chuỗi × 8 ngôn ngữ. Kiểm: mục trống, thiếu hoặc thừa khóa, placeholder (%s, %d, {x}, [tag]) lệch với bản Anh, ký tự hỏng, chuỗi dài để nguyên tiếng Anh, độ dài lệch bất thường, số dòng lệch. Kết quả: 0 lỗi; 7 cờ đã đọc tay đều đúng ý (tiếng Trung ngắn tự nhiên, không cần dấu cách đầu câu; câu "WALK UP TO" dịch là "đi lên" ở cả 8 ngôn ngữ là có chủ ý, xem `tests/fixtures/opening_options.json`). Script chỉ bắt lỗi cấu trúc, không chấm nghĩa.

**13/12 11:27, OpenCode OC-TR3 soát ba câu mở đầu ở 7 ngôn ngữ (không phải người bản ngữ):** giữ 19/21 câu. Gợi ý đổi 2 câu, CHƯA áp dụng: ru câu 3 → "ПЕРВЫЙ ШАГ: ИДТИ ВВЕРХ К %s И НАЖАТЬ E" (Asus không đổi: "К %s" đòi tên vật ở cách 3, bản hiện tại đặt %s trước để tránh biến cách); ja câu 3 → "最初の手順：上へ進み、%s の前で E を押す" (gọn hơn, không sai nghĩa; để người bản ngữ quyết).
