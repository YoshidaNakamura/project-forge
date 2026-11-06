# Project Forge: 4 quyết định cho tối 06/11 (D1–D4)

## Minh đã chọn ngày 06/11 (THE SYSTEM chuyển)

- **D1:** beta **miễn phí**. Sẵn lòng trả tiền đo bằng form câu 13.
- **D2:** mở beta công khai **07/11**, đóng **30/11**.
- **D3:** **chờ** số liệu beta, chốt chỗ bán ngày **23/11**. Chưa làm achievements, chưa mở tài khoản cửa hàng nào.
- **D4:**
  - thêm dòng "© 2026 GSMstudio. All rights reserved. Do not decompile or reverse-engineer." ngay, trong game và trên trang itch. Màn credits đã có từ build 64; chữ cho trang itch nằm trong itch-page.md;
  - lưu mã băm và ngày của từng build (`builds.md`);
  - mã hóa PCK để làm trước bản bán.

Phần dưới là bản đề xuất gốc, giữ lại để đối chiếu.

Soạn ngày 05/11 theo danh sách tổng `AI-Automation\plans\TONG-LUC-06-11.md`. Minh trả lời một lượt; mỗi mục có lựa chọn Claude khuyên.

## D1. Giá beta trên itch (9–30/11)
- **A. Miễn phí**: Claude khuyên chọn. Giữ an toàn đường Epic First Run, vì FAQ của Epic nhận "beta có giới hạn thời gian". Sẵn lòng trả tiền được đo bằng form câu 13.
- **B. Trả tiền tùy ý, tối thiểu 0**: đo được tiền thật, nhưng Epic có thể coi đó là đã bán; FAQ không nói rõ.

## D2. Mở beta ngày 07/11 thay vì 09/11
- **Khuyên: có**, nếu sáng 07/11 Minh làm được buổi bấm (publish form, bật Public, đăng một lượt theo `beta-post-pack.md`, tổng 60 phút).
- Nếu chọn mã hóa PCK (D4.1) trước khi bật Public, thì mở beta lùi sang tối 07/11 hoặc 08/11 để kịp build.

## D3. Chọn chỗ bán ngay hay chờ 23/11
Claude đã kiểm trên trang chính thức của Epic (05/11):
- **First Run bắt buộc có Epic Games Store achievements** trong game bản PC. Hết 6 tháng độc quyền thì game phải chơi chung được với các bản PC ở cửa hàng khác; Forge chơi một người nên điều này không ảnh hưởng.
- Ngoài First Run, Epic chỉ bắt achievements nếu game đã có achievements ở cửa hàng PC khác. Forge chưa có ở đâu, nên không bị bắt.

Ước công làm achievements cho Forge (chỉ cần nếu vào First Run):
- **Claude và worker: 12–20 giờ**, gồm:
  - gắn EOS SDK vào Godot bằng một plugin mã nguồn mở, phải đọc mã và giấy phép trước khi cài;
  - đăng nhập Epic;
  - 8–12 thành tựu và icon (vẽ bằng script);
  - test.
- **Minh: 1 giờ 30 phút**, gồm tạo thành tựu trên Dev Portal và thử bằng launcher.
- Chỉ bắt đầu được khi đã có tài khoản và sản phẩm trên Epic. Phải xong trước bản trả tiền đầu tiên ngày 28/01/2027.

Lựa chọn:
- **Chọn Epic First Run ngay (Claude nghiêng, 55%):**
  - mở tài khoản Epic ngày 07/11, vì giấy tờ và thuế mất tới 2 tuần;
  - đi Epic trước thì 6 tháng sau vẫn lên được Steam;
  - rủi ro: phí 100 USD trả sớm, sẽ mất nếu ngày 01/12 quyết định DỪNG.
- **Chờ 23/11** để có số liệu beta trước khi trả phí.

## D4. Bảo vệ IP trước khi bật Public
1. **Mã hóa PCK:** tùy chọn, Claude khuyên làm trước bản trả tiền, không bắt buộc trước beta.
   - **Cách làm:** build export template của Godot 4.7.1 từ mã nguồn trong WSL, nhúng khóa AES-256 qua biến `SCRIPT_AES256_ENCRYPTION_KEY`, rồi đặt bộ lọc mã hóa trong preset.
   - **Giờ:** Claude 2 giờ làm, máy chạy 2–3 giờ, tổng 4–6 giờ. Minh: 1 phút duyệt tải.
   - **Cần tải** (Minh duyệt): mã nguồn Godot 4.7.1 (50 MB), MinGW cho WSL (500 MB), Emscripten cho bản web (1,5 GB).
   - **Giới hạn:** tài liệu Godot nói khóa vẫn nằm trong file chạy, nên chỉ chặn được người tò mò, không chặn được người quyết tâm. Bản web có mã hóa được không thì tài liệu không nói; Claude sẽ thử thật.
2. **Dòng "© 2026 GSMstudio. All rights reserved."** trong game (màn credits) và trên trang itch: Claude làm 10 phút, khuyên làm ngay.
3. **Bằng chứng tác giả:** mỗi lần đẩy build, ghi mã băm SHA-256 của file build, commit git và ngày vào `docs/store/builds.md`. Claude làm tự động ngay từ lần đẩy 06/11; khuyên làm.
4. **Tên thương mại và nhãn hiệu:** để sau khi chọn chỗ bán.

## Trả lời mẫu (Minh chép, sửa chữ cái nếu muốn)

`D1 A · D2 có · D3 Epic ngay · D4: 1 sau beta, 2 có, 3 có`
