# Project Forge - toàn bộ kịch bản (tiếng Việt)

Tạo bởi tools/export_script.py --locale vi từ content/*.json qua lớp dịch localization/content/vi/ - không sửa tay.

Một trò chơi trinh thám ca đêm trên một con tàu di cư, gồm ba ca trực (khoảng bốn mươi phút). Người chơi là một kiểm toán viên hồ sơ: đi lại, đọc và sắp xếp chứng cứ trên bảng chứng cứ là miễn phí; xác nhận một phát hiện tiêu một trong số lượt có hạn và đẩy ca trực tiến lên. Mỗi ca kết thúc khi người chơi nộp một kết luận; không ca nào cho biết kết luận đó đúng hay sai. Sau ca thứ ba, trò chơi hỏi một câu hỏi cuối với bốn lựa chọn, và kết thúc phụ thuộc vào lựa chọn đó và vào số kết luận đúng trong ba kết luận đã nộp. Nhân vật: kiểm toán viên (người chơi, không tên); Mara Vale (nữ), công nhân khoang hàng ở Khoang C; I. Ilyan, giám sát khoang (chỉ nghe qua bản ghi âm); Tiến sĩ Sofi Rask (không dùng đại từ có giới tính, gọi bằng tên), nhà khoa học của vòng trồng trọt; Ester Holm (nữ), người giữ lưu trữ ở khu giam giữ; Adeyemi, giám sát các ca sau; DV-4, một đối tượng bị giam ở dãy giam giữ; Bộ Chỉ huy, thẩm quyền đứng trên tất cả.


---

## Ca 1 - Khoang hàng C — Niêm phong bị phá

**Câu hỏi của ca này:** Ai đã phá niêm phong, và vì sao hồ sơ lại chỉ về phía Mara Vale?

**Số lượt:** 7 lượt làm thời gian trôi.

### Lời dặn đầu ca (Giám sát khoang Ilyan, ghi âm)

> Ca đêm, Khoang C. Từ hai mươi ba giờ đêm nay tôi không có mặt ở khoang, nên tôi dặn bạn qua bản ghi âm: kiểm tra niêm phong C-17, đối chiếu BIO-6 với bản kê hàng, xác nhận Làn 2. Thứ gì đã có chữ ký xác nhận tức là đã đối chiếu xong — đừng mở lại. Chỉ ghi những gì bạn chứng minh được. Bộ Chỉ huy muốn khoang xong xuôi trước giờ thức dậy.

### Ca trực diễn ra thế nào (trang riêng, sau lời dặn)

> Đi lại, đọc và mở bảng chứng cứ không tốn lượt. Mọi thứ đánh dấu XÁC NHẬN tốn một trong 7 lượt của đêm nay. Nộp báo cáo từ bảng chứng cứ (B). Trước khi nộp, bạn vẫn còn kịp làm một việc không ai giao cho bạn.

### Nhiệm vụ hiện trên màn hình

- Kiểm tra niêm phong C-17
- Đối chiếu thùng BIO-6
- Xác nhận làn chuyển

### Người chơi có thể làm gì

Mỗi mục là một vật hoặc một người trong phòng. Mục *xác nhận* tiêu một lượt và đẩy đồng hồ ca tiến lên; mục *đọc* là miễn phí. Điều kiện cho biết việc gì phải xảy ra trước.

#### seal_c17 (vật, xác nhận - thời gian trôi)

*đóng lại khi đã có: seal_logged, report_only*

Lời nhắc: "Ghi lại tình trạng niêm phong C-17 và sàn phía sau?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Vạch sơn niêm phong bên ngoài đè lên dấu nguy hiểm, quét một lượt liền, trên vạch không có vết cắt. Trên sàn: một vệt nóng chảy thẳng từ giá đỡ 2-4 đến cửa khoá chuyển hàng, và một chuỗi dấu giày đi vào rồi đi ra qua lồng. Vạch sơn được quét sau khi giá đỡ đã trống. Không gì ở đây cho biết ai làm.

*Chứng cứ được lưu:* **Niêm phong C-17, làm lại sau sự việc** (từ Niêm phong C-17)

> Vạch sơn niêm phong bên ngoài chạy đè lên dấu cảnh báo nguy hiểm bên trong chứ không nằm dưới nó, một đường sơn còn ấm từ góc này sang góc kia, không vết cắt, không chỗ bong. Bên trong, một vệt nóng chảy kéo thẳng một mạch từ giá đỡ 2-4 đến cửa khoá chuyển hàng, không chỗ nào rẽ, không vết bánh xe hai bên. Một chuỗi dấu giày băng qua vệt đó từ lồng ngoài, dừng ở giá đỡ trống, rồi quay ra qua lồng.

#### cargo_terminal (máy trạm, xác nhận - thời gian trôi)

*cần: seal_logged; đóng lại khi đã có: manifest_checked, report_only*

Lời nhắc: "Đưa dòng lệnh chuyển BIO-6 vào nhật ký ca của bạn?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> BẢN KÊ BIO-6 · LÔ CON 6-C · ORIG-ACC VG-0031 | 23:10 GIỮ | 23:12 CHUYỂN | HẠNG K-BLACK | NGƯỜI THAO TÁC — | XÁC NHẬN I. ILYAN. Lô con là một phần của một lô; ORIG-ACC là mã lưu trữ mà lô mang khi được xếp kệ lần đầu. Dòng lệnh chuyển được in đè lên mực của chữ ký xác nhận, chứ không nằm dưới nó. Con dấu nằm trong khay để ngỏ, cạnh một biên nhận chuyển chỗ ngủ đông cho ba suất ngủ đông đứng tên họ của chính ông. Trên thẻ các hạng phê duyệt của ông, K-BLACK bị gạch bỏ và không được thay.

*Chứng cứ được lưu:* **Chữ ký xác nhận dưới dòng lệnh chuyển** (từ Máy trạm hàng hoá)

> BIO-6 ở trạng thái GIỮ từ 23:10 và CHUYỂN từ 23:12, hạng K-BLACK. Ô người thao tác để trống, không phải bị che — chưa từng có gì được gõ vào đó. Chữ ký xác nhận của giám sát bên dưới là một con dấu cao su, và dòng lệnh chuyển in đè lên mực dấu, nên tên I. Ilyan đã có trên trang giấy trước khi có lệnh chuyển. Trên thẻ các hạng phê duyệt dán phía trên, bốn hạng có số máy lẻ của bàn do chính ông viết tay; số của K-BLACK bị gạch bỏ và không được thay, nên không thẻ nào ở bàn ông có thể phê duyệt một lệnh chuyển K-BLACK.

#### cargo_terminal (máy trạm, xác nhận - thời gian trôi)

*cần: audit_recovered; đóng lại khi đã có: side_channel_spent, receipt_pulled, report_only*

Lời nhắc: "Rút biên nhận chuyển chỗ ngủ đông khỏi khay của Ilyan?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> CHUYỂN CHỖ NGỦ ĐÔNG 88-C · ba mã ngủ đông, họ ILYAN · từ khu chung lên tầng đánh thức ưu tiên · ĐÃ DUYỆT, cấp Bộ Chỉ huy · không ghi phí. Ngày ghi trên đó cùng tuần với lúc số máy lẻ K-BLACK trên thẻ của ông bị gạch. Ba chỗ: vợ và hai con ông. Trên đó không có gì bất thường. Đó là cái giá cho sự im lặng của ông. Bạn đặt nó lại đúng góc như lúc tìm thấy.

*Chứng cứ được lưu:* **Ba chỗ ngủ đông, nâng hạng, miễn phí** (từ Máy trạm hàng hoá)

> Vợ và hai con của Ilyan được chuyển từ khu ngủ đông chung lên tầng đánh thức ưu tiên, theo một phê duyệt của các cấp Bộ Chỉ huy không ghi khoản phí nào, đề ngày cùng tuần với lúc số máy lẻ K-BLACK trên thẻ của ông bị gạch bỏ. Biên nhận không có gì bất thường. Đó là cái giá cho sự im lặng của ông.

#### mara (hội thoại, xác nhận - thời gian trôi)

*cần: manifest_checked; đóng lại khi đã có: mara_questioned, report_only*

Lời nhắc: "Hỏi Mara về dấu giày bên trong C-17?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Cô ngồi trên sàn, lưng tựa khung lồng, đúng chỗ người ta bắt bạn ngồi khi muốn ai cũng thấy bạn. Cô nói cô vào lúc 23:18, khi giá đỡ đã trống từ trước, và cô không ra về tay không. Thứ cô lấy, cô không chịu gọi tên: đó là tất cả những gì tổ của cô có, và một khi bị ghi lại thì nó thành của người ta, coi như không còn nữa.

#### mara (hội thoại, xác nhận - thời gian trôi)

*cần: audit_recovered; đóng lại khi đã có: side_channel_spent, mara_lingered, report_only*

Lời nhắc: "Ở lại với Mara trong lúc khoang bị đóng?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Cô nói với khung lồng nhiều hơn là với bạn. Bốn lệnh dừng đã ký từ khi cô được điều chuyển — hai trong số đó cho những ca mà sổ giường ngủ ghi cô đang ngủ. Vì ký một chữ là xong lệnh dừng, còn ra điều trần thì cả tổ phải vào chung một phòng với Bộ Chỉ huy. Bạn hỏi vì sao họ cứ ký. Cô nhìn bạn như người ta nhìn ai đó vừa hỏi vì sao sàn tàu làm bằng kim loại.

*Chứng cứ được lưu:* **Bốn chữ ký, hai chứng cứ ngoại phạm** (từ Mara Vale)

> Từ khi được điều chuyển về đây, Mara đã ký bốn lệnh dừng. Với hai lệnh trong số đó, sổ giường ngủ ghi cô đã hết ca và đang ngủ. Ký một chữ là lệnh dừng khép lại ngay trong ngày; còn ra điều trần thì cả tổ bị đình chỉ một vòng ca và mọi người đã qua biến đổi phải vào chung một phòng với Bộ Chỉ huy. Tổ chọn ký. Như thế rẻ hơn, và ai trong dãy cũng biết tính.

#### surveillance_station (hình ảnh, xác nhận - thời gian trôi)

*cần: mara_questioned; đóng lại khi đã có: camera_checked, report_only*

Lời nhắc: "Lưu trữ ảnh tĩnh Làn 2 lúc 23:14?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> ẢNH TĨNH 23:14:02 · LÀN 2 · khung hình đã xác minh toàn vẹn. Giá đỡ 2-4 trống, kẹp giữ đang mở, khoá làn đóng. Mara Vale trong lối đi, bên kia vạch ranh giới, với một xe đẩy tay; lồng giữa cô và giá đỡ đang đóng.

*Chứng cứ được lưu:* **Giá đỡ 2-4 trống lúc 23:14** (từ Màn hình camera giám sát)

> Ảnh tĩnh 23:14:02, Làn 2, khung hình đã được xác minh toàn vẹn. Giá đỡ 2-4 trống và các kẹp giữ đang mở; khoá làn phía sau đã đóng. Mara Vale đứng trong lối đi, phía bên kia vạch ranh giới, với một xe đẩy tay, và lồng ngoài giữa cô và giá đỡ đang đóng.

#### cargo_terminal (máy trạm, xác nhận - thời gian trôi)

*cần: camera_checked; đóng lại khi đã có: audit_recovered, report_only*

Lời nhắc: "Khôi phục bộ nhớ đệm phân quyền được bảo vệ?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> BỘ NHỚ ĐỆM KIỂM TOÁN · KHOANG C | 23:12 cấp điện làn, Làn 2, khoá C0-ASH, hạng K-BLACK | 23:14 xác minh chuyển hàng | 23:16 cấp lại chứng nhận niêm phong C-17 | 23:18 lồng ngoài, thẻ MV-04 (VALE, M.) | 23:19 lập sự cố SB-17 đối với MV-04. Ô người thao tác mà bản kê của bạn để trống được điền ở đây: một khoá C0, của chính Bộ Chỉ huy.

*Chứng cứ được lưu:* **Ô người thao tác, ghi ở cấp trên** (từ Bộ nhớ đệm kiểm toán của máy trạm)

> Bộ nhớ đệm ghi đúng thứ mà bản kê đang dùng bỏ trống: 23:12, cấp điện cho Làn 2, khoá C0-ASH, hạng K-BLACK. Rồi 23:14 xác minh chuyển hàng, 23:18 lồng ngoài mở bằng thẻ MV-04, 23:19 lập sự cố SB-17 đối với MV-04 vì niêm phong tại C-17 mất toàn vẹn. Ba dòng phía trên sự cố, chứng nhận niêm phong C-17 đã được cấp lại lúc 23:16. C0 là loạt khoá riêng của Bộ Chỉ huy; không bàn nào trên tầng này có khoá đó.

#### seal_lamp (vật, miễn phí)

Lời nhắc: "Đọc đèn xanh cạnh niêm phong"

> Đèn trên khung cạnh niêm phong C-17 sáng xanh: KHOANG C · LÀN 2 · THÔNG. Cách nó một gang tay, chính niêm phong mà nó báo là an toàn đã bị cắt, rồi được quét lại bằng một vạch sơn mới.

#### report_panel (báo cáo, xác nhận - thời gian trôi)

*cần: audit_recovered; đóng lại khi đã có: report_submitted*

Lời nhắc: "Khoá báo cáo này và kết thúc ca?"

Xác nhận: "NỘP — THỜI GIAN TRÔI — KHÔNG THỂ SỬA"

> Hồ sơ ca khép lại. Vụ Khoang C chưa khép, vẫn treo trong sự cố SB-17.

### Báo động trong ca

**Sau lượt 3 - LƯỢT 3 — Rà soát niêm phong Khoang C**

*Phụ đề:* [Còi báo động vàng: Khoang C bắt đầu rà soát niêm phong]

MARA:
> Đấy. Tiếng còi đó nghĩa là khoang phải dừng và phải có người ký nhận việc dừng, để khỏi ai phải ra điều trần. Lần này họ sẽ muốn có chữ ký trước giờ thức dậy.

**Sau lượt 6 - LƯỢT 6 — Khoang C bị phong toả để điều tra**

*Phụ đề:* [Khoá vách ngăn: Khoang C bị phong toả để điều tra]

MARA:
> Họ nhốt chúng ta ở đây cùng với nó. Bạn viết gì thì đó là phiên bản duy nhất của đêm nay được mang ra khỏi khoang này, và thứ tôi lấy ra khỏi C-17 sẽ không nằm trong đó. Hãy viết những gì có trên sàn.

### Bảng chứng cứ

Các ô người chơi điền trước khi nộp:

- **Ai gây ra vụ phá niêm phong được ghi nhận?** - nhận chứng cứ
- **Mọi việc diễn ra theo thứ tự nào?** - nhận thời gian, chứng cứ
- **Vì sao sự cố được ghi theo cách này?** - nhận chứng cứ

### Các kết luận trên báo cáo (người chơi nộp một)

1. Mara Vale qua lồng vào C-17, đưa BIO-6 ra bằng con dấu xác nhận bỏ quên trong khay của giám sát, rồi làm lại niêm phong sau lưng mình; Bộ Chỉ huy phong toả khoang để khoanh vùng tổn thất.
2. BIO-6 rời Làn 2 bằng điện làn của Bộ Chỉ huy lúc 23:12 và niêm phong được chứng nhận lại lúc 23:16. Vụ phá niêm phong ghi vào thẻ của Mara lúc 23:19 đến sau cả hai việc đó: là để che đậy, không phải nguyên nhân.
3. Giám sát Ilyan tự đưa BIO-6 xuống Làn 2 lúc 23:12 bằng chữ ký xác nhận của chính ông, được trả công bằng ba chỗ ngủ đông trên biên nhận trong khay, rồi để vụ phá niêm phong đổ lên thẻ của Mara.

### Sau khi nộp - ĐÃ NỘP BÁO CÁO — CA MỘT

> Báo cáo của bạn được chuyển lên các cấp Bộ Chỉ huy. Khoang C vẫn bị phong toả, C-17 giữ nguyên vạch sơn người khác đã quét. BIO-6 được ký nhận vào tuyến lạnh lúc 04:40: lô con 6-C, hạng tiếp nhận K-BLACK, nơi nhận Vòng trồng trọt B.

BỘ CHỈ HUY:
> BỘ CHỈ HUY: Khoang C nằm trong mức chương trình cho phép. Sự cố SB-17 vẫn treo với thẻ MV-04 chờ xem xét; báo cáo của bạn được đính kèm làm tài liệu bổ trợ.

> MARA: Thứ tôi mang ra khỏi đó vẫn chưa được ghi ở đâu cả, và đó là lý do duy nhất nó còn tồn tại. Đừng đi tìm nó.

### Thẻ kết ca - KẾT THÚC CA MỘT

> Khoang C đã bị phong toả và Mara Vale vẫn được ghi là đối tượng của sự cố SB-17. Suốt ca, đèn xanh cạnh niêm phong vẫn báo đúng một điều: KHOANG C · LÀN 2 · THÔNG.


---

## Ca 2 - Vòng trồng trọt B — Lớp thứ sinh

**Câu hỏi của ca này:** Chương trình sinh học nhằm nuôi sống khu định cư, hay để thay thế một hệ sinh thái?

**Số lượt:** 7 lượt làm thời gian trôi.

### Lời dặn đầu ca (Giám sát vòng Adeyemi, ghi âm)

> Ca đêm, Vòng trồng trọt B, hai tuần sau khi lô hàng từ Khoang C được đưa lên. Luống A lại hỏng, và ban khẩu phần muốn có một con số trước giờ thức dậy. Kiểm tra mạch cấp nước, đi dọc các khay ranh giới, đọc các chỉ số. Chỉ ghi những gì bạn chứng minh được.

### Ca trực diễn ra thế nào (trang riêng, sau lời dặn)

> Như trước: chỉ XÁC NHẬN mới trừ vào 7 lượt của đêm nay. Trước khi nộp, bạn vẫn còn kịp làm một việc không ai giao cho bạn.

### Nhiệm vụ hiện trên màn hình

- Kiểm tra mạch cấp nước
- Kiểm tra các khay ranh giới
- Đọc chỉ số dinh dưỡng

### Người chơi có thể làm gì

Mỗi mục là một vật hoặc một người trong phòng. Mục *xác nhận* tiêu một lượt và đẩy đồng hồ ca tiến lên; mục *đọc* là miễn phí. Điều kiện cho biết việc gì phải xảy ra trước.

#### dosing_manifold (vật, xác nhận - thời gian trôi)

*đóng lại khi đã có: supply_logged, report_only*

Lời nhắc: "Ghi lại đường cấp nước cho cả hai luống?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Luống A: có pha dưỡng chất, có nhuộm màu, mười tám độ. Luống B: ống rẽ nhánh phía trước bộ bơm, nước tái chế thô, mười một độ. Sơn trên vòng kẹp ống còn nguyên. Không ai lắp thêm thứ này về sau.

*Chứng cứ được lưu:* **Nhánh rẽ không pha dưỡng chất** (từ Trạm pha dưỡng chất)

> Bộ bơm dưỡng chất chỉ phục vụ Luống A. Luống B lấy nước từ một đoạn ống rẽ nhánh trích ra phía trước bộ bơm: nước tái chế thô, không nhuộm màu, mười một độ. Vòng kẹp ống mang con dấu gốc của nhà chế tạo và lớp sơn phủ qua mối nối còn nguyên.

#### dosing_manifold (vật, xác nhận - thời gian trôi)

*cần: bay_opened; đóng lại khi đã có: side_channel_spent, return_traced, report_only*

Lời nhắc: "Lần theo đường nước hồi lạnh tới van trích?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Đường nước hồi chạy quá điểm nối tái chế ghi trên nhãn thêm mười một mét rồi rẽ vào một van trích có nắp bịt — có lắp đồng hồ, van khoá từ phía bên kia. Bộ Chỉ huy lấy nước ở phía hạ lưu khu cây trồng, sau khi vòng đã làm sạch nó. Người giữ đầu bên kia đang đo xem nước mang theo những gì.

*Chứng cứ được lưu:* **Một van trích nằm quá điểm nối** (từ Trạm pha dưỡng chất)

> Đường nước hồi lạnh rẽ vào một van trích bị khoá nằm quá điểm nối ghi trên nhãn, đồng hồ đo đặt ở phía bên kia. Một phần nước của Vòng B chỉ rời mạch sau khi đã chảy qua lớp thứ sinh — được rút ra bởi một người nắm những chìa khoá mà vòng này không có, để đo xem nước mang theo những gì.

#### boundary_aisle (vật, xác nhận - thời gian trôi)

*cần: supply_logged; đóng lại khi đã có: trays_logged, report_only*

Lời nhắc: "Ghi lại tình trạng các khay ranh giới?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Vệt cây chết đã tiến hai hàng kể từ ca trước. Không gì nảy mầm trong các bầu gieo lại. Thảm rễ băng qua sàn khô, ngược dốc thoát nước và ngược luồng khí. Phía trên, cửa hồi khí của tầng hút thẳng từ tán cây.

*Chứng cứ được lưu:* **Vệt cây chết đang lan dần** (từ Lối đi ranh giới)

> Luống A đang chết dọc một đường thẳng đã tiến thêm hai hàng khay kể từ ca trước. Thân cây còn đứng nhưng ruột đã rỗng. Thảm rễ của Luống B chạy liền một mạch qua bốn mươi phân sàn khô — trong khi rãnh thoát nước dốc về phía ngược lại, và luồng khí cũng kéo về phía ngược lại.

#### rask (người, xác nhận - thời gian trôi)

*cần: trays_logged; đóng lại khi đã có: rask_questioned, report_only*

Lời nhắc: "Hỏi Rask "thứ sinh" nghĩa là gì trong hồ sơ thử nghiệm?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Rask không ngẩng lên. Thứ sinh là một từ của ngành lâm nghiệp, Rask nói. Đó không phải chuyện một cánh đồng tự hồi phục. Đó là thứ còn đứng lại ở đó sau khi thứ đầu tiên đã mất.

*Chứng cứ được lưu:* **Một từ lâm nghiệp** (từ Tiến sĩ Sofi Rask)

> Rask nói thứ sinh không phải thuật ngữ nông học. Cánh đồng hồi phục thì gọi là hồi phục. Thứ sinh là thứ mọc trên đất sau khi thứ đầu tiên trên đó đã mất. Toàn bộ hồ sơ quy trình được viết bằng thứ từ vựng ấy.

#### rask (hội thoại, xác nhận - thời gian trôi)

*cần: bay_opened; đóng lại khi đã có: side_channel_spent, rask_pressed, report_only*

Lời nhắc: "Ở lại trong lúc Rask tỉa bỏ cây đêm nay?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Rask cắt bỏ một phần ba số cây khoẻ nhất của Luống B ngay trước mắt bạn và ghi là cây chết. Lần tỉa thứ tư trong chu kỳ này. Thành công chậm hơn, Rask nói, là kiểu thành công duy nhất mà vòng này chịu nổi — và Rask viết tỉ lệ chết của ngày mai trước khi đếm xong của đêm nay. Chương trình coi tổn thất là năng suất kém và trồng thêm dòng giống này. Rask không bảo bạn đi. Rask chỉ xin bạn đừng làm tròn số liệu lên.

*Chứng cứ được lưu:* **Cây chết, lên lịch từ trước** (từ Tiến sĩ Sofi Rask)

> Sổ tỉa bỏ của Rask, kẹp trong một bìa hồ sơ bảo trì: ngày, khối lượng tươi, và một tỉ lệ chết dự kiến, lần nào cũng được viết sẵn từ hôm trước ngày cây chết được ghi nhận. Suốt một chu kỳ, Rask đã tự tay kìm lớp thứ sinh lại và khai thiệt hại thành tổn thất do nhiễm bẩn. Chương trình coi đó là năng suất kém, và đáp lại bằng cách trồng thêm dòng giống này.

#### index_terminal (máy trạm, xác nhận - thời gian trôi)

*cần: rask_questioned; đóng lại khi đã có: index_logged, report_only*

Lời nhắc: "Đưa kết quả xét nghiệm SG-2 vào nhật ký ca của bạn?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Phần ăn được 4.1 phần trăm. Chỉ có vết protein. Máy trạm đề nghị chấm dứt. Sau màn hình, đường ống dưỡng chất còn nguyên và có áp. Phía trên dòng THỬ NGHIỆM THẤT BẠI, tiêu đề màn hình ghi VÒNG B · THỨ SINH · ĐÚNG TIẾN ĐỘ.

*Chứng cứ được lưu:* **Kết quả SG-2: THỬ NGHIỆM THẤT BẠI** (từ Máy trạm chỉ số dinh dưỡng)

> Phần ăn được 4.1 phần trăm, so với mức tối thiểu cho lương thực là 60 phần trăm. Chỉ có vết protein. Tán khép trong chín ngày, bị đánh dấu: sinh dưỡng quá mức. Tỉ lệ sống của hạt giống cây cạnh tranh 3 phần trăm, bị đánh dấu: luống vô sinh. Thân bò phát tán 2.4 m mỗi chu kỳ, bị đánh dấu: vượt giới hạn khoanh vùng. Trạng thái: THỬ NGHIỆM THẤT BẠI — ĐỀ NGHỊ CHẤM DỨT.

#### sample_bay (vật, xác nhận - thời gian trôi)

*cần: index_logged; đóng lại khi đã có: bay_opened, report_only*

Lời nhắc: "Mở khoang mẫu và ghi lại thẻ của lô giống?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Lô giống BIO-6, lô con 6-C. Hạng tiếp nhận K-BLACK, khoá C0-ASH. Thẻ được in mười hai ngày trước khi lô giống đến, và không ô nào trên đó dành cho lương thực.

*Chứng cứ được lưu:* **Thẻ in trước khi giống về** (từ Giá thẻ ở khoang mẫu)

> Thẻ khay SG-2 lấy từ lô in 0447-S, đề ngày mười hai ngày trước khi lô giống đến. Các ô in sẵn là KHÉP TÁN ≤ 10 ngày, ÁP CHẾ CÂY CẠNH TRANH ≥ 95 phần trăm, PHÁT TÁN ≥ 2.0 m, GIÁ THỂ không pha dưỡng chất ≤ 12 °C. Không có ô nào cho khối lượng ăn được và không có ô nào cho protein.

#### report_panel (báo cáo, xác nhận - thời gian trôi)

*cần: bay_opened; đóng lại khi đã có: report_submitted*

Lời nhắc: "Khoá báo cáo này và kết thúc ca?"

Xác nhận: "NỘP — THỜI GIAN TRÔI — KHÔNG THỂ SỬA"

> Hồ sơ ca khép lại. Vụ Vòng B chưa khép, vẫn treo trong sự cố HC-9.

### Báo động trong ca

**Sau lượt 3 - LƯỢT 3 — Vòng B bị tạm dừng sinh trưởng**

*Phụ đề:* [Còi báo động vàng: Vòng B bị tạm dừng sinh trưởng]

RASK:
> Hãy ghi là nhiễm bẩn. Nhiễm bẩn có quy trình — khử trùng, dọn sạch, gieo lại, đóng hồ sơ. Ghi bất cứ thứ gì khác thì hồ sơ còn mở, và Luống B cứ thế mọc.

**Sau lượt 6 - LƯỢT 6 — Ban bố khảo sát nhiễm bẩn**

*Phụ đề:* [Khoá vách ngăn: Vòng B bị phong toả để khảo sát]

RASK:
> Tôi đã trồng dòng giống này trong nước tái chế, trong giá lạnh, trên giá thể chết, trong một khay tôi quên nối ống suốt chín ngày. Nó chưa từng thất bại ở bất cứ việc gì. Thứ không thể thất bại thì vốn đâu có được đem ra thử nghiệm.

### Bảng chứng cứ

Các ô người chơi điền trước khi nộp:

- **Lô giống này thực ra dùng để làm gì?** - nhận chứng cứ
- **Nó chiếm Luống A bằng cách nào?** - nhận chứng cứ
- **Điều gì cho thấy việc này là có chủ đích?** - nhận chứng cứ, thời gian

### Các kết luận trên báo cáo (người chơi nộp một)

1. SG-2 là giống cây để thay thế hệ sinh thái, được thả thật để đối đầu với các luống lương thực, và việc nó thất bại về năng suất chính là thiết kế đang đạt đủ mọi chỉ tiêu lấn chiếm đã in sẵn.
2. SG-2 là giống lương thực đã trượt thử nghiệm, 4.1 phần trăm ăn được so với mức tối thiểu 60, và đã lọt sang Luống A như một tạp nhiễm cần dọn sạch rồi gieo lại.
3. Tiến sĩ Sofi Rask phá hoại một thử nghiệm lương thực: Rask tự lắp nhánh rẽ không pha dưỡng chất cho Luống B, để SG-2 trượt xét nghiệm và bị nhổ bỏ.

### Sau khi nộp - ĐÃ NỘP BÁO CÁO — CA HAI

> Báo cáo của bạn đi vào hồ sơ của Vòng. Luống A vẫn tối đèn. Đến giờ thức dậy, lệnh dọn sạch được thi hành trở lại và tổ loạt MV được điều về lối đi.

BỘ CHỈ HUY:
> BỘ CHỈ HUY: Vòng trồng trọt B vẫn nằm trong mức chương trình cho phép. Báo cáo Khoang C của bạn đã được đính kèm vào sự cố HC-9 làm tài liệu bổ trợ.

> RASK: Sáng mai họ sẽ gieo lại Luống A. Chín ngày nữa quay lại mà xem đường ranh giới nằm ở đâu.

### Thẻ kết ca - KẾT THÚC CA HAI

> Vòng B đã được ghi nhận và phong toả để khảo sát. Trên dòng THỬ NGHIỆM THẤT BẠI, tiêu đề máy trạm báo đúng một điều suốt ca: VÒNG B · THỨ SINH · ĐÚNG TIẾN ĐỘ.


---

## Ca 3 - Dãy giam giữ — Chung một dòng giống

**Câu hỏi của ca này:** Tổ đội đã qua biến đổi và đàn giống bị giam giữ là hai chương trình, hay chỉ là một?

**Số lượt:** 7 lượt làm thời gian trôi.

### Lời dặn đầu ca (Giám sát khu Adeyemi, ghi âm)

> Lại là Adeyemi đây — họ chuyển tôi đi theo đàn giống. Chín ngày sau Vòng B, lớp thứ sinh đã phủ kín Luống A. Khu G đang chịu lệnh cách ly Cấp 3, nên bạn làm việc trong dãy dưới lệnh cách ly đó: cho giá hàng chuyển đi, đối chiếu quyền hạn của người phụ trách đêm nay, đi dọc dãy. Tổ loạt MV quẹt thẻ vào lúc giờ thức dậy và tôi muốn dãy được ký xong trước khi họ vào.

### Ca trực diễn ra thế nào (trang riêng, sau lời dặn)

> Như trước: chỉ XÁC NHẬN mới trừ vào 7 lượt của đêm nay. Trước khi nộp, bạn vẫn còn kịp làm một việc không ai giao cho bạn.

### Nhiệm vụ hiện trên màn hình

- Cho giá hàng chuyển đi
- Đối chiếu quyền hạn người phụ trách
- Đi dọc dãy giam giữ

### Người chơi có thể làm gì

Mỗi mục là một vật hoặc một người trong phòng. Mục *xác nhận* tiêu một lượt và đẩy đồng hồ ca tiến lên; mục *đọc* là miễn phí. Điều kiện cho biết việc gì phải xảy ra trước.

#### row_board (vật, miễn phí)

Lời nhắc: "Đọc bảng phía trên khoá cửa"

> KHU G — DÃY GIAM GIỮ — TRONG MỨC CHO PHÉP. Bảng đã ghi thế từ trước khi bạn vào ca, và suốt thời gian đó khu này vẫn bị cách ly. Bên dưới là nhật ký camera của dãy: mất chín mươi giây lúc 02:41, ghi là lỗi ổ lưu trữ.

#### locker_row (vật, miễn phí)

Lời nhắc: "Đọc số tủ đồ"

> Tám tủ đồ bảo hộ, mỗi người phụ trách loạt MV một tủ: sáu tủ gắn biển từ 01 đến 06, hai biển để trống. Số thứ tự không bắt đầu lại ở phía chuồng nhốt bên kia vách ngăn. Biển buồng đầu tiên ghi 07.

#### ration_notice (vật, miễn phí)

Lời nhắc: "Đọc thông báo ở nhà ăn"

> DÒNG KHẨU PHẦN 9 — BỔ SUNG CYSTEIN — LIÊN TỤC — KHÔNG ĐƯỢC PHÉP NGỪNG. Bên dưới, cùng kiểu in, là lịch cho ăn của dãy. Thông báo được ghim trong nhà ăn của tổ đội.

#### crew_listing (vật, miễn phí)

Lời nhắc: "Đọc lướt danh sách tổ đội"

> OH-0031 / r3 — MV-04 — ĐÃ SỬA ĐỔI, SB-17 — R-4. Mara Vale giờ chỉ còn là một dấu sửa đổi trên hồ sơ, và hạng lưu giữ cho biết hồ sơ sẽ ra sao khi cô dừng lại.

#### transfer_terminal (vật, xác nhận - thời gian trôi)

*đóng lại khi đã có: rack_logged, report_only*

Lời nhắc: "Ghi lại dải nhãn của giá hàng và cho 6-E chuyển sang tuyến lạnh?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Giá hàng BIO-6, lô con 6-E, được chuyển sang tuyến lạnh theo hạng tiếp nhận K-BLACK, khoá C0-ASH. Lô SG-2 trả về từ HC-9 đi cùng. Phần chân ORIG-ACC trên mỗi dải nhãn ghi mã lưu trữ được cấp cho nó khi xếp kệ lần đầu, với một tiền tố mà loạt này đã thôi dùng từ nhiều năm trước. Hạng lưu giữ của nó cho biết hồ sơ được giữ bao lâu và được đóng lại thế nào.

*Chứng cứ được lưu:* **ORIG-ACC trên dải nhãn của giá hàng** (từ Máy trạm chuyển giao)

> Giá hàng BIO-6, lô con 6-E, đi cùng lô SG-2 trả về theo HC-9. Dải nhãn nào cũng in cùng ba ô: DẤU DÒNG DÕI EV-0143, LƯU GIỮ R-1, ORIG-ACC VG-0031. Dòng chữ in sẵn ở chân, cỡ chữ sáu: mã lưu trữ mà hồ sơ này mang khi được xếp kệ lần đầu. Mã lưu trữ không được cấp lại.

#### clearance_console (máy trạm, xác nhận - thời gian trôi)

*cần: rack_logged; đóng lại khi đã có: clearance_logged, report_only*

Lời nhắc: "Đánh dấu đã đối chiếu quyền hạn của người phụ trách đêm nay?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Tám thẻ, cả tám đều khớp. MV-06: Cấp 3, bốn mươi giờ, tiêu chuẩn áp dụng OH-0092. Phép đối chiếu đạt: hai đối tượng, hai tiêu chuẩn, không xung đột. Thẻ của chính bạn chỉ cho phép tối đa 0,4 phần triệu. Đồng hồ đo ở hành lang sau lưng bạn đang chỉ 0,2 phần triệu.

*Chứng cứ được lưu:* **Tiêu chuẩn áp dụng cho MV-06** (từ Bàn điều khiển quyền hạn)

> NGƯỜI PHỤ TRÁCH MV-06. Tiêu chuẩn áp dụng: OH-0092 (ORIG-ACC VG-0009 theo chỉ mục). Dấu đủ điều kiện OH-0044, chỉ để nhận dạng, ORIG-ACC VG-0031. Được phép Cấp 3, bốn mươi giờ mỗi chu kỳ, thải bỏ theo tiêu chuẩn. Lưu giữ R-4. Đàn giống ghi trên cùng tờ phiếu áp dụng tiêu chuẩn EV-0114 với lưu giữ R-1, và không thể mở OH-0092 qua danh sách tổ đội.

#### cell_seven (vật, xác nhận - thời gian trôi)

*cần: clearance_logged; đóng lại khi đã có: row_logged, report_only*

Lời nhắc: "Đối chiếu các chỉ số của dãy giam giữ với bảng?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Mười buồng khớp với bảng. Buồng 14 là một bóng hình sau kính mờ, còn buồng 11 là một con số khối lượng và một âm thanh. Buồng 7 đang trong chu kỳ bảo dưỡng, ô cửa sổ trong suốt, và con vật bên trong đang chải lông một cẳng tay, thong thả, như mọi sinh vật khi không có gì bất ổn. Cửa chớp sập xuống khi bạn còn đang viết.

*Chứng cứ được lưu:* **Buồng 7, điều khoản 4** (từ Biển buồng 7)

> Tấm biển bắt vít ngang ngực, cạnh ô cửa sổ, ghi: TIÊU CHUẨN EV-0114, KHÍ QUYỂN CẤP 3, ĐIỀU KHOẢN 4 — PHƠI NHIỄM LIÊN TỤC KHÔNG QUÁ 40 h MỖI CHU KỲ. Chân biển: ORIG-ACC VG-0009. Dấu sửa đổi ghi r1. Nó chưa từng được sửa đổi lần nào. Một mẫu vật thì không làm việc theo ca.

#### cell_seven (vật, xác nhận - thời gian trôi)

*cần: holm_questioned; đóng lại khi đã có: side_channel_spent, names_read, report_only*

Lời nhắc: "Đọc những gì khắc bên trong khung buồng 7?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Thấp trên khung, chỗ cây lau sàn không với tới: những cái tên. Không phải mã lưu trữ — mà là tên, bằng ba nét chữ khác nhau, tên cũ bị gạch đi và viết lại bằng kiểu chữ mới hơn mà tổ đội dùng. Sau cửa chớp đã sập, thứ gì đó trong buồng 7 khẽ đổi thế đứng trong lúc bạn đọc. Nó không phát ra tiếng nào.

*Chứng cứ được lưu:* **Tên, không phải số** (từ Buồng 7)

> Bên trong khung buồng 7, khắc thấp và đã mòn nhẵn: những cái tên bằng nhiều nét chữ, tên cũ bị gạch đi và viết lại bằng kiểu chữ mới hơn của tổ đội. Ai đó làm việc ở dãy này đã đặt tên cho đàn giống, và một người khác vẫn giữ cho những cái tên ấy được cập nhật.

#### archive_index (máy trạm, xác nhận - thời gian trôi)

*cần: row_logged; đóng lại khi đã có: index_resolved, report_only*

Lời nhắc: "Tra xem tiền tố VG cũ nay ứng với mã nào trong loạt hiện hành?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Chỉ mục được đăng ký là thiết bị chứ không phải hồ sơ, nên tra gì nó cũng trả lời. VG-0009 trên tấm biển trả về hai mã kế thừa còn hiệu lực: EV-0114 và OH-0092. Bên dưới chúng là chứng nhận đã đóng loạt VG để chia sang EV và OH, và nó ghi PHẦN DƯ 0: theo nó, không mã lưu trữ nào đi vào cả hai.

*Chứng cứ được lưu:* **Đợt chuyển M-3, phần dư bằng không** (từ Chỉ mục kho lưu trữ lạnh)

> CHỨNG NHẬN ĐÓNG M-3. Loạt VG đã đóng, phân bổ lại 331 trên 331, EV 214, OH 117, PHẦN DƯ 0 — phần dư là bất kỳ mã lưu trữ nào đi vào cả hai loạt. Truy vấn VG-0009: hai mã kế thừa còn hiệu lực, EV-0114 và OH-0092, cả hai đều ORIG-ACC VG-0009, cả hai đều trỏ về một thùng trên kệ C-Cold 4.

#### holm (người, xác nhận - thời gian trôi)

*cần: index_resolved; đóng lại khi đã có: holm_questioned, report_only*

Lời nhắc: "Hỏi Holm OH-0092 bị mất theo kiểu nào?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Bà không chạm vào máy trạm. Lỗi thì có phiếu sửa chữa, bà nói. Xoá bỏ thì có một tấm bia, con số vẫn còn trên đó. Còn cái này thì chỉ có một con số đếm. Chính bà đã cắt chín mươi giây khỏi camera của dãy lúc 02:41 và ghi là lỗi, vì lỗi là kiểu mất mát chẳng ai phải họp hành gì.

*Chứng cứ được lưu:* **Một con số không khớp** (từ Ester Holm)

> Holm sống bằng nghề phân loại sự vắng mặt. Lỗi phương tiện lưu trữ để lại dòng vẫn có mặt, đánh dấu là không đọc được. Một đợt xoá bỏ theo hạng lưu giữ để lại một bia mộ: giữ số, thay tiêu đề. Một lớp phân quyền không để lại dòng nào cả, chỉ để lại một tổng số ở dòng đầu không khớp. Dòng đầu loạt OH ghi 117. Danh sách hiển thị 116, và không có bia mộ nào trong đó.

#### holm (hội thoại, xác nhận - thời gian trôi)

*cần: holm_questioned; đóng lại khi đã có: side_channel_spent, holm_pressed, report_only*

Lời nhắc: "Hỏi Holm hồ sơ đi đâu khi không thể sửa đổi?"

Xác nhận: "XÁC NHẬN — THỜI GIAN TRÔI"

> Bà gõ hai lần lên tủ lưu trữ. Mọi lần ghi trên tầng này đều được chép sang một kho mà các cấp Bộ Chỉ huy không với tới được — những người tiền nhiệm của bà dựng nó, và quyền hạn để xoá nó chưa bao giờ được tạo ra. Bà nói điều đó như người ta đọc một quy định phòng cháy. Rồi bà quay lại xếp hồ sơ.

*Chứng cứ được lưu:* **Kho không ai sửa được** (từ Ester Holm)

> Kho lưu trữ của dãy chép mọi lần ghi sang một kho niêm phong nằm ngoài tầm với của các cấp Bộ Chỉ huy. Không gì đã được nộp vào đó có thể bị chỉnh sửa, phân loại lại hay gạch bỏ; trên con tàu này không tồn tại quyền hạn để làm việc đó. Holm duy trì nó như những người tiền nhiệm của bà — lặng lẽ, và như một điều kiện để cả tầng này còn vận hành được.

#### report_panel (báo cáo, xác nhận - thời gian trôi)

*cần: holm_questioned; đóng lại khi đã có: report_submitted*

Lời nhắc: "Khoá báo cáo này và kết thúc ca?"

Xác nhận: "NỘP — THỜI GIAN TRÔI — KHÔNG THỂ SỬA"

> Hồ sơ ca khép lại. Vụ Khu G chưa khép, vẫn treo trong sự cố GC-6.

### Báo động trong ca

**Sau lượt 1 - LƯỢT 1 — Khu G bị cách ly, Cấp 3**

*Phụ đề:* [Âm báo vàng liên tục: Khu G vẫn chịu lệnh cách ly Cấp 3]

HOLM:
> Đêm nay bạn là người thứ tư đọc to cái giá hàng đó. Ba người kia có chìa khoá.

**Sau lượt 6 - LƯỢT 6 — Truy cập lưu trữ bị đánh dấu; khu bị phong toả**

*Phụ đề:* [Khoá vách ngăn: Khu G bị phong toả để kiểm toán]

HOLM:
> Sáng mai họ sẽ cấp lại chứng nhận. Chứng nhận thì dễ. Một tuần nữa hãy hỏi tôi nhãn trên kệ ghi gì.

### Bảng chứng cứ

Các ô người chơi điền trước khi nộp:

- **Nó được xếp kệ lần đầu ở đâu?** - nhận chứng cứ, thời gian
- **Tiêu chuẩn nào áp dụng cho ai?** - nhận chứng cứ
- **Điều gì giữ cho việc tách hai loạt mã còn đứng vững?** - nhận chứng cứ, thời gian
- **Điều gì đã được quyết định trước khi có ai ở đây?** - nhận chứng cứ

### Các kết luận trên báo cáo (người chơi nộp một)

1. Hai chương trình, bên này vay của bên kia: giới hạn phơi nhiễm của đàn giống được viết sau khi loạt bị tách rồi chép sang cho tổ đội, nên người phụ trách được cấp phép theo một giới hạn viết cho động vật.
2. Tiêu chuẩn của tổ đội đã bị xoá bỏ: OH-0092 bị xoá theo hạng lưu giữ khi loạt bị tách, nên quyền hạn của MV-06 mới ghi một tiêu chuẩn không mở được.
3. Tổ đội và đàn giống là hai nhánh của một chương trình: tiêu chuẩn định giờ làm của người phụ trách và tiêu chuẩn trên tấm biển ở buồng 7 chung một mã lưu trữ cũ hơn cả hai loạt.

### Sau khi nộp - ĐÃ NỘP BÁO CÁO — CA BA

> Báo cáo của bạn đi vào hồ sơ của ban Di truyền. Buồng 7 vẫn đóng cửa chớp. Giá hàng bạn cho đi tới tuyến lạnh lúc 05:12 và được MV-06 ký nhận — người có quyền hạn được gia hạn vào giờ thức dậy theo OH-0092.

BỘ CHỈ HUY:
> BỘ CHỈ HUY: Cấu trúc loạt mã là vấn đề hành chính và không phải bằng chứng về cấu trúc chương trình. Các báo cáo Khoang C và Vòng B của bạn đã được hợp nhất với báo cáo này theo sự cố GC-6.

> HOLM: Đừng ghi tên tôi vào báo cáo. Hãy ghi con số.

### Thẻ kết ca - KẾT THÚC CA BA

> Dãy giam giữ đã được ghi nhận và đóng lại. Suốt ca, bảng phía trên khoá cửa vẫn báo đúng một điều: KHU G — DÃY GIAM GIỮ — TRONG MỨC CHO PHÉP.


---

## Câu hỏi cuối - CÒN BỐN MƯƠI PHÚT ĐẾN GIỜ THỨC DẬY

> Ba ca đã được lập biên bản dưới tên bạn và chưa ca nào được hồi đáp. Đến giờ thức dậy, nhật ký sẽ rời khỏi tay bạn. Điều gì xảy ra với nó trước lúc đó là việc cuối cùng trên con tàu này do bạn quyết định.

- **Nộp nhật ký như hiện có** - Nó được gửi lên trên.
  Gửi nó lên các cấp chỉ huy như mọi nhật ký ca vẫn được gửi. Nó đầy đủ, đã ký, và là thứ để Bộ Chỉ huy đọc.
- **Ký xác nhận các báo cáo sự cố** - Cái tên thứ hai: của bạn.
  SB-17 đối với MV-04, và hai báo cáo sau nó. Giấy tờ đã viết sẵn; chỉ cần thêm một cái tên thứ hai bên dưới cái tên đầu.
- **Diệt Vòng trồng trọt B ngay đêm nay** - Không gì trong đó sống sót.
  Cắt mạch pha dưỡng chất và mở vòng ra khoảng chân không. Thứ gì đang mọc trong đó sẽ ngừng mọc. Mọi thứ khác trong đó cũng vậy.
- **Đặt nó ở nơi không thể bị xoá** *(chỉ mở nếu cả ba kết luận đã nộp đều đúng)* - Ngoài tầm với của Bộ Chỉ huy.
  Kho lưu trữ của Ester Holm chép mọi lần ghi sang một kho mà Bộ Chỉ huy không với tới được. Mọi thứ bạn có đều đã đóng dấu thời gian. Khi đã chép vào đó, nó không còn chỉ là lời của bạn.

### KẾT THÚC — PHỤC TÙNG

> Nhật ký của bạn được gửi lên lúc 05:12 và được báo đã nhận lúc 05:19. Không gì trong lời báo nhận phản bác bất cứ điều gì bạn viết. Đó là điều về sau bạn sẽ còn nghĩ đến: nó không cần phải phản bác.

> Khoang C mở lại. Vòng trồng trọt B báo cáo năng suất trong mức chương trình cho phép. Khu G vào giờ thức dậy đúng lịch, và tổ loạt MV quẹt thẻ vào ca cùng mọi người.

> BỘ CHỈ HUY: Hồ sơ của bạn đầy đủ và các kết luận của bạn đã được ghi nhận. Sự sống còn đòi hỏi một số thông tin chỉ đi theo một chiều. Bạn sẽ hiểu điều đó rõ hơn khi tới đầu bên kia.

### KẾT THÚC — KẺ GÁNH TỘI

> Bạn ký tên dưới các báo cáo sự cố. Mất bốn phút. Trước giờ thức dậy, ba cái tên bị xoá khỏi danh sách tổ đội và không được thay, vì danh sách đã được sửa đổi sẵn để chờ việc đó.

> MARA: Tôi tưởng bạn đang đọc dấu vết trên sàn. Mọi thứ nằm trên sàn suốt từ đầu, vậy mà bạn lại đi ký vào tờ giấy.

> Chương trình không mất gì. Nó chưa bao giờ thiếu đàn giống, và tổ đội xưa nay vẫn là đàn giống. Chính bạn đã cho đi dải nhãn nói lên điều đó.

### KẾT THÚC — HUỶ DIỆT

> Bạn cắt mạch pha dưỡng chất lúc 04:40 và xả Vòng B ra chân không lúc 04:44. Lớp thứ sinh chết trong chưa đầy một phút. Luống A cũng vậy, cả thảm rễ bên dưới, và mười một nghìn lít nước mà cả hai đang làm sạch.

> Thẻ in đã nói nó dùng để làm gì. Cửa hồi khí phía trên các khay đã nói nó còn làm gì khác. Vòng ấy vừa là vũ khí vừa là lá phổi.

> Con tàu đi hết hành trình nhờ khí dự trữ và khẩu phần cắt giảm. Chương trình được dựng lại từ đàn giống bị giam giữ trong vòng một năm, vì đàn giống bị giam giữ chưa bao giờ ở Vòng B.

### KẾT THÚC — GHI VÀO HỒ SƠ (kết thúc tốt)

> Ester Holm không hỏi đó là gì. Bà nhận nhật ký, đối chiếu dấu thời gian với dấu của mình, và xếp nó theo số vào kho mà Bộ Chỉ huy chưa bao giờ với tới được. Mất mười một phút.

> Đến giờ thức dậy, nó đã nằm ở bốn nơi. Đến cuối tuần, nó được đưa ra một phiên điều trần, và phiên điều trần ấy là điều đầu tiên trên con tàu này trong sáu năm mà Bộ Chỉ huy phải trả lời chứ không chỉ báo đã nhận.

> MARA: Một phiên điều trần. Mọi người đã qua biến đổi vào chung một phòng với Bộ Chỉ huy, và lần này chính Bộ Chỉ huy phải ký nhận việc dừng.

> Không gì được hoàn tác. BIO-6 vẫn trên tuyến lạnh, Vòng B vẫn đang trồng thứ nó được dựng lên để trồng, và tổ loạt MV vẫn quẹt thẻ vào mỗi giờ thức dậy theo một hồ sơ đã sửa đổi.

> Nhưng giờ chuỗi sự việc ấy đã được ghi lại, có tên người trên đó, và không còn là gánh nặng của riêng bạn. Đó không phải một cuộc giải cứu. Trên con tàu này, vào giờ này, đó là tất cả những gì một ca trực có thể làm.


---

## Đáp án (đọc sau cùng)

- Ca 1, kết luận 1: sai; cần manh mối seal_marks, manifest_override
- Ca 1, kết luận 2: **ĐÚNG** (chính thức); cần manh mối camera_2314, command_access
- Ca 1, kết luận 3: sai; cần manh mối manifest_override, command_access
  - manh mối "Niêm phong C-17, làm lại sau sự việc" củng cố: moved_accessed, contradicts
  - manh mối "Chữ ký xác nhận dưới dòng lệnh chuyển" củng cố: authorized, supports
  - manh mối "Giá đỡ 2-4 trống lúc 23:14" củng cố: was_at, occurred_before_after, contradicts
  - manh mối "Ô người thao tác, ghi ở cấp trên" củng cố: authorized, occurred_before_after, supports, contradicts
- Ca 2, kết luận 1: **ĐÚNG** (chính thức); cần manh mối index_fail, closure_tags
- Ca 2, kết luận 2: sai; cần manh mối index_fail, growth_front
- Ca 2, kết luận 3: sai; cần manh mối dosing_bypass, index_fail
  - manh mối "Nhánh rẽ không pha dưỡng chất" củng cố: supports, moved_accessed
  - manh mối "Vệt cây chết đang lan dần" củng cố: moved_accessed, contradicts, was_at
  - manh mối "Một từ lâm nghiệp" củng cố: contradicts
  - manh mối "Kết quả SG-2: THỬ NGHIỆM THẤT BẠI" củng cố: supports, occurred_before_after, contradicts
  - manh mối "Thẻ in trước khi giống về" củng cố: occurred_before_after, supports
- Ca 3, kết luận 1: sai; cần manh mối cell_placard, clearance_pair
- Ca 3, kết luận 2: sai; cần manh mối clearance_pair, holm_taxonomy
- Ca 3, kết luận 3: **ĐÚNG** (chính thức); cần manh mối custody_strip, concordance_hit
  - manh mối "ORIG-ACC trên dải nhãn của giá hàng" củng cố: occurred_before_after, supports
  - manh mối "Tiêu chuẩn áp dụng cho MV-06" củng cố: authorized, contradicts
  - manh mối "Buồng 7, điều khoản 4" củng cố: was_at, supports
  - manh mối "Đợt chuyển M-3, phần dư bằng không" củng cố: occurred_before_after, contradicts
  - manh mối "Một con số không khớp" củng cố: contradicts, supports

Kết thúc theo lựa chọn: accept_command -> obedience, blame_workers -> scapegoat, destroy_weapon -> ruin, redirect -> redirect
