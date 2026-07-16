# Project Forge — Game Design Specification

**Trạng thái:** Đã chốt để làm cơ sở cho implementation planning
**Ngày:** 2026-07-16
**Phiên bản:** 1.0

## 1. Executive Summary

**Project Forge** là game mystery single-player dài 3–5 giờ, góc nhìn true 2D top-down, đặt người chơi vào vai một công nhân ca đêm cấp thấp trên con tàu tiên phong chật kín người sau tận thế. Người chơi hoàn thành công việc thường nhật, phát hiện sai lệch, thu thập bằng chứng và báo cáo kết luận qua năm chương. Mỗi hành động có ý nghĩa làm thời gian tiến lên và khiến tình hình leo thang; di chuyển và đọc lại bằng chứng đã thu thập không tiêu tốn thời gian.

Elevator pitch: **Một “Duty Route Mystery” nơi công việc ca đêm bình thường dần bóc lộ rằng sứ mệnh thuộc địa hóa là vỏ bọc cho một chương trình vũ khí sinh thái, và người chơi phải chứng minh sự thật trước thời điểm triển khai.**

Trải nghiệm nhấn mạnh quan sát, suy luận có căn cứ và áp lực lựa chọn, không có combat. Khả năng đọc không gian và áp lực nhiệm vụ có thể gợi cảm giác mà founder yêu thích ở *Among Us*, nhưng Project Forge không sao chép IP, hình ảnh, bản đồ, vai trò, luật chơi, social deduction hay gameplay cụ thể của trò chơi đó.

## 2. Commercial Goals and Constraints

### 2.1 Mục tiêu

- Đây là game đầu tay của founder, người không phải lập trình viên; thế mạnh chính là product/business và writing.
- Mục tiêu thương mại: bán 500–1.000 bản trong vòng 12–18 tháng.
- Thời lượng hoàn chỉnh: 3–5 giờ.
- Nền tảng phát hành chính: Windows PC trên Steam.
- itch.io dùng để kiểm chứng trải nghiệm trước khi phát hành thương mại trên Steam.
- Ngôn ngữ nội dung đầu tiên: English.
- Không có full voice-over.

### 2.2 Ràng buộc sản xuất

- Quỹ thời gian của founder: 5–10 giờ/tuần.
- Ngân sách prototype: 0–50 triệu VND, ưu tiên mức chi tối thiểu.
- Thiết kế phải data-driven để founder có thể chỉnh nội dung mà không cần sửa logic lõi.
- Không backend, không multiplayer, không live AI và không phụ thuộc dịch vụ trực tuyến để chơi.
- Mọi phạm vi ngoài các giới hạn định lượng trong tài liệu này đều bị loại khỏi bản phát hành đầu tiên.

### 2.3 Các giả định chưa chốt

Giá bán chính xác, danh sách ngôn ngữ localization sau English, cấu hình PC tối thiểu, ngày ra mắt và ngân sách marketing là **quyết định bắt buộc của launch planning**, dựa trên dữ liệu từ prototype, vertical slice, itch.io test và wishlist/market research. Tài liệu này không gán số giả định cho các mục đó.

## 3. Design Pillars

1. **Routine reveals the impossible:** bí ẩn xuất hiện từ sự lệch chuẩn trong công việc thường ngày, không từ exposition dài hoặc nhiệm vụ “đi điều tra”.
2. **Time advances by commitment:** thời gian gắn với hành động có hậu quả, không trừng phạt việc đi lại, quan sát hoặc suy nghĩ.
3. **Evidence before accusation:** kết luận chỉ được nộp khi có đủ bằng chứng hợp lệ, nhưng game không xác nhận ngay rằng người chơi đúng.
4. **A crowded ship with hidden depth:** con tàu phải có cảm giác đông, vận hành liên tục và giàu lịch sử dù số NPC tương tác đầy đủ rất nhỏ.
5. **Morally argued truth:** Command là con người với lập luận sinh tồn có thể hiểu được; sự tàn nhẫn đến từ hệ thống và lựa chọn, không từ phản diện hoạt hình.

## 4. Non-goals

- Không combat, stealth-combat, chase system hay boss fight.
- Không multiplayer, social deduction hoặc người chơi đối đầu nhau.
- Không open world, procedural mystery, random clue placement hay generated narrative.
- Không affinity, romance, party system hoặc branching relationship simulation.
- Không unlimited free-form graph trên case board.
- Không crafting, inventory economy, skill tree hoặc character build.
- Không full VO, cinematic 3D hoặc animation nhân vật phức tạp.
- Không backend, cloud save riêng, live service, telemetry bắt buộc hoặc live generative AI.
- Không thêm chapter, ending, NPC đầy đủ hoặc tileset ngoài scope đã chốt.

## 5. World, Premise and Themes

### 5.1 Story truth

Sau một thảm họa tận thế, phần nhân loại còn lại sống trên một pioneer ark đông đúc đang hướng đến thế giới được công bố là nơi lập thuộc địa. Sự thật là “colonization” chỉ là vỏ bọc: tàu mang một hệ sinh thái biến đổi gene có khả năng thay thế sinh quyển bản địa để cưỡng ép terraform một hành tinh đã có sự sống phức tạp.

Modified humans được tạo ra trong cùng chương trình để làm những công việc nguy hiểm quanh hệ sinh thái vũ khí. Họ bị đối xử như công cụ hạng hai và được dùng làm đối tượng chịu tội thuận tiện. Command biết cái giá của nhiệm vụ, nhưng tin rằng sự sống còn của nhân loại biện minh cho việc hy sinh một thế giới khác và một nhóm người do chính họ tạo ra.

### 5.2 Themes

- Sinh tồn có biện minh cho hủy diệt có chủ ý hay không.
- Một con người có còn là “công cụ” vì được thiết kế để phục vụ hay không.
- Sự thật thể chế bị phân mảnh qua quy trình, quyền truy cập và ngôn ngữ hành chính.
- Trách nhiệm đạo đức của người bình thường khi bằng chứng vượt quá quyền hạn của họ.

### 5.3 Player role

Người chơi là một công nhân ca đêm cấp thấp, không có quyền lực đặc biệt, không phải điều tra viên và không được chọn vì số phận. Quyền truy cập tăng dần chỉ vì công việc nối qua nhiều bộ phận và vì các sai lệch buộc họ phải báo cáo. Năng lực của người chơi là quan sát, ghi nhận, đối chiếu và lựa chọn.

## 6. Art Reference and Direction

Art direction là **true 2D top-down pixel art** lấy cảm hứng từ reference GPT-Image do founder cung cấp: tàu công nghiệp tối và nhiều chi tiết; biển neon; cây xanh len vào máy móc; cửa sổ nhìn ra không gian; đông đúc nhưng bí ẩn. Reference chỉ định hướng mood, density, color relationship và material contrast; **không phải asset được phép đưa vào bản phát hành** và không được trace hoặc sao chép trực tiếp.

Quy chuẩn sản xuất:

- Modular tiles và sprites, tái sử dụng có chủ đích.
- Chính xác 3 tilesets: **Cargo/Industrial**, **Bio/Hydroponics**, **Habitation/Command**.
- Fixed room camera; mỗi phòng được bố cục để đọc được toàn bộ không gian chính mà không cần camera tự do.
- Ánh sáng 2D giới hạn, chủ yếu làm nổi điểm tương tác, cảnh báo và thay đổi escalation; tránh pipeline ánh sáng nặng.
- Silhouette, màu bộ phận và signage phải giúp định hướng trước khi người chơi đọc text.
- Crowd và machinery loops tạo mật độ ở lớp nền; NPC tương tác đầy đủ luôn dễ phân biệt.

## 7. Experience Structure

### 7.1 Duty Route Mystery

Mỗi chương dài 30–45 phút và có bốn nhịp cố định:

1. **Briefing:** nhận ca, nhiệm vụ và chuẩn vận hành.
2. **Routine:** thực hiện 2–3 duties để học không gian và trạng thái bình thường.
3. **Deviation:** phát hiện sai lệch, thu thập 4–7 meaningful clues và chứng kiến tối đa hai mốc escalation.
4. **Report:** sắp xếp bằng chứng, trả lời một central question và nộp một pillar conclusion.

Mỗi chương có đúng một central question và một “aha moment”: thời điểm các manh mối rời rạc cùng giải thích một sự thật lớn hơn. “Aha moment” phải do người chơi kết nối bằng chứng, không được NPC tuyên bố thay.

### 7.2 Action-based soft time

Thời gian là một bộ đếm **meaningful actions** theo chương, không phải đồng hồ thời gian thực.

**Làm thời gian tiến lên:**

- Hoàn thành hoặc thay đổi trạng thái một duty.
- Vận hành terminal/máy móc tạo kết quả mới.
- Mở quyền truy cập, phá seal hoặc kích hoạt quy trình không thể hoàn tác.
- Đối thoại đặt câu hỏi có tính cam kết và làm NPC phản ứng.
- Thu thập một clue từ môi trường đang hoạt động nếu hành động đó thay đổi trạng thái thế giới.
- Nộp report hoặc thực hiện lựa chọn cuối.

**Không làm thời gian tiến lên:**

- Di chuyển.
- Quan sát môi trường và đọc signage.
- Mở board.
- Đọc lại evidence đã thu thập, transcript hoặc duty log.
- Sắp xếp node/quan hệ trên board.
- Mở hint.
- Truy cập menu, settings hoặc save metadata.

Mỗi meaningful action phát sự kiện cho chapter state. Chapter state tăng action count, kiểm tra đúng thứ tự các threshold và áp dụng thay đổi escalation tương ứng. Mỗi chương có tối đa hai threshold và tối đa hai state transitions. Threshold chỉ thay đổi trạng thái đã authored—NPC availability, khóa cửa, signage, feed hoặc ambient state—không tự sinh nội dung mới. UI và phản hồi âm thanh phải làm rõ khi một hành động sẽ làm thời gian tiến lên trước khi người chơi xác nhận.

### 7.3 Core loop and data flow

Luồng hoàn chỉnh:

1. Chapter data nạp briefing, room state, duties, NPC state, clue definitions, action thresholds, board schema và report conditions.
2. Người chơi nhận briefing và di chuyển tự do trong room route.
3. Interaction system kiểm tra điều kiện authored của một tương tác.
4. Nếu tương tác hợp lệ, hệ thống trả kết quả: text/visual state, clue, duty progress và cờ `advances time`.
5. Nếu có tiến thời gian, chapter state tăng action count một lần, áp dụng tối đa một threshold mới cho hành động đó và lưu checkpoint sau khi trạng thái ổn định.
6. Evidence registry ghi clue đã thu thập, provenance và các node/relations mà clue có thể hỗ trợ.
7. Case board chỉ cho phép node, slot và relation đã định nghĩa cho chương; validation kiểm tra đủ bằng chứng hợp lệ để bật Submit.
8. Trước khi report, game cảnh báo nếu còn evidence đã thu thập nhưng chưa review; cảnh báo không chặn nộp.
9. Report lưu pillar conclusion của chương nhưng không tiết lộ đúng/sai.
10. Cuối chương, autosave ghi chapter result và mở chương kế tiếp.
11. Sau chương 5, ending resolver đọc năm pillar conclusions và final choice để chọn đúng một ending.

Các hệ thống presentation không tự sửa story state. Save system chỉ serialize state do chapter/evidence/board/report systems sở hữu. Nội dung data không được chạy logic tùy ý; mọi hiệu ứng phải chọn từ tập hành vi engine đã hỗ trợ.

## 8. Five-Chapter Narrative

### Chapter 1 — Cargo / Seal Breach

- **Routine:** kiểm seal, manifest và luồng chuyển hàng.
- **Deviation:** một biological container đã bị Command di chuyển trái quy trình; modified cargo worker bị dựng thành thủ phạm.
- **Central question:** ai thực sự gây ra seal breach và vì sao hồ sơ chỉ về phía modified worker?
- **Pillar conclusion:** breach là hành động che giấu có chủ ý từ chuỗi Command, không phải phá hoại của modified worker.
- **Aha:** timestamp và quyền truy cập chứng minh container đã được chuyển trước khi “breach” được ghi nhận.

### Chapter 2 — Hydroponics / Second Growth

- **Routine:** kiểm nước, growth trays và chỉ số dinh dưỡng.
- **Deviation:** sinh vật mẫu lấn át hệ cây hiện có thay vì hỗ trợ sản xuất lương thực.
- **Central question:** chương trình sinh học được thiết kế để nuôi thuộc địa hay thay thế một hệ sinh thái?
- **Pillar conclusion:** organisms là công cụ ecosystem replacement, không phải nguồn thức ăn thuộc địa.
- **Aha:** hiệu suất “thất bại” theo chuẩn lương thực lại khớp hoàn hảo với chỉ số displacement.

### Chapter 3 — Genetics / Creatures

- **Routine:** chuyển mẫu, đối chiếu hazard clearance và theo dõi khu nuôi.
- **Deviation:** marker gene của modified workers khớp cơ chế chịu đựng cần để vận hành/chăm sóc weapon ecosystem.
- **Central question:** modified workers và các sinh vật vũ khí có phải hai dự án riêng biệt?
- **Pillar conclusion:** modified workers và weapon là hai nhánh của cùng một chương trình.
- **Aha:** hồ sơ đã đổi tên nhưng shared lineage marker và protocol hazard cho thấy cùng nguồn thiết kế.
- Chỉ một engineered creature được thể hiện trực tiếp; các sinh vật khác chỉ xuất hiện qua dữ liệu, âm thanh, silhouette hoặc feed.

### Chapter 4 — Supply / Sleep Wing

- **Routine:** phân phối ration, berth supplies và wake-cycle requests.
- **Deviation:** lượng vật tư, sức chứa và lịch thức tỉnh không thể hỗ trợ settlement plan công bố; alternate coordinates khả thi đã bị xóa.
- **Central question:** Command có thật sự dự định lập thuộc địa tại điểm đến công bố không?
- **Pillar conclusion:** settlement plan là bất khả thi và một tuyến sống sót khác đã bị xóa để bảo vệ nhiệm vụ.
- **Aha:** supply deficit không phải lỗi—nó biến mất nếu mô hình hóa nhiệm vụ như một chuyến triển khai vũ khí không có thuộc địa đầy đủ.

### Chapter 5 — Command / Deployment

- **Routine:** chuyển status packet, xác nhận deployment checks và đồng bộ report cuối.
- **Deviation:** dữ liệu bị phân loại cho thấy target có sự sống phức tạp và deployment sắp bắt đầu.
- **Central question:** toàn bộ mission đang làm gì, ai phải chịu trách nhiệm và lựa chọn nào còn khả thi?
- **Pillar conclusion:** deployment sẽ cố ý hủy/thay thế một thế giới có sự sống phức tạp.
- **Aha:** năm chuỗi bằng chứng hợp nhất thành command authorization chain, weapon purpose, worker program, false settlement plan và inhabited target.
- Report cuối là final synthesis trước launch, sau đó mới hiện lựa chọn hành động.

## 9. Main NPC Roles

Game có đúng sáu NPC tương tác đầy đủ. Mỗi người có public role, private motive, một concealment và một unique interpretive clue:

1. **Modified cargo worker**
   - Public role: xử lý hàng nguy hiểm.
   - Private motive: bảo vệ nhóm modified workers khỏi một đợt purge mới.
   - Concealment: đã vào vùng seal trái lệnh để tìm bằng chứng tự minh oan.
   - Unique interpretive clue: nhận ra hazard markings đã bị đổi thứ tự sau khi container được chuyển.

2. **Warehouse supervisor**
   - Public role: quản lý manifest, seal và duty compliance.
   - Private motive: giữ vị trí để bảo vệ gia đình đang ngủ đông.
   - Concealment: ký xác nhận manifest mà không tận mắt kiểm tra theo yêu cầu của Command.
   - Unique interpretive clue: biết loại override nào chỉ xuất hiện khi lệnh đến từ chuỗi Command.

3. **Biologist**
   - Public role: đảm bảo hydroponics và biological samples an toàn.
   - Private motive: giữ chương trình sống đủ lâu để tìm cách giảm thiệt hại sinh thái.
   - Concealment: biết displacement là mục tiêu thiết kế nhưng giả vờ đó là contamination.
   - Unique interpretive clue: giải nghĩa “second growth” là replacement succession, không phải yield recovery.

4. **Surveillance technician**
   - Public role: duy trì camera, access log và sensor feeds.
   - Private motive: lưu một audit trail không thể bị Command xóa hoàn toàn.
   - Concealment: chủ động tạo blind spot để chuyển bản sao log.
   - Unique interpretive clue: phân biệt footage mất do lỗi với footage bị cắt bằng authorization-layer artifact.

5. **Supply officer**
   - Public role: cân đối ration, berth và wake-cycle supply.
   - Private motive: tìm tuyến sống sót cho số dân tối đa thay vì bảo vệ mission doctrine.
   - Concealment: giữ bản checksum của alternate coordinates đã bị xóa.
   - Unique interpretive clue: chứng minh settlement plan bất khả thi bằng chênh lệch supply-to-population.

6. **Command representative**
   - Public role: truyền lệnh, nhận report và bảo đảm deployment readiness.
   - Private motive: hoàn thành nhiệm vụ vì tin đây là cơ hội cuối của nhân loại.
   - Concealment: target classification và lệnh xóa alternate coordinates.
   - Unique interpretive clue: ngôn ngữ authorization cho thấy Command biết target có sự sống phức tạp trước khi launch.

NPC không có affinity meter, romance hoặc route riêng. Sự thay đổi lời thoại chỉ phản ánh chapter state, evidence đã lộ và tối đa hai escalation transitions.

## 10. Crowd Illusion

Cảm giác tàu đông người được tạo bằng:

- Crowd sprites chạy loop ngắn ở corridor/background, không có collision phức tạp hoặc dialogue tree.
- Announcement, queue noise, shadows sau kính, machinery activity và berth indicators.
- 2–4 remote-only characters xuất hiện qua text, intercom hoặc feed; họ không có scene tương tác đầy đủ.
- Surveillance chỉ là sequence tĩnh 2–3 frame, không phải video animation.
- Thay đổi density và route blocking theo authored chapter state, không mô phỏng lịch trình từng người.

Crowd là presentation layer; không tạo evidence, không thay đổi logic và không yêu cầu save state riêng ngoài chapter state hiện tại.

## 11. Evidence Model

Mỗi clue là một record authored gồm:

- ID duy nhất và chapter sở hữu.
- Nội dung hiển thị.
- Nguồn/provenance: người, địa điểm, terminal hoặc vật thể.
- Thời điểm thu thập và trạng thái đã review.
- Node types liên quan: Person, Place, Time, Evidence.
- Relation types có thể hỗ trợ.
- Hypothesis slot mà clue có thể đóng góp.
- Cờ hợp lệ cho report condition; clue trang trí không được tính vào ngưỡng.

Mỗi chương có 4–7 meaningful clues. Một clue có thể hỗ trợ nhiều cách diễn giải được authored, nhưng chỉ các liên hệ được định nghĩa mới hợp lệ. Evidence registry là nguồn sự thật duy nhất cho trạng thái thu thập/review; board tham chiếu clue ID thay vì nhân bản dữ liệu.

Game không khóa clue cốt lõi vĩnh viễn vì escalation. Nếu một presentation source biến mất, clue thiết yếu phải còn đường thu thập thay thế đã authored trong cùng chương. Clue tùy chọn có thể mất để tạo hậu quả, miễn không làm chapter không thể hoàn thành.

## 12. Constrained Case Board

Board có bốn loại node: **Person, Place, Time, Evidence**. Mỗi chương cung cấp:

- Một số node hữu hạn đã authored.
- Các hypothesis slots định trước.
- Quan hệ hữu hạn: **was at**, **occurred before/after**, **authorized**, **moved/accessed**, **supports**, **contradicts**.
- Điều kiện evidence tối thiểu cho từng slot và report.

Người chơi kéo node vào slot và nối bằng relation hợp lệ. Board từ chối relation không được phép ở cấp schema. Submit chỉ bật khi mọi slot bắt buộc có đủ số lượng và loại valid evidence, nhưng không cho biết cấu hình hiện tại đúng hay sai. Một cấu hình “đủ” có thể dẫn đến kết luận sai nếu evidence bị diễn giải sai.

Mỗi chương nộp đúng một pillar conclusion. Không có canvas vô hạn, node tự tạo, nhập text tự do hoặc thử mọi tổ hợp không giới hạn. Sau một lần submit, chapter kết thúc; muốn thử kết luận khác phải dùng Chapter Replay sau khi đã đạt ending đầu tiên.

## 13. Hint System

Hints là diegetic và có ba tier:

1. **Tier 1 — Shift reminder:** nhắc mục tiêu duty hoặc khu vực có dấu hiệu chưa đối chiếu.
2. **Tier 2 — System cross-check:** chỉ ra hai nguồn dữ liệu nên được so sánh.
3. **Tier 3 — Interpretive prompt:** đặt câu hỏi gần với relation/hypothesis cần dựng, nhưng không tự điền board hoặc nói đáp án.

Hint xuất hiện qua worker handbook, terminal diagnostics hoặc ghi chú audit phù hợp bối cảnh. Dùng hint không làm tiến thời gian, không làm mất clue, không khóa achievement cốt lõi và không gây penalty cho Good ending.

## 14. Ending Logic

Ending resolver dùng năm pillar conclusions đã lưu và final choice ở Chapter 5. Final choice là một trong bốn giá trị authored: **Accept Command**, **Blame Modified Workers**, **Destroy Weapon** hoặc **Redirect**. Redirect chỉ được mở khóa khi cả năm pillar conclusions đúng; ba lựa chọn còn lại luôn có đường xuất hiện phù hợp với final synthesis. Có đúng một Good ending và ba Bad endings:

1. **Good — Redirect**
   - Điều kiện: cả năm pillar conclusions đều đúng và người chơi chọn redirect.
   - Kết quả: expose authorization chain, mở khóa alternate coordinates và redirect con tàu trước deployment.

2. **Bad — Obedience**
   - Điều kiện: người chơi chọn chấp nhận Command, bất kể số pillar đúng.
   - Kết quả: mission tiếp tục; thế giới có cư dân bị hủy/thay thế qua terraform.

3. **Bad — Scapegoat**
   - Điều kiện: người chơi quy trách nhiệm cho modified workers, hoặc final synthesis khẳng định họ là tác nhân chủ mưu.
   - Kết quả: modified workers bị purge và mission tiếp tục.

4. **Bad — Ruin**
   - Điều kiện: người chơi chọn Destroy Weapon; lựa chọn này đại diện cho việc biết phần lớn sự thật nhưng phá weapon sai cách.
   - Kết quả: weapon bị phá sai cách, làm hư hại hệ sinh thái life-support của tàu.

Ending ánh xạ trực tiếp theo final choice; Redirect có thêm guard năm pillar đúng. Vì Redirect bị khóa khi guard sai, mọi trạng thái có thể submit đều ánh xạ đúng một ending, không cần priority, không có ending thứ năm hoặc trạng thái rỗng. Game không xác nhận correctness tại report của từng chapter; việc Redirect xuất hiện chỉ là payoff ở final synthesis.

## 15. Save, Replay and Error Recovery

- Autosave bắt buộc ở đầu và cuối mỗi chapter.
- Trong chapter, checkpoint được cập nhật sau meaningful action khi state transition đã hoàn tất.
- Duy trì một backup của checkpoint hợp lệ gần nhất trước khi ghi đè.
- Save ghi schema version, chapter ID, action count, threshold state, duty state, interaction state, evidence registry, board state và conclusions.
- Khi load, validation kiểm tra schema, ID tham chiếu, action/threshold consistency và report state.
- Nếu save hiện tại invalid/corrupt, tự khôi phục backup checkpoint và thông báo ngắn cho người chơi.
- Nếu cả checkpoint hiện tại và backup đều invalid, khôi phục autosave đầu chapter; không xóa progression của các chapter đã hoàn thành.
- Trước report, cảnh báo evidence đã thu thập nhưng chưa review; người chơi vẫn được submit nếu board đủ điều kiện.
- **Chapter Replay** mở sau ending đầu tiên. Replay dùng snapshot đầu chapter, cho phép thay conclusion và tạo một ending history mới mà không phá save completion gốc.

Không có manual save giữa mọi trạng thái để tránh tạo state tổ hợp ngoài kiểm soát. Steam Cloud có thể được đánh giá ở launch planning như tính năng nền tảng; game không xây cloud backend riêng.

## 16. Architecture and Component Boundaries

Khuyến nghị kỹ thuật: **Godot 4**, true 2D, data-driven content, local-only runtime.

Các component và quyền sở hữu:

- **Content Data:** định nghĩa chapter, rooms, duties, interactions, dialogue text, clues, thresholds, board schema và report conditions. Không sở hữu runtime state và không thực thi script tùy ý.
- **Chapter State Manager:** nguồn sự thật cho chapter phase, action count, escalation thresholds và authored world flags.
- **Movement/Interaction:** xử lý di chuyển, hit targets và gửi intent; không tự tăng thời gian hay cấp clue.
- **Duty System:** theo dõi 2–3 duties/chapter và trả kết quả authored cho Chapter State Manager.
- **Dialogue/Terminal Presentation:** hiển thị nội dung và lựa chọn; gửi interaction result, không trực tiếp sửa save/evidence.
- **Evidence Registry:** sở hữu collected/reviewed/provenance state và kiểm tra clue ID.
- **Case Board:** sở hữu layout/relations hiện tại; validation dựa trên board schema và tham chiếu Evidence Registry.
- **Report/Conclusion System:** khóa một pillar conclusion/chapter và chuyển chapter khi Submit hợp lệ.
- **Ending Resolver:** hàm xác định dựa duy nhất trên năm conclusions và final choice.
- **Save/Recovery:** serialize các state owner qua schema có version; validate và rollback, không phát minh default làm đổi kết quả truyện.
- **Presentation Layer:** tilemap, sprite, UI, 2D lights, audio, crowd loops và accessibility feedback; không sở hữu logic truyện.

Boundary bắt buộc: mọi thay đổi gameplay đi qua một interaction result được Chapter State Manager áp dụng nguyên tử; sau đó Evidence, Board eligibility, presentation và save lần lượt cập nhật từ state đã chốt. Cách này ngăn action count lệch, clue được cấp hai lần hoặc save giữa một transition.

## 17. Art, Audio and Accessibility

### 17.1 Art and UI

- Pixel art giữ pixel grid nhất quán và không dùng smoothing.
- Điểm tương tác có silhouette/contrast riêng; không phụ thuộc duy nhất vào neon glow.
- Board ưu tiên khả năng đọc text và relation hơn trang trí.
- Mỗi escalation có ít nhất hai kênh báo hiệu trong số visual state, UI text và audio.

### 17.2 Audio

- Không full VO; dùng text dialogue, radio texture ngắn không lời và vocal barks giới hạn nếu ngân sách cho phép.
- Ambient layers phân biệt ba nhóm không gian và thay đổi tối đa hai lần/chapter.
- SFX riêng cho action tiến thời gian, clue acquired, board valid-for-submit và warning.
- Music tiết chế, ưu tiên tension bed có thể loop; không yêu cầu score tuyến tính dài 3–5 giờ.

### 17.3 Accessibility

- Rebind keyboard/mouse controls và hỗ trợ điều khiển chỉ bằng keyboard cho board.
- Text size tối thiểu có tùy chọn tăng; UI không nhúng text quan trọng vào pixel asset.
- Không dùng màu là tín hiệu duy nhất; relation, warning và NPC state có icon/label.
- Tùy chọn giảm flashing, screen shake và intensity của 2D lights.
- Subtitle/caption cho mọi thông tin âm thanh có ý nghĩa gameplay.
- Pause không làm mất thời gian; không có challenge phụ thuộc phản xạ hoặc timer thực.
- English copy dùng câu ngắn, thuật ngữ nhất quán và glossary diegetic cho từ chuyên môn.

## 18. AI Provenance and Disclosure

- Founder-provided GPT-Image reference chỉ là nguồn tham khảo thẩm mỹ, không phải shippable asset.
- Asset phát hành phải do con người tạo, được cấp phép rõ ràng hoặc mua với quyền thương mại phù hợp; provenance được lưu theo asset.
- Nếu generative AI được dùng để ideate, draft hoặc tạo asset trung gian/asset phát hành, đội ngũ phải ghi lại tool, ngày tạo, input source, mức chỉnh sửa và quyền sử dụng.
- Trước itch.io public test và Steam submission, rà soát disclosure theo chính sách hiện hành của từng nền tảng. Khai báo trung thực mọi AI-generated content còn tồn tại trong build.
- Không live AI trong game, không gửi dữ liệu người chơi tới model và không phụ thuộc API AI khi runtime.
- Nội dung truyện, clue logic và conclusion phải được human review để tránh mâu thuẫn và giữ quyền tác giả rõ ràng.

## 19. Production Gates

### 19.1 Prototype gate

Prototype có đúng:

- Một cargo room.
- Một NPC.
- Một terminal.
- Một static camera image.
- Bốn clues.
- Sáu meaningful actions.
- Escalation tại action 3 và 5.
- Case board sáu node.

Playtest tối thiểu 8 người chưa được giải thích trước. Gate đạt khi:

- Ít nhất 5/8 hiểu rằng meaningful action làm thời gian tiến lên.
- Ít nhất 5/8 đưa ra conclusion có dẫn bằng chứng.
- Không quá 2/8 dùng brute-force để vượt board.
- Sau khi authoring tools tồn tại, 10 phút authored content mới được tạo trong không quá 12 giờ công.

Prototype có tối đa hai revision loops. Nếu sau vòng thứ hai vẫn không đạt toàn bộ gate, dự án phải kill hoặc pivot ở cấp core interaction; không mở rộng content để che lỗi.

### 19.2 Vertical slice gate

Vertical slice là một chapter 30–45 phút đạt gần chất lượng phát hành, dùng một tileset hoàn chỉnh, đủ bốn nhịp Duty Route Mystery, 2–3 duties, 4–7 clues, hai escalation, board/report, save/recovery và accessibility cơ bản.

Gate đạt khi:

- 80% người test hoàn thành mà không cần facilitator can thiệp.
- Ít nhất 70% giải thích đúng central question bằng hai bằng chứng cụ thể.
- Không quá 20% cố brute-force board sau khi hiểu luật.
- Median playtime nằm trong 30–45 phút.
- Không có lỗi mất tiến trình, softlock hoặc ending/report state không thể phục hồi.
- Founder có thể sửa text, clue condition và threshold bằng content data mà không thay logic engine.

Không đạt gate sau hai vòng sửa có mục tiêu thì cắt presentation hoặc độ phức tạp clue trước; không tăng chapter/NPC/system.

### 19.3 Full-production gate

Chỉ vào full production khi prototype và vertical slice đều đạt gate, chi phí/thời gian thực tế còn tương thích mục tiêu 12–18 tháng ở 5–10 giờ/tuần, và backlog nội dung khớp scope cuts.

Full build được coi là content complete khi:

- Đủ năm chapter, sáu NPC đầy đủ, năm pillar conclusions và bốn endings.
- Mọi clue cốt lõi có đường thu thập hợp lệ dưới mọi escalation state.
- Có thể chơi từ New Game tới từng ending mà không dùng debug tools.
- English copy đã consistency edit; toàn bộ asset có provenance.
- Hiệu năng, save migration, input và readability đạt tiêu chí release validation.

## 20. Test Criteria

### 20.1 Logic tests

- Mỗi action được đánh dấu đúng là có/không tiến thời gian.
- Một interaction không thể tăng action count hoặc cấp clue hai lần ngoài ý đồ authored.
- Threshold chỉ kích hoạt một lần, đúng action count, tối đa hai/chapter.
- Mỗi chapter có đúng 2–3 duties, 4–7 meaningful clues, một central question, một aha moment và một pillar conclusion.
- Mọi board submission hợp lệ có đủ evidence theo schema; board không tiết lộ correctness.
- Mọi tổ hợp conclusion/final choice hợp lệ trả đúng một trong bốn endings; Redirect không thể chọn nếu thiếu bất kỳ pillar đúng nào.
- Good chỉ xuất hiện khi cả năm pillar đúng và chọn Redirect.

### 20.2 Content and usability tests

- Người test phân biệt rõ movement/reading với meaningful action.
- Người test có thể chỉ ra dấu hiệu trước khi xác nhận một action tiến thời gian.
- Central question có thể giải bằng clue trong chapter, không cần kiến thức ngoài game.
- Command được người test mô tả là có lý lẽ đạo đức dù hành động không thể chấp nhận; nếu chỉ được đọc như phản diện đơn giản, writing phải sửa.
- Modified workers được hiểu là con người bị công cụ hóa, không phải “quái vật bí mật”.
- Fixed camera, signage và interaction contrast đủ để tìm route mà không cần minimap.

### 20.3 Reliability and accessibility tests

- Kill/relaunch ở đầu chapter, sau action, tại threshold, trước report và sau ending đều khôi phục state nhất quán.
- Corrupt save có kiểm soát khôi phục backup hoặc chapter start như đặc tả.
- Chapter Replay không ghi đè completion gốc.
- Toàn bộ critical path dùng được với keyboard-only và remapped controls.
- Không có thông tin bắt buộc chỉ truyền bằng màu hoặc âm thanh.
- Text ở setting lớn nhất không bị cắt trong briefing, dialogue, evidence và board.

## 21. Explicit Scope Cuts

Hard caps cho bản phát hành:

- 5 chapters.
- 6 full NPCs và 2–4 remote-only characters.
- 3 tilesets.
- Surveillance tĩnh 2–3 frames.
- Tối đa 2 escalation state transitions/chapter; bốn nhịp cấu trúc chương không tính vào giới hạn này.
- 1 Good ending và 3 Bad endings.
- Chỉ 1 engineered creature được thể hiện trực tiếp.
- Crowds chỉ là background loops/feeds.

Khi cần cắt thêm, thứ tự ưu tiên cắt là: cosmetic variants → optional dialogue → remote-only character appearances → optional clues không cần cho report → secondary room dressing. Không cắt central question, pillar evidence, action-time clarity, save recovery, accessibility critical path hoặc ending coherence.

## 22. Risks and Mitigations

- **Founder không phải programmer / thời gian thấp:** dùng Godot 4, data-driven authoring, content schema hữu hạn và gate 10 phút content/12 giờ để đo chi phí thật.
- **Mystery quá khó hoặc quá dễ:** central question đơn, 4–7 clues, constrained board, ba tier hints và playtest người chưa biết cốt truyện.
- **Soft-time khó hiểu:** pre-confirmation feedback, SFX riêng, prototype metric 5/8 và không tính movement/reading.
- **Brute-force board:** predefined slots/relations, evidence-type requirements, submit một lần/chapter và metric không quá 2/8 ở prototype.
- **Branching content phình to:** một pillar conclusion/chapter, tối đa hai state transitions, dialogue phản ánh state thay vì route quan hệ.
- **Art density vượt ngân sách:** ba modular tilesets, fixed camera, limited lights, crowd loops và static surveillance.
- **Cốt truyện biến Command thành phản diện đơn giản:** mỗi reveal phải giữ lập luận sinh tồn, hậu quả và bằng chứng về lựa chọn có chủ ý.
- **Clue bị mất gây softlock:** validation nội dung và đường thu thập thay thế cho mọi clue cốt lõi.
- **Save hỏng hoặc state lệch:** atomic interaction result, versioned schema, checkpoint backup và chapter-start fallback.
- **AI/IP/licensing risk:** reference không ship, không trace, provenance ledger và disclosure review trước từng platform submission.
- **Commercial target không khớp thị trường:** itch.io test trước, theo dõi completion/clarity/interest định tính, rồi mới chốt pricing, localization và Steam launch plan.

## 23. Release Validation Strategy

### 23.1 itch.io validation

Phát hành test build miễn phí hoặc giới hạn quyền truy cập trên itch.io sau vertical slice/full-content alpha, tùy launch planning. Mục tiêu là kiểm chứng:

- Người chơi có hiểu action-time và board mà không cần hướng dẫn trực tiếp.
- Completion rate, median chapter duration và điểm bỏ cuộc.
- Tỷ lệ conclusion dựa trên evidence thay vì đoán/brute-force.
- Khả năng đọc art/UI trên các cấu hình Windows phổ biến trong nhóm test.
- Save/recovery, input rebinding và accessibility critical path.
- Mức hứng thú tiếp tục/chấp nhận wishlist, dùng như tín hiệu định tính chứ không tự suy ra doanh số.

Build chỉ chuyển sang Steam commercial preparation khi không còn progression blocker, các metric usability của vertical slice tiếp tục đạt và phản hồi không chỉ ra lỗi core loop cần pivot.

### 23.2 Steam commercial validation

Trước submission:

- Chạy clean install, upgrade install và offline play trên Windows.
- Kiểm tra full playthrough cho bốn endings và Chapter Replay.
- Xác nhận store copy, screenshots/trailer phản ánh đúng no-combat mystery gameplay.
- Hoàn tất content/legal review, asset licenses và AI disclosure theo chính sách Steam hiện hành.
- Chốt price, launch date, minimum specs và localization bằng launch planning dựa trên dữ liệu test.
- Kiểm tra achievements/Steam Cloud chỉ nếu launch planning đưa chúng vào phạm vi; không được làm chậm core release nếu chưa cam kết.

Release candidate không được có crash tái hiện được, progression blocker, save corruption không phục hồi, text cắt trên critical path hoặc trạng thái ending sai.

## 24. Acceptance Criteria for This Design

Thiết kế được chấp nhận để chuyển sang implementation planning khi:

- Tất cả mục tiêu, constraints, pillars và non-goals trong tài liệu được coi là nguồn phạm vi chính thức.
- Core loop từ briefing tới ending có data flow và component owner rõ ràng.
- Action-based soft time phân loại rõ hành động có/không tiến thời gian và giới hạn escalation.
- Cả năm chapter có routine, deviation, central question, pillar conclusion và aha moment nhất quán với story truth.
- Sáu NPC đáp ứng đủ public role, private motive, concealment và unique interpretive clue; không có affinity/romance.
- Evidence, constrained board, hints, endings, save/replay và recovery không có trạng thái mơ hồ.
- Art/audio/accessibility phù hợp hard caps và reference không bị coi là shippable asset.
- Godot 4, data-driven, no backend và no live AI là recommendation kỹ thuật chính thức.
- Prototype, vertical slice, full-production và release gates đều đo được.
- Scope cuts, risks và mitigation đủ rõ để implementation planning không cần tự thêm feature.
- Không còn mục bỏ trống, ghi chú chờ xử lý hoặc quyết định chưa chốt bị trình bày như sự thật; các quyết định thương mại chưa chốt được giao rõ cho implementation/launch planning.
