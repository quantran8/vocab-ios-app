# Phạm vi học và trình độ từ vựng

**Trạng thái:** đã chốt hướng ngày 09/12/2026, sửa lại cùng ngày: mỗi bộ từ chỉ có một cách chia (theo trình độ hoặc theo chủ đề); ở bộ theo trình độ, chủ đề nằm bên trong từng mức và "Ưu tiên chủ đề" là tuỳ chọn; hoãn chế độ "Đúng mức tôi chọn". Đã đưa vào `design/ui-design-mockup/ui-mockup.html` (Luồng 0b, 1.1, 1.10, 2.2, 4.1 và Luồng 4b, ghi "chưa có trong app") và `design/DESIGN_SYSTEM.md` (5.4, 5.9, 6.4, 7). Trong app mới có nút "Tôi biết nghĩa này" (3.7).
**Bản vẽ:** [scope-and-level-proposal.html](scope-and-level-proposal.html) (mở trong trình duyệt; các flow A–F nhắc trong file này nằm ở đó).
**Cập nhật:** 09/12/2026

## 1. Bản chất của app (giữ nguyên)

Syll ra đời để **tự học vài từ mỗi ngày**. Bài học hằng ngày tự trộn từ cần ôn với từ mới. Trình độ của người học chỉ là **mốc tham chiếu** để chọn từ mới gần với họ. Nó không phải một lộ trình phải học cho xong.

Mọi thay đổi dưới đây phải giữ được điều đó. Hướng nào biến app thành một khoá học chia theo mức thì bị loại (xem mục 4).

App phục vụ hai kiểu người học bằng **hai loại bộ từ**, mỗi loại một cách chia (chốt 09/12/2026):
- **Bộ theo trình độ** (ví dụ Everyday): người học chỉ trả lời một câu, trình độ từ vựng của mình, rồi mỗi ngày học vài từ gần mức đó. Người mới bắt đầu ở đây. Người nâng cao chọn mức cao hơn là có từ khó hơn trong cùng luồng. Chủ đề nằm bên trong từng mức: để xem, và để ưu tiên nếu muốn (tuỳ chọn).
- **Bộ theo chủ đề** (IELTS, TOEIC, Business): người học chọn chủ đề mình cần. Không có trình độ.

Người không cần phần mở rộng thì không phải đọc hay chọn gì thêm.

## 2. Vấn đề

### 2.1 Phạm vi học trông ít

- Màn chọn bộ từ chỉ ghi "12 chủ đề", màn chủ đề không có số từ. Người học không thấy mỗi chủ đề có hàng trăm từ.
- Bước Chủ đề bắt người học chọn từ con số 0, đúng lúc họ chưa biết chủ đề nào hợp.
- Gói miễn phí **không còn giới hạn số chủ đề** (chỉ giới hạn số từ mới). Code và tài liệu vẫn còn phần giới hạn chủ đề: `maxTopics`, `FREE_TOPIC_LIMIT`, `TopicPicker(maxTopics:)`, chip khoá trong `EditFocusView`, `PaywallView(reason: .topics)`, CLAUDE.md, mockup "Trọng tâm · gói miễn phí".

### 2.2 Trình độ bị giấu và không bao giờ được chỉnh

- Onboarding hỏi trình độ hoặc cho làm bài kiểm tra. Sau đó trình độ chỉ hiện ở Hồ sơ ("English level: B1"), không có câu nào nói nó dùng để làm gì.
- Backend dùng trình độ để **sắp thứ tự** từ mới, sau mức phổ biến của nghĩa (`core → common → peripheral`): từ ở mức của người học trở lên đến trước, gần nhất trước, rồi mới đến từ dễ hơn; không loại từ mới nào (DECISIONS "New-word Meaning").
- Từ commit `38072f9` (08/12/2026), trình độ còn **loại** nghĩa mở rộng dưới mức (nghĩa khác của từ đã biết), trừ nghĩa thuộc chủ đề đang học hay lộ trình riêng, và bỏ nghĩa chưa học dưới mức khỏi mẫu số "thành thạo" của từ. Đổi trình độ vì vậy có thể làm số "đã học 1/3" của một từ thay đổi.
- Mỗi nghĩa có mức CEFR trong dữ liệu, nhưng app không hiện ở đâu cả.
- Trình độ sai (quá dễ hoặc quá khó) thì cứ sai mãi, trừ khi người học tự vào Hồ sơ đổi.

Hệ quả: người học không biết mình đang học từ ở mức nào, không thấy bài kiểm tra có tác dụng, và không có lúc nào được hỏi "đổi trình độ chưa?".

### 2.3 Bộ nào có trình độ, bộ nào không: không ai nói

Hướng đầu tiên của bản đề xuất (sáng 09/12/2026) cho mọi bộ có chủ đề, và chỉ bộ "theo mức" có thiết lập trình độ. Trên màn:
- Màn chọn bộ từ không nói bộ nào học theo trình độ. Người mới chọn A1 ở bước trước rồi chọn IELTS mà không biết bộ này gần như toàn từ khó.
- Đổi bộ trong sheet Trọng tâm thì hàng trình độ tự biến mất, card Đang học mất dòng trình độ, không có câu nào giải thích.
- Ở bộ theo chủ đề, trình độ bị ẩn nhưng vẫn chạy ngầm (xếp thứ tự, bỏ nghĩa phụ dễ hơn mức) và pill mức vẫn hiện trên thẻ học: giấu một thứ đang có tác dụng (ngược §3.12).
- Bộ theo mức có cả mức lẫn chủ đề: hai trục tranh nhau trên card Đang học, trong khi chủ đề ở bộ này không đổi gì (chọn sẵn tất cả, planner không xét chủ đề).

## 3. Hướng đề xuất (đã chốt hướng 09/12/2026)

| Vấn đề | Cách giải quyết |
|---|---|
| Không biết bộ nào học theo trình độ (2.3) | Mỗi bộ có đúng một nhãn, "Theo trình độ" hoặc "Theo chủ đề", ngay trên dòng của bộ (3.1) |
| Level lúc có lúc không (2.3) | Bộ theo trình độ chỉ chọn mức; bộ theo chủ đề chỉ chọn chủ đề, level không có tác dụng cả ở backend (3.2, 3.3) |
| Phạm vi trông ít (2.1) | Số từ ở mọi nơi; bộ theo trình độ học cả bộ, mở một mức thì thấy các chủ đề của nó; bộ theo chủ đề có số từ trên chip (3.1, 3.2, 3.3) |
| Muốn từ về một chủ đề ở bộ theo trình độ (ví dụ du lịch ở A2) | "Ưu tiên chủ đề": tuỳ chọn, tắt mặc định, ưu tiên chứ không lọc (3.2) |
| Trình độ bị giấu, không biết nó dùng để làm gì (2.2) | Mức của nghĩa ở Chi tiết từ; dòng "Trình độ từ vựng B1" và tiến độ theo mức trên card Đang học; câu giải thích trên trang chọn mức và màn kết quả bài kiểm tra (3.2, 3.4) |
| Trình độ sai thì sai mãi (2.2) | Đổi được từ Trang chủ qua sheet Trọng tâm (3.5) |
| Từ quá dễ | "Tôi biết nghĩa này" bỏ qua từng nghĩa, sau 7 ngày hỏi lại (3.7) |
| Muốn học hết chủ đề này rồi mới sang chủ đề khác | "Học lần lượt", chỉ ở bộ theo chủ đề (3.8) |
| Người học nâng cao | Bộ theo trình độ: chọn mức cao hơn. Hoặc chọn bộ theo chủ đề. Chế độ "Đúng mức tôi chọn" hoãn lại (4.2) |

### 3.1 Hai loại bộ từ, nói rõ trên màn chọn bộ (flow A)

- Backend đặt `collection.organizedBy`: `level` hoặc `topic`. Mỗi bộ chỉ có một cách chia.
- Trên màn chỉ có **hai nhãn: "Theo trình độ" và "Theo chủ đề"**. Không có "theo tình huống" hay "theo lĩnh vực": với người học, chọn Office (TOEIC) hay Finance (Business) cũng là chọn chủ đề, app chạy giống nhau. Ba nhãn sẽ khiến người học nghĩ có ba cách hoạt động.
- **Không dùng chữ "CEFR"** ở đâu trên màn: người mới không biết nó là gì. Ký hiệu A1–C2 luôn đi kèm tên mức ("A1 · Mới bắt đầu") ở trang chọn mức.
- **Mỗi dòng bộ từ:** tên, mô tả, rồi một dòng: nhãn + số.
  - Theo trình độ: "Theo trình độ · A1–C2 · 3.480 từ" (khoảng mức của bộ, backend tính từ mức của các nghĩa).
  - Theo chủ đề: "Theo chủ đề · 19 chủ đề · 11.950 từ".
  - Mô tả (backend `description`) nói bộ dành cho ai: "Từ dùng hằng ngày. Hợp với người mới bắt đầu." / "Từ học thuật cho bài thi. Cần có nền tảng." Câu này mô tả bộ, không phán về người học.
- Bộ theo trình độ đứng đầu danh sách và được chọn sẵn.
- Đổi bộ (onboarding hay sheet Trọng tâm): phần bên dưới đổi theo nhãn của bộ. Tiêu đề của phần đó ("Trình độ" hoặc "Chủ đề") khớp với nhãn, nên người học thấy vì sao nó đổi.

### 3.2 Bộ theo trình độ: chọn mức; chủ đề nằm trong từng mức (flow A, B)

- **Phạm vi là cả bộ.** Không có bước Chủ đề trong onboarding. Chủ đề không đứng ngang hàng với mức, mà nằm **bên trong** từng mức:
  - Một chủ đề trải qua nhiều mức (Travel có từ A1 đến C1): "các chủ đề của B1" là các chủ đề có từ ở mức B1, lấy từ dữ liệu, không theo một bảng giáo trình. Backend đếm theo từng cặp mức × chủ đề.
  - Lý do không để chủ đề thành thứ phải chọn: chọn sẵn tất cả thì nó không đổi gì (planner không xét chủ đề), và người học phải hiểu hai trục cạnh nhau. Nhiều từ thông dụng ("get", "important") không thuộc chủ đề rõ ràng.
- **Onboarding:** Chào → Bộ từ → **Trình độ** → Lịch học → Sẵn sàng → Tạo tài khoản. Trang Trình độ: "Vốn từ của bạn ở mức nào?", câu "Syll đưa từ ở mức này trở lên trước, rồi mới đến từ dễ hơn.", thẻ bài kiểm tra ở đầu, rồi A1–C2. Mỗi mức có tên và **vài chủ đề chính, rồi "và N chủ đề khác"** ("A2 · Sơ cấp · Shopping, Travel, Food và 8 chủ đề khác"): người mới thấy mức đó gồm những gì, và vẫn chỉ chọn một thứ. Không dùng "+8": không nói 8 cái gì.
  - Chủ đề chính = chủ đề **đặc trưng nhất** của mức (chiếm phần lớn hơn ở mức đó so với các mức khác), không phải nhiều từ nhất: nhiều từ nhất thì mức nào cũng ra Work, Travel, các mức trông như nhau. Backend chọn sẵn.
  - Tối đa 3 tên, tối đa 2 dòng kể cả phần "và N chủ đề khác": dài hơn thì bớt tên, N tăng ("Work, Health và 10 chủ đề khác"); không cắt giữa chữ. Mức có ít chủ đề thì không có phần này. Chuỗi có dạng số nhiều.
  - Cùng dòng này ở trang Trình độ trong Trọng tâm, Hồ sơ và màn kết quả bài kiểm tra.
- **Trang chủ, card Đang học:** tên bộ, dòng chỉ để đọc "Trình độ từ vựng B1" (có ưu tiên: thêm một dòng riêng "Ưu tiên Travel và 1 chủ đề khác"; luôn một hàng, tên dài cắt "…", phần "và N chủ đề khác" không bị cắt; danh sách đủ ở Trọng tâm), thanh tổng "đã học / tổng", rồi tiến độ theo mức ("B1 · 312 / 980"). Hiện ba mức bắt đầu từ trình độ của người học (ở C1, C2: ba mức cuối), rồi "Xem tất cả (6)" mở cả sáu mức theo thứ tự A1 → C2. Mức học hết: thanh Green. Không có chữ "hoàn thành", không phần trăm lên cấp.
  - **Mở một mức** (chạm hàng mức, mũi tên xoay): ba chủ đề của mức đó, mỗi chủ đề "đã học / tổng" ở mức đó, rồi "Xem cả 12 chủ đề của B1 ›". Ba chủ đề đầu: chủ đề ưu tiên, rồi chủ đề vừa có từ mới gần nhất, rồi chủ đề nhiều từ nhất.
  - "Xem cả N chủ đề" mở sheet của mức: mọi chủ đề có từ ở mức đó, cùng thứ tự. Chỉ để xem: không có nút học, không chọn gì ở đây.
- **Ưu tiên chủ đề** (phần mở rộng, sheet Trọng tâm, không có trong onboarding):
  - Tắt mặc định: không chủ đề nào được chọn. Câu luôn hiện: "Không bắt buộc. Chủ đề bạn chọn đến trước, rồi đến các từ khác."
  - **Ưu tiên, không lọc:** từ của chủ đề đã chọn đến trước, theo thứ tự thường (mức của người học trở lên trước, rồi dễ hơn); hết thì Syll tiếp tục với các từ khác. Lọc thì A2 + Travel chỉ khoảng 100 từ, vài tuần là hết, phải có trạng thái "hết từ" và lời mời đổi chủ đề; ưu tiên thì không bao giờ cạn.
  - Không giới hạn số chủ đề ưu tiên (sẽ là một ngưỡng ẩn) và không có link "Chọn tất cả". Chọn hết thì dòng trên nút Lưu nói "Ưu tiên cả 12 chủ đề: thứ tự như không ưu tiên."
  - Chủ đề ưu tiên đã học hết: chip có dấu ✓, vẫn được chọn (không tự bỏ). Card Bài học hôm nay báo một lần "Đã học hết Travel. Từ mới giờ đến từ các chủ đề khác." đến khi bắt đầu buổi kế tiếp. Dòng ưu tiên trên card Đang học chỉ tính các chủ đề còn từ; hết cả thì dòng này mất.
  - Không có "Học lần lượt" ở bộ này: ưu tiên đã đủ.
- **Sẵn sàng:** "Trình độ từ vựng · B1", "Bộ từ · Everyday", "Từ để học · 3.480 từ".
- Thứ tự từ mới khi không ưu tiên **không đổi**: mức phổ biến của nghĩa, lộ trình riêng, độ gần trình độ (`curated_rank`).

### 3.3 Bộ theo chủ đề: chọn chủ đề, không có trình độ (flow A, B)

- **Onboarding:** Chào → Bộ từ → **Chủ đề** → Lịch học → Sẵn sàng → Tạo tài khoản. Không hỏi trình độ.
- Chủ đề **không chọn sẵn**: "Bạn cần ôn chủ đề nào?", phụ đề "Chọn chủ đề bạn cần ôn." Người chọn những bộ này thường đã biết mình cần chủ đề nào.
- Mỗi chip có số từ; thanh dưới có dòng tổng ("3 chủ đề · 3.030 từ"); chưa chọn gì thì nút bị khoá, kèm "Chọn ít nhất một chủ đề" (Ink 500, không phải lỗi).
- **Trình độ không có tác dụng ở bộ này**, cả ở backend: planner không xếp thứ tự theo trình độ và không bỏ nghĩa phụ dễ hơn mức. Đây là điều kiện để không hiện trình độ: không hiện vì không dùng, không phải vì giấu.
- Không có dòng trình độ trên card Đang học, không có hàng Trình độ trong Trọng tâm. Hồ sơ không có hàng Trình độ.
- Card Đang học giữ cấu trúc: tối đa 3 chủ đề rồi "Xem tất cả (N)"; ba chủ đề hiện trước là ba chủ đề vừa có từ mới gần nhất (5.1.6).
- Người mới chọn IELTS: không có câu cảnh báo (app chưa biết trình độ của họ). Mô tả bộ ("Cần có nền tảng") là chỗ duy nhất nói điều đó, nên phải viết rõ.

### 3.4 Trình độ: thấy được (flow C)

Trình độ thấy được ở card Đang học (tiến độ theo mức, 3.2), trang chọn mức và màn kết quả bài kiểm tra. Mức của từng nghĩa chỉ ở Chi tiết từ.

- **Mức CEFR của nghĩa** trên mỗi nghĩa ở **Chi tiết từ**, ở **mọi bộ** (mức là thông tin của nghĩa, một từ có thể đến từ nhiều bộ). Đây là chỗ người học hỏi "vì sao nghĩa C2 này chưa được dạy?". Mức là của **nghĩa**, không phải của từ.
- **Không có pill mức trên thẻ học** (chốt 09/12/2026):
  - Việc nó từng làm (cho thấy trình độ được dùng) giờ do tiến độ theo mức trên card Đang học làm: học xong một buổi là số của mức tăng.
  - Thẻ giống nhau ở mọi bộ: không có quy tắc phụ "pill chỉ ở bộ theo trình độ".
  - Thẻ học là lúc học nghĩa; "B2" không giúp nhớ nghĩa, và là ký hiệu người mới chưa hiểu.
  - Có ưu tiên chủ đề thì thẻ A2 đến với người học B1: pill "A2" dễ đọc thành "app cho tôi từ quá dễ".
  - Ai muốn biết mức: "Xem chi tiết" trên thẻ, hoặc Chi tiết từ.
- Một màu trung tính cho mọi mức. Không tô màu "dễ" hay "khó" so với trình độ.
- Màn kết quả bài kiểm tra: "Từ mới sẽ bắt đầu gần mức B1."
- Gọi là **"Trình độ từ vựng"** ở mọi nơi, Hồ sơ cũng vậy. App chỉ đo từ vựng; CEFR thật đo cả bốn kỹ năng, nên không bao giờ viết "Bạn đạt B1".

### 3.5 Đổi bộ và đổi trình độ ở một chỗ (flow B)

- "Đổi" ở tiêu đề Đang học mở sheet **Trọng tâm**: chip bộ từ, dưới chip một dòng nhãn của bộ đang chọn ("Theo trình độ · A1–C2 · 3.480 từ"), rồi phần của bộ đó:
  - Bộ theo trình độ: hàng "Trình độ từ vựng · B1 ›", đẩy sang trang Trình độ trong sheet (`SheetBackButton`): câu giải thích, bài kiểm tra, A1–C2. Hồ sơ mở cùng trang đó. Dưới đó là "Ưu tiên chủ đề" (3.2): câu giải thích và chip chủ đề có số từ, không chip nào chọn sẵn.
  - Bộ theo chủ đề: chip chủ đề có số từ, rồi "Học lần lượt" (3.8).
- Chuyển từ bộ theo chủ đề sang bộ theo trình độ khi chưa từng có trình độ: hàng ghi "Chọn trình độ ›", nút Lưu bị khoá, dòng trên nút "Chọn trình độ để lưu".
- Chuyển từ bộ theo trình độ sang bộ theo chủ đề: trình độ được giữ cho lần quay lại; chủ đề không chọn sẵn.
- Trang Trình độ có một câu đúng với điều backend làm: "Syll đưa từ ở mức này trở lên trước, rồi mới đến từ dễ hơn." Việc bỏ nghĩa phụ dễ hơn mức của từ đã biết không ghi ra.
- Không có popover ⓘ trên Trang chủ. Lưu xong: toast "Từ mới sẽ gần mức B2 từ buổi sau".

### 3.6 Không gợi ý, không bằng chứng trên màn

- **Không có sheet gợi ý lên/xuống trình độ.** Không app từ vựng nào xem xét (mục 4.1) chủ động mời đổi trình độ; một lời mời lên khi người học chưa học hết mức hiện tại gây cảm giác bỏ lỡ từ.
- **Không có card bằng chứng** ("20 từ mới gần đây: 8 biết sẵn, 9 nhớ được, 3 học lại"): con số chung chung, người học không biết nó tốt hay xấu.
- Từ quá dễ được xử lý từng nghĩa bằng "Tôi biết nghĩa này" (3.7).
- Vẫn ghi số liệu (5.2) để có căn cứ nếu sau này cần gợi ý. Nếu làm, bằng chứng không được dựa riêng vào tỉ lệ "Tôi biết nghĩa này": tỉ lệ đó không được kiểm (bấm sau khi đã thấy nghĩa, bấm thì bỏ được 4 bài) và chỉ nói một chiều. Tín hiệu tin được hơn là kết quả lần ôn đầu.

### 3.7 "Tôi biết nghĩa này" (đã đổi trong app)

- Một nhãn cho cả từ mới và nghĩa mới: bấm chỉ ghi nhận **nghĩa trên thẻ**, các nghĩa khác của từ vẫn đến sau. "Tôi biết từ này" khiến người học tưởng đã xong cả từ.
- Giữ cách hiện tại: nghĩa được tính là đã học, **ôn lần đầu sau 7 ngày** (backend FRONTEND_FLOW §13.6). Ôn sai thì nghĩa về học lại theo lịch thường. Memrise, Drops, LingQ bỏ hẳn từ đã bấm "biết"; Chatterbug và Vocabulary.com vẫn hỏi lại.
- Cần nói ra cho người học biết nghĩa đó sẽ quay lại, ví dụ dòng giải thích nhóm "Biết sẵn" trên màn kết quả: "Bạn đã biết sẵn. Syll vẫn cho ôn lại để chắc chắn." (chưa làm).

### 3.8 Học lần lượt theo chủ đề (bộ theo chủ đề, flow E)

Ví dụ: người học IELTS chọn Environment, Technology, Education và muốn học hết Environment rồi mới sang Technology, rồi Education, và đổi được thứ tự này bất cứ lúc nào. Chỉ ở bộ theo chủ đề: bộ theo trình độ đã có "Ưu tiên chủ đề" (3.2).

- **Mặc định tắt:** từ mới lấy xen kẽ các chủ đề, từ thông dụng trước (planner không xét chủ đề, 5.1.5). Câu này luôn được nói ra ở hàng công tắc.
- **Công tắc "Học lần lượt"** trong sheet Trọng tâm, ngay dưới tiêu đề nhóm chủ đề (trên các chip, vì bộ 12–19 chủ đề đặt dưới chip sẽ bị đẩy khỏi màn). Chỉ hiện khi chọn từ hai chủ đề trở lên. Không có trong onboarding.
- **Bật:** chip chủ đề còn từ hiện số thứ tự; thêm hàng "Thứ tự học ›" đẩy sang trang **Thứ tự học** trong sheet:
  - Chỉ các chủ đề đã chọn còn từ, mỗi hàng có số, tên, "đã học / tổng" và tay nắm ≡; **kéo-thả** theo kiểu sắp xếp danh sách chuẩn của iOS. VoiceOver: thao tác "Đưa lên" / "Đưa xuống".
  - Chủ đề đầu có pill "Đang học" (ẩn trong lúc kéo). Đổi được lúc nào: có tác dụng từ buổi sau, chủ đề dở giữ tiến độ.
  - Chủ đề đã học hết ở nhóm "Đã học hết" phía dưới, không kéo được.
  - Lưu xong: toast "Từ buổi sau học Education trước". Chủ đề mới chọn thêm xuống cuối; bỏ chọn thì rời khỏi thứ tự.
- **Trang chủ:** card Đang học ghi "Đang học Environment & climate change · tiếp theo Technology & the internet", chủ đề xếp theo thứ tự học, có số.
- **Tự chuyển** sang chủ đề sau, không hỏi. Card Bài học hôm nay báo một dòng "Đã học hết Environment & climate change. Giờ sang Technology & the internet." đến khi bắt đầu buổi kế tiếp. Hết chủ đề cuối: trạng thái hết từ như hiện tại.
- Đã cân nhắc và bỏ: thêm một bước sắp xếp mỗi khi chọn nhiều chủ đề; chỉ chọn một chủ đề rồi gợi ý chủ đề tiếp theo; thứ tự = thứ tự bấm chọn chip.

## 4. Các hướng đã cân nhắc và bỏ

| Hướng | Vì sao bỏ |
|---|---|
| **Chủ đề là phạm vi phải chọn trong bộ theo trình độ** (hướng đầu của bản đề xuất: Everyday có 12 chủ đề chọn sẵn tất cả) | Chủ đề không đổi gì (chọn sẵn, planner không xét chủ đề) mà thêm một trục cạnh trình độ. Thay bằng chủ đề bên trong từng mức và "Ưu tiên chủ đề" tuỳ chọn (3.2). |
| **Pill mức trên thẻ học** (hướng đầu: góc phải hàng nhãn "Từ mới"; rồi chỉ ở bộ theo trình độ) | Việc của nó đã do tiến độ theo mức trên card Đang học và Chi tiết từ làm; tạo quy tắc phụ giữa hai loại bộ; ký hiệu không giúp học nghĩa và khó hiểu với người mới; thẻ dưới mức (ưu tiên chủ đề) đọc thành "từ quá dễ" (3.4). |
| **Bỏ hẳn chủ đề khỏi bộ theo trình độ** (bản sửa thứ nhất) | Quá cứng: người muốn từ du lịch ở A2 không làm được, và mất cách cho thấy độ rộng của từng mức. |
| **Lọc theo chủ đề trong bộ theo trình độ** (chỉ học từ của chủ đề đã chọn) | Mức × chủ đề rất nhỏ (A2 + Travel khoảng 100 từ): hết sau vài tuần, cần trạng thái hết từ và lời mời đổi chủ đề. Ưu tiên cho cùng kết quả mà không bao giờ cạn. |
| **Ẩn hàng trình độ ở bộ theo chủ đề nhưng vẫn dùng trình độ ngầm** (hướng đầu) | Giấu một thứ đang có tác dụng; hàng tự biến mất khi đổi bộ mà không ai giải thích (2.3). |
| **Giữ hàng trình độ ở mọi bộ** | Ở bộ theo chủ đề, người học nghĩ theo chủ đề, không theo level; hỏi trình độ là thêm một câu không có tác dụng gì với họ. |
| **Nhãn "Theo tình huống", "Theo lĩnh vực" cho TOEIC, Business** | Cùng một cách học với "Theo chủ đề"; ba nhãn khiến người học tưởng có ba cách hoạt động (§3.12). Tên chủ đề (Office, Finance) đã đủ nói. |
| **Bộ tên "CEFR"** | Người mới không biết CEFR. Tên bộ nói nó dùng để làm gì; nhãn "Theo trình độ · A1–C2" nói cách chia. |
| **Chỉ có bộ từ, đi theo lộ trình** (như phần lớn app từ vựng) | Mất chủ đề ở các bộ thi, thứ hợp với người học có mục đích cụ thể. |
| **Lộ trình theo mức cho mọi người:** học hết A2 rồi sang B1, xong mức thì tự sang mức sau | Biến app thành khoá học ("còn bao nhiêu từ để xong B1" thay cho "hôm nay học vài từ"). Phải đổi thứ tự từ ở backend thành mức trước, độ thông dụng sau: học từ B1 hiếm trước từ B2 rất thông dụng. |
| **Nhớ chắc 80% từ của mức thì mời lên** | Người học chỉ học một phần nhỏ A2 đã bị mời lên B1, trong khi họ thấy chưa xong A2. |
| **Kiểm tra nhanh để tìm từ hổng ở mức thấp** | Số từ hổng có thể lên hàng nghìn (A1 + A2 khoảng 1.700 từ, gần 90 phút). Lấy mẫu chỉ cho ra ước tính, không chỉ ra từ nào. |
| **Bài kiểm tra để "lên trình độ"** | App không đo được trình độ CEFR thật (bốn kỹ năng). |
| **Sheet gợi ý lên/xuống trên Trang chủ** | Mời lên khi chưa học hết mức hiện tại gây cảm giác bỏ lỡ từ. Bằng chứng "Tôi biết nghĩa này" không được kiểm và chỉ nói một chiều. |
| **App tự chỉnh mốc ngầm** (kiểu Lingvist, Vocabulary.com) | Người học không biết vì sao từ đổi (ngược §3.12); cần một mô hình ước lượng ở backend. Nếu số liệu cho thấy nhiều người chọn sai mức, có thể xét bản lai: mốc tự chỉnh theo "Tôi biết nghĩa này", nói rõ và tắt được. |

### 4.1 Các app khác xử lý trình độ ra sao (tra 09/12/2026)

| App | Cách làm |
|---|---|
| MochiVocab | Không có thiết lập trình độ. Trình độ nằm trong tên khoá: "1000 từ vựng cơ bản", IELTS cơ bản (hướng 6.5), IELTS nâng cao (hướng 7.5), New TOEIC. Người mới và người nâng cao chọn khoá khác nhau. |
| Vocabulary – Learn words daily (Monkey Taps) | Onboarding hỏi mức (Beginner / Intermediate / Advanced) và nhóm chủ đề yêu thích, rồi một luồng từ chung. |
| Duolingo | Lộ trình cố định. Bài xếp chỗ lúc đầu; người học tự "nhảy" tới phần sau qua bài kiểm tra. CEFR chỉ hiện ở cấp khoá, không hiện mức từng từ. Không gợi ý đổi. |
| Memrise | Thứ tự cố định; tự bỏ qua cấp. "I already know this" trên thẻ: từ không bao giờ ra ôn nữa. |
| Lingvist | Kiểm ~50 từ lúc đầu, đoán ~2.000 từ khác; tự giữ độ khó vừa sức. Người học không thấy trình độ. |
| Vocabulary.com | Chọn từ theo kết quả trả lời (IRT), không theo trình độ. Từ đã thuộc vẫn thỉnh thoảng hỏi lại. |
| WordUp | Kiểm tra vốn từ lúc vào, gợi ý từ theo vốn từ; người học bấm "biết / cần học" từng từ. |
| Drops | Học theo chủ đề; vuốt lên "biết" thì từ không hiện lại. |
| Chatterbug | Hai nút: xoá hẳn, hoặc "biết" (vẫn ôn, thưa hơn). |

Rút ra: không app nào có chế độ "chỉ học đúng một mức" bên trong luồng từ hằng ngày. Người nâng cao được phục vụ bằng luồng từ khó lên theo mức đã chọn, hoặc bằng một bộ khó hơn. Người cốt lõi chỉ trả lời nhiều nhất một câu.

### 4.2 Hoãn: chế độ "Đúng mức tôi chọn"

Thiết kế trước (sáng 09/12/2026), giữ lại để làm nếu cần: ở bộ theo trình độ, thiết lập "Từ mới" có hai chế độ, "Gần trình độ" (mặc định) và "Đúng mức tôi chọn" (chỉ học nghĩa của một mức A1–C2; tiến độ theo mức; học hết thì gợi ý mức tiếp theo ở card Bài học hôm nay: "Học tiếp mức C1", "Ôn N từ"; nghĩa chưa có mức không vào chế độ này; không có trong onboarding; gói miễn phí dùng được). Bản vẽ cũ: flow D–E của bản HTML trước, trong lịch sử git.

Hoãn vì: chưa app nào làm (4.1); kéo theo trang chọn, tiến độ theo mức, gợi ý mức, trạng thái hết mức phải vẽ và giải thích; người nâng cao đã có hai cách (chọn mức cao hơn, chọn bộ theo chủ đề). Chỉ làm khi số liệu ở 5.2 cho thấy nhiều người cần.

## 5. Câu hỏi mở

### 5.1 Phạm vi (đối chiếu backend develop `7602bd4`)
1. **Đếm theo từ:** chữ trên màn là "từ" (Word), nên số phải đếm Word khác nhau. Catalog hiện chỉ có `totalMeanings` (đếm nghĩa): backend thêm `totalWords` cho mỗi chủ đề, mỗi mức và mỗi bộ.
2. **Dòng tổng khi chọn một phần chủ đề** (bộ theo chủ đề): một từ có thể thuộc nhiều chủ đề, nên cộng số trên chip có thể lớn hơn thực tế. Hỏi backend tỉ lệ trùng thực tế trước: gần như không trùng thì cộng số trên chip; trùng nhiều thì thêm route đếm số từ của một tập chủ đề. Chọn tất cả thì dùng tổng của bộ. Không hiện số "khoảng".
3. **Người dùng cũ:** không có (app chưa ra mắt), không cần chuyển đổi hay thông báo.
4. **Paywall:** vẫn đủ mạnh (số từ mới, khoá bộ từ, chấm phát âm, quảng cáo). Dòng so sánh "chủ đề" đổi thành "Bộ từ: 1 / tất cả".
5. **Thứ tự giữa các chủ đề** (bộ theo chủ đề): planner không xét chủ đề, nên mặc định từ mới đến xen kẽ các chủ đề. Cần backend xác nhận `curated_rank` là thứ hạng chung. Muốn học lần lượt thì bật "Học lần lượt" (3.8).
6. **Card Đang học** (bộ theo chủ đề): ba chủ đề hiện trước là ba chủ đề vừa có từ mới gần nhất; người học mới thì theo thứ tự backend.

**Backend chưa làm** (develop `7602bd4`): vẫn giới hạn gói miễn phí `FREE_MAX_TOPICS` = 5 (`403 FREE_TOPIC_LIMIT`); catalog công khai (onboarding, trước khi đăng ký) không có số từ nào.

### 5.2 Số liệu cần ghi
1. Backend ghi lại theo từng trình độ (bộ theo trình độ): tỉ lệ "Tôi biết nghĩa này", tỉ lệ nghĩa "biết sẵn" nhớ đúng ở lần ôn đầu (đo mức khai quá), tỉ lệ học lại ở lần ôn đầu của nghĩa học bình thường.
2. Chỉ xét gợi ý đổi trình độ nếu số liệu cho thấy nhiều người học chọn sai mức và không tự đổi.
3. Chỉ xét chế độ "Đúng mức tôi chọn" (4.2) nếu nhiều người ở mức cao (B2 trở lên) bấm "Tôi biết nghĩa này" liên tục hoặc đổi trình độ lên xuống nhiều lần.
4. Nếu tỉ lệ khai quá cao: xét bật lại known check thật (hỏi trước khi hiện thẻ, rồi gõ từ, FRONTEND_FLOW §13.6).

### 5.3 Dữ liệu
1. Mọi nghĩa dùng chung đã có mức CEFR chưa? Nghĩa thiếu mức thì không có pill (không hiện "?"). Ở bộ theo trình độ, nghĩa thiếu mức vẫn được học (thứ tự không lọc theo mức) nhưng không thuộc hàng mức nào trên card Đang học: tổng các hàng nhỏ hơn tổng của bộ. Nếu số này đáng kể, thêm hàng "Chưa có mức" cuối danh sách khi mở rộng.
2. Khoảng mức của bộ ("A1–C2") lấy từ mức thấp nhất đến cao nhất có ít nhất một tỉ lệ đáng kể nghĩa (ngưỡng do backend đặt), để vài nghĩa lẻ không kéo khoảng ra.
3. **Ưu tiên chủ đề lấy cả từ dễ hơn mức?** Theo quy tắc ở 3.2, chủ đề ưu tiên đưa cả từ dưới mức (sau từ từ mức trở lên) lên trước mọi từ khác. Nếu người học thấy từ quá dễ đến sớm, giới hạn ưu tiên ở từ từ mức của người học trở lên. Quyết sau khi có số liệu "Tôi biết nghĩa này" ở chủ đề ưu tiên.
4. **Chủ đề chính của mỗi mức** trên trang chọn mức: backend tính độ đặc trưng (phần của chủ đề ở mức đó so với các mức khác) và trả sẵn ba chủ đề cùng số chủ đề còn lại. Cần xem dữ liệu thật: nếu ba chủ đề của các mức kề nhau vẫn gần giống nhau, dòng này không giúp chọn mức và nên quay về câu mô tả việc làm được (`LevelList` hiện tại).
5. Bộ theo chủ đề có khoảng mức rộng (IELTS từ B1 đến C2): nếu cần phục vụ cả người mới lẫn người nâng cao, tách thành hai bộ có tên rõ ("IELTS nền tảng", "IELTS nâng cao") như MochiVocab, không thêm thiết lập trình độ vào bộ.
6. Tên "Everyday" có đủ rõ với người mới không, hay đổi thành tên nói mục đích ("Tiếng Anh thông dụng")? Tên là dữ liệu của backend; nhãn "Theo trình độ" đã nói cách chia.

## 6. Ảnh hưởng nếu chốt

**Backend (vocab-backend)**
- Catalog (cả bản công khai cho onboarding) trả cho mỗi bộ: `organizedBy: "level" | "topic"`, `totalWords`, và với bộ theo trình độ: khoảng mức (`levelRange`) và số từ, số đã học theo mức. Với bộ theo chủ đề: `totalWords` của mỗi chủ đề.
- Bộ theo trình độ: scope là cả bộ (không có `topicIds`). Chủ đề vẫn là nhãn của từ (`sourceTopics`, Hành trình học). Catalog (hoặc learn-home) trả số từ và số đã học theo từng cặp mức × chủ đề, và ba chủ đề đặc trưng nhất của mỗi mức (kèm số chủ đề còn lại) cho trang chọn mức.
- Ưu tiên chủ đề: scope lưu `priorityTopicIds` (bộ theo trình độ). Planner đưa từ mới của các chủ đề đó lên trước, giữ thứ tự thường bên trong; không lọc. Learn-home báo khi một chủ đề ưu tiên vừa học hết.
- Bộ theo chủ đề: planner **bỏ qua trình độ** (không xếp theo độ gần trình độ, không loại nghĩa mở rộng dưới mức, mẫu số "thành thạo" không xét mức). Plan và `PUT /me/scope` không cần trình độ; onboarding gửi trình độ chỉ khi bộ theo trình độ.
- Chi tiết từ gửi mức CEFR của từng nghĩa (plan không cần gửi mức: thẻ học không hiện).
- Học lần lượt (bộ theo chủ đề): scope lưu thứ tự chủ đề và cờ, ví dụ `scope: { topicIds: [...] (có thứ tự), sequential: true }`. Khi bật, planner chỉ lấy từ mới từ chủ đề đầu tiên còn từ. Learn-home trả chủ đề đang học và chủ đề tiếp theo.
- Ghi số liệu ở 5.2 (không có trường bằng chứng trả về app).
- Bỏ `FREE_TOPIC_LIMIT`.

**App (iOS, Android theo sau)**
- Onboarding: thứ tự Bộ từ → Trình độ (bộ theo trình độ) hoặc Chủ đề (bộ theo chủ đề) → Lịch học; thanh bước còn 3 đoạn. `PendingOnboarding` mang trình độ hoặc chủ đề tuỳ `organizedBy`. Màn Bộ từ có nhãn và số; màn Sẵn sàng theo loại bộ.
- Bỏ phần giới hạn chủ đề (danh sách ở 2.1).
- Card Đang học: bộ theo trình độ có dòng "Trình độ từ vựng B1" và tiến độ theo mức, mở một mức thì thấy chủ đề của nó, sheet chủ đề của mức; bộ theo chủ đề giữ hàng chủ đề.
- Sheet Trọng tâm: dòng nhãn dưới chip bộ từ; bộ theo trình độ có hàng Trình độ (đẩy sang trang Trình độ: nội dung `EditLevelView` + câu giải thích) và "Ưu tiên chủ đề"; bộ theo chủ đề có chip chủ đề và "Học lần lượt"; trường hợp chưa có trình độ.
- Trang chọn mức (onboarding, Trọng tâm, Hồ sơ, kết quả bài kiểm tra): mỗi mức có vài chủ đề chính và "và N chủ đề khác", thay cho câu mô tả hiện tại.
- Chi tiết từ: pill mức ở mọi bộ. Thẻ học không có pill mức.
- Hồ sơ: hàng "Trình độ từ vựng" chỉ ở bộ theo trình độ.
- Màn kết quả bài kiểm tra: câu "Từ mới sẽ bắt đầu gần mức …". Màn kết quả buổi học: dòng giải thích nhóm "Biết sẵn".
- Học lần lượt: công tắc, trang Thứ tự học (kéo-thả kiểu iOS, thao tác VoiceOver), card Đang học và card Bài học hôm nay (3.8).
- Đã làm: nút "Tôi biết nghĩa này" cho mọi thẻ học.
- Chuỗi mới cho đủ 11 ngôn ngữ, có dạng số nhiều.

**Tài liệu:** `ui-mockup.html` (0b.3–0b.7, 1.1, 1.10, 3.x, Luồng 4b, Trọng tâm, Trình độ, paywall lý do "topics"), `DESIGN_SYSTEM.md` (5.4, 5.9, 6.4, 7), CLAUDE.md (Premium and the free plan), backend FRONTEND_FLOW.
