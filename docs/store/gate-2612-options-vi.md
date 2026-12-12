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
