# Syll: App Concept

> **Learn words. Enjoy the process. Remember for longer.**

**Hướng mở rộng đã chốt:** _Vocabulary Learning for Different Needs._

**Nguyên tắc:** Mở rộng **nội dung từ vựng** theo nhu cầu người học, **không mở rộng phạm vi sản phẩm** thành ứng dụng luyện thi hay dạy tiếng Anh toàn diện.

Tài liệu này là concept sản phẩm. Phần 14 đối chiếu concept với những gì app và backend đang làm. Tính năng cụ thể xem [02_FRONTEND.md](02_FRONTEND.md), backend xem [03_BACKEND.md](03_BACKEND.md).

---

## 1. Tổng quan

**Syll** là ứng dụng học và ghi nhớ từ vựng tiếng Anh qua các **gamified micro-lessons**: ngắn, tương tác mượt, phản hồi tức thì, có hệ thống ôn tập giúp nhớ lâu.

Người dùng **chọn Collection trước**. Collection chia theo trình độ (như Everyday) thì chỉ cần cho biết **trình độ từ vựng** của mình; Collection chia theo chủ đề (IELTS, TOEIC, Business) thì **chọn một hoặc nhiều Topic** cần học. Sau đó chọn nhịp học. App quyết định **cách giới thiệu, luyện tập và ôn lại** để việc học vừa hiệu quả vừa thú vị.

**Định vị:** _Vocabulary-first app_, **Vocabulary Learning for Different Needs**. Cùng một trải nghiệm học từ vựng cốt lõi, người dùng chọn **Collection** theo nhu cầu (Everyday, Business, IELTS Vocabulary, TOEIC Vocabulary...), rồi chọn trình độ hoặc **Topic** bên trong (Health, Travel, Meetings, Environment...) tùy cách Collection đó được chia.

Syll **không phải** ứng dụng dạy ngoại ngữ toàn diện, luyện đề hay luyện thi chuyên sâu. Với người học IELTS/TOEIC, Syll chỉ giải quyết **một phần nhu cầu: học và ghi nhớ từ vựng liên quan**, không hứa hẹn điểm số hay lộ trình nâng band/score.

Syll đứng trong nhóm app học từ vựng, lấy Duolingo và Brilliant làm chuẩn cảm hứng về UX (nguyên tắc, không sao chép). Điều Syll muốn kiểm chứng là **trải nghiệm luyện từ vừa thú vị vừa giúp nhớ lâu**, không phải số lượng exam track.

**Mascot:** Syllie, một nhân vật Rive đi cùng người học: suy nghĩ khi họ đang trả lời, vui khi đúng, "oops" khi sai, ngủ gật trên Home khi không ai chạm vào. Syllie là lớp cảm xúc, không bao giờ thay đổi kết quả học.

## 2. Đối tượng

- **Ban đầu:** Gen Z đã biết tiếng Anh, muốn mở rộng vốn từ phục vụ học tập, công việc hoặc nhu cầu cá nhân; gồm cả người muốn bổ sung từ vựng IELTS/TOEIC nhưng **không tìm một ứng dụng luyện thi đầy đủ**.
- **Mở rộng:** Người mới bắt đầu vẫn học được nhờ nội dung theo trình độ, nghĩa tiếng Việt và mức gợi ý phù hợp; về sau có thể phục vụ các nhóm từ chuyên ngành.
- **Ngữ cảnh sử dụng:** Ăn sáng, nghỉ trưa, giải lao ngắn; phải đủ nhẹ để dùng sau một ngày học/làm việc mệt mỏi.
- **Không phải đối tượng chính:** Người muốn luyện full test, được chấm Writing/Speaking, học chiến thuật làm bài, có lộ trình bảo đảm điểm thi, hoặc thay thế khóa học IELTS/TOEIC.

## 3. Phạm vi nội dung và Information Architecture

### 3.1. Một core experience, nhiều Collection

**Collection** là lớp nội dung cao nhất mà người dùng **chọn trước**. Mỗi Collection là một tập từ được biên soạn cho một nhu cầu học cụ thể, không đơn thuần là một tag hay mức độ khó.

| Collection (ví dụ)                         | Loại từ vựng đặc trưng                  | Không đồng nghĩa với                   |
| ------------------------------------------ | --------------------------------------- | -------------------------------------- |
| **Everyday English**                       | Từ/cụm từ thông dụng trong đời sống     | Khóa giao tiếp toàn diện               |
| **Business Vocabulary**                    | Từ/cụm từ trong môi trường công việc    | Khóa Business English tổng quát        |
| **IELTS Vocabulary**                       | Từ/cụm từ hữu ích trong ngữ cảnh IELTS  | IELTS Preparation, luyện đề, nâng band |
| **TOEIC Vocabulary**                       | Từ/cụm từ hữu ích trong ngữ cảnh TOEIC  | TOEIC Preparation, luyện đề, nâng điểm |
| **Academic Vocabulary** _(có thể mở rộng)_ | Từ học thuật và cách dùng trong học tập | Dạy viết học thuật toàn diện           |
| **My Vocabulary / Custom**                 | Từ do người dùng tự thêm                | Lộ trình do app áp đặt                 |

IELTS/TOEIC không nhất thiết chỉ gồm từ _khó hơn_: khác biệt nằm ở **tính hữu ích, ngữ cảnh và tiêu chí biên soạn**. Chọn Collection **chỉ thay đổi nội dung**, không kích hoạt learning mode, cơ chế practice, thuật toán ôn tập hay bộ tính năng luyện thi riêng.

**Mỗi Collection chỉ có một cách chia** (chốt 09/12/2026, chi tiết ở `docs/scope-and-level-proposal.md`), ghi rõ ngay trên dòng của Collection: **"Theo trình độ"** (ví dụ Everyday, dành cho cả người mới) hoặc **"Theo chủ đề"** (IELTS, TOEIC, Business, cho người đã biết mình cần chủ đề nào). Chỉ có hai nhãn này, để người học không nghĩ app có nhiều cách hoạt động. Mỗi dòng còn có số từ, và khoảng mức (A1–C2) hoặc số chủ đề.

### 3.2. Hệ phân cấp: Collection → Trình độ hoặc Topic → Vocabulary

1. **Collection: học loại từ nào?** Chọn **một Collection** để bắt đầu.
2. **Phạm vi trong Collection**, tùy cách chia:
   - **Collection theo trình độ:** học **cả Collection**. Người học chỉ chọn **trình độ từ vựng** (A1–C2, có bài kiểm tra tùy chọn). Từ ở mức đó trở lên đến trước, gần mức nhất trước, rồi mới đến từ dễ hơn; không từ mới nào bị loại. Topic nằm **bên trong từng mức**: để xem, và để **ưu tiên** nếu muốn ("Ưu tiên chủ đề": tùy chọn, tắt mặc định; từ của chủ đề đã chọn đến trước rồi đến các từ khác, ưu tiên chứ không lọc nên không bao giờ hết từ).
   - **Collection theo chủ đề:** chọn **một hoặc nhiều Topic**, không chọn sẵn, không có trình độ (trình độ không có tác dụng ở loại này, cả ở backend). Mặc định từ mới đến xen kẽ các Topic; bật **"Học lần lượt"** thì học hết Topic này mới sang Topic sau, theo thứ tự người học tự sắp, tự chuyển không hỏi.
3. **Vocabulary: học từ nào?** App lấy tập từ **đã biên soạn cho Collection** (cả Collection, hoặc hợp các Topic đã chọn), đưa vào các run ngắn.
4. **Core Engine: học như thế nào?** Mọi tổ hợp dùng chung **Learn → Interact → Recall → Review** và spaced repetition.

```text
Choose Collection (chọn 1)
    ↓
Theo trình độ: chọn trình độ   |   Theo chủ đề: chọn Topics (≥1)
(ưu tiên chủ đề: tùy chọn)     |   (học lần lượt: tùy chọn)
    ↓
Curated Vocabulary Pool (cả Collection, hoặc hợp các Topic đã chọn, bỏ trùng)
    ↓
Shared Gamified Learning Engine
    ↓
Mastery & Spaced Repetition
```

**Cùng tên Topic nhưng khác Collection ≠ cùng bộ từ.** Ví dụ minh họa (chưa phải danh sách đã kiểm chứng):

| Tổ hợp                    | Ví dụ từ/cụm từ                               |
| ------------------------- | --------------------------------------------- |
| Everyday → Health         | headache, symptom, appointment                |
| IELTS Vocabulary → Health | sedentary, prevalence, well-being             |
| TOEIC Vocabulary → Health | sick leave, insurance coverage, reimbursement |
| Business → Finance        | budget allocation, revenue, cash flow         |

Topic mang tính ngữ nghĩa có thể tái sử dụng giữa các Collection, nhưng **danh sách từ được curated riêng**. Một từ vẫn có thể nằm trong nhiều tổ hợp nếu phù hợp.

### 3.3. Quy tắc nội dung và dữ liệu

- **Collection:** có id, tên, mô tả nhu cầu, trạng thái hiển thị, danh sách Topic khả dụng.
- **Topic:** id/slug nhất quán (`health`, `travel`); có thể xuất hiện trong nhiều Collection. Tên Topic không tự quyết định bộ từ.
- **Membership Collection–Topic–Meaning:** quan hệ biên soạn, là **nguồn xác định từ nào thuộc bộ nào**, không phải bộ lọc tự động theo tag. Có thể lưu thứ tự ưu tiên và ví dụ phù hợp.
- **Vocabulary entry:** dữ liệu dùng chung cho từ/cụm từ: loại từ, nghĩa, phát âm, ví dụ, collocation. Cùng mặt chữ nhiều nghĩa thì tách ở cấp **meaning/sense**, không gộp.
- **Tags/metadata:** IELTS, TOEIC, CEFR, chủ đề... hỗ trợ lọc và biên tập, **không thay thế** quan hệ curated.
- **Trình độ:** mức CEFR là của **nghĩa**, không phải của từ. Người học chỉ thấy nó ở Chi tiết từ (mọi Collection), không có trên thẻ học; trên màn luôn gọi là "Trình độ từ vựng", không dùng chữ "CEFR", không bao giờ viết "Bạn đạt B1". Ở Collection theo trình độ, mỗi từ thuộc một mức để tiến độ theo mức cộng lại đúng.
- **Mastery:** theo dõi trên **từ + nghĩa đã học**, dùng lại ở mọi Collection/Topic khi cùng nghĩa. Nghĩa khác thì không tự đánh dấu đã thành thạo.
- **Deduplication:** một từ thuộc nhiều Topic đã chọn không hiện lặp trong cùng run; không tạo nhiều lịch ôn cho cùng một nghĩa.
- **Context:** ví dụ có thể chọn theo Collection/Topic; mechanics và quy trình học không đổi.

### 3.4. Ranh giới sản phẩm

**Syll làm:** cho người dùng chọn Collection và trình độ hoặc Topic, giới thiệu từ/nghĩa/cách dùng, luyện nhận diện và truy xuất, ôn theo khả năng ghi nhớ, theo dõi tiến trình từ vựng, cho tự thêm từ mình gặp.

**Syll không làm:** full IELTS/TOEIC mock test, chấm Writing/Speaking, dạy chiến thuật làm bài, huấn luyện đủ bốn kỹ năng như một khóa học, dự đoán hoặc cam kết band/score.

**Quy tắc thêm Collection:** chỉ thêm khi có **bộ từ đặc thù, đủ chất lượng và có Topic hữu ích**; không xây tính năng học riêng cho Collection đó. Không dùng nhãn _IELTS Preparation_ hay _TOEIC 900 Roadmap_.

## 4. Giá trị cốt lõi

1. **Engaging practice:** luyện nhớ từ phải thú vị, không như làm bài tập.
2. **Long-term retention:** đo khả năng thực sự nhớ và dùng từ sau nhiều ngày, không chỉ số từ đã xem.
3. **User control:** chọn Collection, trình độ hoặc Topic, số từ mỗi lượt và nhịp học; đổi được về sau.
4. **Low-friction learning:** bài 2–5 phút, không hướng dẫn dài, không bắt đoán từ chưa học.
5. **Scalable content:** tái sử dụng interaction engine, typography, motion, âm thanh và dữ liệu trên mọi nhóm nội dung; **không làm asset riêng cho từng từ hay mode riêng cho từng kỳ thi**.

## 5. Core learning loop

**Choose → Learn → Interact → Recall → Return**

- **Choose:** Collection → trình độ (Collection theo trình độ) hoặc một/nhiều Topic (Collection theo chủ đề) → nhịp học. Chọn IELTS/TOEIC không bật hệ học khác.
- **Learn:** giới thiệu ngắn từ, nghĩa, cách dùng, ví dụ; cung cấp dữ kiện trước khi đòi tương tác.
- **Interact:** luyện qua thao tác trực quan, có mục tiêu, motion mượt, feedback tức thì.
- **Recall:** gợi ý giảm dần; người học tự nhớ lại từ, không chỉ nhận diện đáp án.
- **Return:** active recall và spaced repetition đưa từ trở lại theo kết quả; có thể đổi ngữ cảnh để kiểm tra khả năng vận dụng.

**Cấu trúc micro-lesson:** một lượt **3–5 từ mới, khoảng 2–5 phút**: tiếp nhận nhanh → luyện có hướng dẫn → thử thách nhớ lại → phản hồi và kết thúc. Thời lượng là giả thuyết cần thử nghiệm.

**Các phần của buổi học:** bài học hằng ngày chia thành tối đa ba phần, **Ôn tập → Từ mới → Nghĩa mới** (nghĩa khác của từ đã biết, học theo lượt riêng sau từ mới). Trước mỗi phần có một màn mở đầu ngắn, cùng một khung: câu báo phần trước đã xong, tên phần, một câu giải thích, các từ sắp gặp (chưa hiện nghĩa) và một nút "Bắt đầu". Người học luôn biết mình đang ở đâu trong buổi.

## 6. Gamified Practice

**Product bet:** người dùng mở app vì _muốn chơi thêm một lượt_, và sau mỗi lượt họ thực sự nhớ thêm từ. Đây là trải nghiệm trung tâm, **không phải danh sách câu hỏi có thêm XP**.

### 6.1. Core practice loop

**Enter → Act → Instant Feedback → Build Momentum → Recall → Micro-victory → Next Run**

1. **Enter (0–2 s):** vào thử thách ngay, không đọc hướng dẫn; thao tác được dạy qua lần dùng đầu.
2. **Act (vài giây/lượt):** chạm, kéo, sắp xếp, sửa hoặc tái tạo từ/nghĩa. Mỗi lượt có mục tiêu rõ.
3. **Instant Feedback:** đúng/sai và lý do _ngay trên đối tượng vừa thao tác_; không chuyển sang trang giải thích.
4. **Build Momentum:** chuỗi lượt ngắn, nhịp tăng dần; xen từ mới với từ cũ đến hạn ôn.
5. **Recall:** bỏ word bank, giảm gợi ý ở lượt sau; tự khôi phục từ từ trí nhớ ít nhất một lần.
6. **Micro-victory:** kết thúc trong 2–5 phút với cảm giác trọn vẹn; chơi tiếp hoặc dừng thoải mái.

### 6.2. Practice mechanic

Concept ban đầu đề xuất bốn hướng để prototype:

| Mechanic                 | Trải nghiệm                                                   | Learning goal                      | Rủi ro                            |
| ------------------------ | ------------------------------------------------------------- | ---------------------------------- | --------------------------------- |
| **Word Stack / Build**   | Mảnh từ/nghĩa snap vào nhau thành cấu trúc có nghĩa           | Liên kết word–meaning, collocation | Chỉ là kéo thả ghép đáp án        |
| **Word Reveal**          | Gợi ý mở dần theo hành động                                   | Retrieval với hỗ trợ thích nghi    | Thành đoán mò nếu chưa học        |
| **Word Orbit / Connect** | Từ, sắc thái, collocation thành nút; người dùng nối mạng lưới | Phân biệt, tổ chức kiến thức       | Kết nối mơ hồ                     |
| **Memory Rush**          | Thử thách nhớ nhanh, có combo; có chế độ không tính giờ       | Recall lặp lại, trôi chảy          | Đua tốc độ khiến đoán thay vì nhớ |

Bản đang chạy dùng **bảy template bài tập** dùng chung cho mọi Collection (chi tiết ở [02_FRONTEND.md §5](02_FRONTEND.md)):

| Template     | Thao tác                               | Giá trị bằng chứng nhớ (khi làm đúng, không trợ giúp) |
| ------------ | -------------------------------------- | ----------------------------------------------------- |
| Typing       | Gõ từ từ nghĩa, hoặc chép chính tả     | Cao nhất: tự nhớ và tự viết ra (`recall_produce`)     |
| Fly Reorder  | Xếp các chữ cái bay thành từ           | Tự nhớ có hỗ trợ (`recall_assembled`)                 |
| Cloze Select | Chọn từ điền vào chỗ trống trong câu   | Nhận ra trong ngữ cảnh (`recognize_context`)          |
| Select       | Chọn nghĩa / chọn từ, có biến thể nghe | Nhận ra (`recognize`)                                 |
| Match        | Nối cặp từ – nghĩa                     | Nhận ra (`recognize`)                                 |
| Surgery      | Sửa lỗi chính tả trong từ              | Luyện, không phải bằng chứng nhớ                      |
| Recording    | Đọc to và được chấm phát âm            | Chỉ là luyện nói, không đổi lịch ôn (xem §10)         |

**Nguyên tắc chọn mechanic:** bỏ XP, animation và phần thưởng đi mà thao tác vẫn hấp dẫn và có tác dụng học. Đây là hướng thử nghiệm, **không tuyên bố đã phát minh gameplay khác biệt**.

### 6.3. Animation, motion và feedback

- **Direct manipulation:** đối tượng phản ứng ngay khi chạm/kéo.
- **Micro-animation:** scale, snap, morph, chuyển trạng thái ngắn. Không dùng animation dài chặn luồng học.
- **Positive feedback:** đúng → xác nhận tức thì, âm thanh/haptic nhẹ, Syllie vui.
- **Error recovery:** sai → giải thích ngắn tại chỗ, cho thử lại; không trừng phạt nặng vì lỗi học.
- **Flow transitions:** lượt này nối tự nhiên sang lượt sau; tăng thử thách, không tăng độ phức tạp UI.
- **Accessibility:** tắt được âm thanh hiệu ứng (công tắc riêng trong Settings; âm đọc từ vẫn luôn phát) và chuyển động (app có Reduce Motion riêng ngoài cài đặt hệ thống), không chỉ dựa vào màu, luôn có thao tác chạm thay cho kéo phức tạp.
- **Minh họa:** các khoảnh khắc trống, xong, lỗi và màn mở đầu của từng phần có hình minh họa cùng một phong cách; Syllie chỉ xuất hiện khi chào, phản ứng với người học hoặc chờ, không được thêm vào chỉ để lấp chỗ trống.

### 6.4. Gamification nên và không nên

- **Nên:** combo dựa trên recall thật, tiến trình nhìn thấy được (Learning Journey, Tier, bộ tranh ghép), phần thưởng kiếm bằng việc học (lượt Puzzle Challenge mở theo ngày có học), micro-victory, thử thách hoàn thành nhanh, lựa chọn chơi thêm, độ khó tự điều chỉnh.
- **Không nên:** XP thay cho kết quả học; timer bắt buộc gây căng thẳng; daily chore hay notification ép ôn; game độc lập không cần biết từ; lặp cùng một multiple-choice trong vỏ khác.
- **Nguyên tắc:** người mới vẫn thao tác được. Từ chưa biết phải được _giới thiệu nghĩa và cách dùng_ trước khi bị hỏi lại.

### 6.5. Kiểm chứng practice là gameplay hay bài tập

Đo riêng **mức muốn chơi tiếp** ngay sau một lượt, số lượt người dùng tự mở thêm (không thưởng), mức vui và mức mệt. Song song đo **unaided recall** ngay sau học và sau 7 ngày, so với flashcard cùng thời lượng/lịch ôn. Vui hơn nhưng nhớ kém hơn, hoặc nhớ tốt mà không ai muốn chơi tiếp, đều là chưa đạt.

**Tiêu chuẩn thiết kế:** _Practice should feel like play, but be measured like learning._

## 7. Learning effectiveness: nguyên tắc bắt buộc

- Mục tiêu: hiệu quả ghi nhớ **ít nhất ngang flashcard ở cùng thời lượng và lịch ôn**, phải kiểm chứng bằng thử nghiệm.
- Không bắt người mới đoán khi chưa có dữ kiện; hỗ trợ theo trình độ.
- Phân biệt **nhận ra từ**, **tự nhớ lại từ** và **dùng đúng trong ngữ cảnh**. Backend lên lịch ôn bằng FSRS và cân bằng chứng theo loại bài: gõ từ nặng nhất, chọn đáp án nhẹ nhất (bảng ở §6.2). Sai thì tính là quên; đúng nhờ gợi ý, thử lại, hoặc đáp án vừa xuất hiện ngay trước đó (primed) thì chỉ tính là "nhớ khó khăn".
- Kết nối cá nhân giúp học dễ hơn **khi thực sự phù hợp**, nhưng không phải điều kiện để học từ xa lạ.
- Spaced repetition đưa cả từ ít gặp ngoài đời quay lại đúng lúc; gặp lại thụ động không được coi là bằng chứng nhớ lâu.
- Khi ôn hằng ngày, từ **đã vững** (độ ổn định FSRS từ 21 ngày) được hỏi chủ yếu bằng bài **tự nhớ** (khoảng 3/4), vì chọn đúng đáp án gần như không chứng minh thêm điều gì; từ còn yếu vẫn hỏi nhận diện nhiều hơn, vì hỏi tự nhớ quá sớm thì sai nhiều.
- "Tôi biết nghĩa này" không phải là bỏ hẳn: nghĩa được tính là đã học và **ôn lần đầu sau 7 ngày**; ôn sai thì quay về học lại theo lịch thường.
- Trình độ (chỉ ở Collection theo trình độ) **sắp thứ tự** từ mới, không lọc từ mới; nó chỉ bỏ các nghĩa mở rộng dễ hơn mức (nghĩa khác của từ đã biết), trừ khi nghĩa đó thuộc phạm vi đang học hoặc lộ trình riêng.
- Tiến bộ từ vựng **không** được diễn giải thành dự đoán điểm IELTS/TOEIC.

## 8. Onboarding: Collection trước, tài khoản sau cùng

### 8.1. Flow

**Welcome → Choose Collection → Level _hoặc_ Topics → Routine → Ready → Account → First Learning Run → Micro-victory → Home**

| Bước                   | Người dùng làm gì                                                                      | Yêu cầu UX                                                                                                             |
| ---------------------- | -------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| **Welcome**            | Hiểu nhanh app giúp học và nhớ từ                                                      | Một màn ngắn; không tour, không giải thích SRS. Có lối "Đã có tài khoản? Đăng nhập"                                     |
| **Choose Collection**  | Chọn **1 Collection**                                                                  | Mỗi dòng: tên, mô tả dành cho ai, nhãn "Theo trình độ" / "Theo chủ đề" kèm số từ. Collection theo trình độ được chọn sẵn |
| **Level** (theo trình độ) | Chọn trình độ từ vựng A1–C2, hoặc làm bài kiểm tra ngắn (tùy chọn)                   | Câu "Syll đưa từ ở mức này trở lên trước, rồi mới đến từ dễ hơn"; mỗi mức có tên và vài chủ đề chính                    |
| **Topics** (theo chủ đề) | Chọn **≥1 Topic**                                                                    | Không chọn sẵn; số từ trên mỗi chip và tổng số từ; không hỏi trình độ                                                  |
| **Routine**            | Chọn nhịp học, ngày học, nhắc học, luyện nói trong Daily                               | Có mặc định, đổi được sau                                                                                              |
| **Ready**              | Xem tóm tắt kế hoạch học                                                               | Trình độ hoặc Topic, Collection, số từ để học                                                                          |
| **Account**            | Tạo tài khoản (email, Apple, Google) để bắt đầu bài đầu tiên                            | Chỉ hỏi sau khi người học đã thấy kế hoạch của mình                                                                    |
| **First Learning Run** | Học bài đầu tiên ngay sau khi có tài khoản                                             | Cùng core mechanics; hướng dẫn thao tác ngay trong run                                                                 |
| **Micro-victory**      | Xem từ vừa học, kết quả tự nhớ lại                                                     | Không nhầm số từ đã xem với số từ nhớ được                                                                             |
| **Home**               | Học tiếp, ôn tập, khám phá                                                             | Hiện Collection và trình độ hoặc Topic đang học                                                                         |

Chọn Collection rồi chọn trình độ hoặc Topic là **hai quyết định nội dung bắt buộc, theo thứ tự**; bước thứ hai đổi theo loại Collection, và tiêu đề của nó khớp với nhãn của Collection nên người học thấy vì sao nó đổi. Chỉ Collection theo trình độ mới hỏi trình độ; bài kiểm tra luôn là tùy chọn. Không hỏi band IELTS, điểm TOEIC, ngày thi, target score. Nhịp học có mặc định và chỉnh được: theo thời lượng (khoảng 5 / 10 / 15 phút mỗi buổi, mặc định 10, app tự chia ôn và từ mới) hoặc theo số từ mới cố định mỗi buổi (1–30).

**Onboarding trước, tài khoản sau** (chốt 01/12/2026): onboarding chạy khi chưa đăng nhập, chỉ đọc dữ liệu công khai và không lưu gì lên server. Các lựa chọn giữ trên máy (qua cả khi tắt app hay chờ xác nhận email) và chỉ gửi lên khi tài khoản đã tạo. **Không có tài khoản khách**: tài khoản miễn phí tạo dễ thì giới hạn theo người dùng (tra cứu AI, chấm phát âm) mất tác dụng. Máy chưa từng có tài khoản mở vào onboarding; máy đã từng đăng nhập mở vào màn đăng nhập. Cài lại app được tính là máy mới. Tài khoản đã có kế hoạch học thì giữ kế hoạch cũ.

### 8.2. Quy tắc tương tác

- **Một active Collection tại một thời điểm.** Đổi Collection không xóa tiến trình đã lưu.
- **Collection theo trình độ:** học cả Collection, không có bước Topic. "Ưu tiên chủ đề" chỉ có ở sheet Trọng tâm sau này, không có trong onboarding.
- **Collection theo chủ đề:** nhiều Topic, không auto-select. Một Topic là đủ; chưa chọn gì thì nút tiếp tục bị khoá kèm câu "Chọn ít nhất một chủ đề". "Học lần lượt" chỉ có trong Trọng tâm.
- **Back/Edit:** đổi Collection thì bước dưới đổi theo loại (Trình độ hoặc Chủ đề); Topic đã chọn trước đó không bị áp sai sang Collection khác. Rời Collection theo trình độ thì trình độ được giữ cho lần quay lại.
- **Content pool:** cả Collection hoặc hợp các từ thuộc Topic đã chọn; ưu tiên từ chưa học; không lặp trong cùng run.
- **Thiếu nội dung:** ít từ hơn số yêu cầu thì dùng số thực có và giải thích ngắn; Topic trống thì ẩn hoặc đánh dấu _Coming soon_.
- **Đăng ký và thông báo:** tài khoản ở cuối onboarding (8.1); quyền notification chỉ xin khi đã có giá trị rõ (khi bật nhắc học), không phải điều kiện vào app.
- **First-time learning:** giới thiệu nghĩa/cách dùng trước khi bắt tự nhớ; first run không phải tutorial quiz.

### 8.3. Kết quả mong muốn

Người học hiểu ba điều: **(1) mình chọn loại từ vựng muốn học, (2) mình học từ gần trình độ của mình, hoặc chỉ những Topic mình cần, (3) mình học và ôn qua một trải nghiệm thú vị.**

## 9. Home, Explore và quản lý nội dung

- **Home / Today**, từ trên xuống:
  - **Bài học hôm nay:** chỉ số của buổi kế tiếp (số từ cần ôn, số từ mới); ghi chú về phạm vi, mục tiêu giảm tạm hay nợ ôn nằm trong nút ⓘ. Khi hôm nay đã học, thẻ đổi thành "Tiếp theo" / "Học tiếp", và hàng phụ mời **luyện từ yếu** nếu có (thay cho Ôn thêm). Một Topic vừa học hết thì thẻ báo một dòng ("Đã học hết X…") đến buổi kế tiếp.
  - **Puzzle Challenge** (dưới Bài học hôm nay, ẩn đến khi xong buổi học đầu tiên) và **Year in Review** (chỉ trong mùa, 1/12–31/1).
  - **Đang học:** Collection theo trình độ hiện "Trình độ từ vựng B1", tổng đã học / tổng, và tiến độ theo mức ("B1 · 312 / 980"); mở một mức thì thấy các Topic của mức đó (chỉ để xem). Collection theo chủ đề hiện các Topic với tiến độ; khi bật "Học lần lượt" thì ghi "Đang học X · tiếp theo Y".
  - Thẻ **Learning Journey** (từ mới tuần này, thẻ đóng dấu theo số ngày học đã chọn). Header có pill LP.
- **Learning Journey:** lịch sử học theo tuần / tháng / toàn bộ: số từ mới, các từ mới nhất, số ngày học, số từ đã ôn. Chỉ để xem lại, không bắt đầu gì.
- **Puzzle Challenge** (tên code Daily Challenge, chi tiết ở `docs/daily-challenge.md`): cứ 2 ngày có học (số cấu hình ở server) thì mở một lượt khoảng 2 phút, đề riêng ghép từ các từ người học đã học: ba chặng nối từ, trọng âm, chính tả với 3 mạng. Qua cả ba thì được ghép một mảnh tranh, hoặc cược mảnh đó vào một câu cuối để lấy hai. Mảnh úp mặt, ghép theo hình dáng; đủ mảnh thì xong một bức, mỗi năm một bộ 12 bức, xem trong phòng tranh. Hết mạng lần đầu thì được chơi lại một lần từ chặng đang dở (gói free xem quảng cáo có thưởng). Không điểm, không chuỗi ngày, không bán lượt; không đổi lịch ôn, LP hay ngày học.
- **Year in Review** (chi tiết ở `docs/year-in-review.md`): mỗi năm một bộ khoảng 12 trang tự chạy, chỉ số liệu học thật (từ mới, từ lội ngược dòng, nhịp học, giờ học, phát âm, LP, tranh ghép), trang nào không có gì để nói thì bỏ; kết thúc bằng ảnh chia sẻ dạng bộ tem. Kỳ của năm Y là 1/12 năm Y−1 đến 30/11 năm Y, chốt sổ trước khi mùa mở nên số không bao giờ đổi. Sau mùa, mọi năm xem lại trong **Album tem** ở Profile. Chỉ là lịch sử, không đổi tiến độ.
- **Challenge Map:** con đường gồm các chương, mỗi chương 3 level **Match Madness** (nối từ – nghĩa đua giờ, có combo và tối đa 3 sao). Chương mới mở khi chương trước đã qua và đã học đủ từ mới trong Daily. Challenge là phần chơi thêm: không đổi lịch ôn, không chặn Daily, sao là thành tích chứ không phải bài kiểm tra. **Hiện không có lối vào từ UI** (thẻ Challenge đã bị gỡ khỏi Home ở lần redesign); code và backend vẫn còn đủ.
- **Trọng tâm (sheet "Đổi" trên thẻ Đang học):** một chỗ để đổi Collection, trình độ (có bài kiểm tra) và "Ưu tiên chủ đề" với Collection theo trình độ; Topic và "Học lần lượt" (kéo thả thứ tự học) với Collection theo chủ đề. Bỏ Topic chỉ đổi **nguồn từ mới**, không xóa từ đã học hay lịch ôn.
- **Switch Collection:** chọn Collection khác rồi chọn trình độ hoặc Topic của nó; không reset mechanic, mastery hay lịch ôn. Gói free giữ Collection đã lưu đầu tiên; các Collection khác mở paywall.
- **Review:** tiến trình theo nghĩa là dùng chung; từ của Collection khác vẫn có thể đến hạn ôn.
- **My Words:** thư viện từ đã học, trạng thái từng nghĩa (chưa học / đã học / cần luyện) và trạng thái nói, luyện ngẫu nhiên (trộn, có thể lọc theo Collection / Topic / từ tự thêm), luyện từ yếu, luyện nói, tự thêm từ.
- **Mở rộng nghĩa:** khi một từ đã nhớ vững, Daily có thể thêm tối đa 3 nghĩa khác của từ đó vào buổi học (thẻ Learn ghi "bạn đã biết" các nghĩa cũ). Tắt được trong Profile.
- **Ranking:** điểm LP kiếm được khi học từ mới, ôn đúng hạn và luyện thêm (đúng hay sai đều như nhau), Tier không bao giờ tụt và có huy hiệu riêng cho từng mốc (trên thẻ Tier ở Profile và cạnh tên trên bảng xếp hạng), bảng xếp hạng tuần chỉ khi người học tự tham gia. Challenge và Puzzle Challenge không cho LP.
- **Báo lỗi nội dung:** người học báo sai một nghĩa / một câu hỏi ngay trên thẻ Learn, task hoặc chi tiết từ; báo lỗi không ảnh hưởng tới bài đang làm.
- **Content labels:** dùng tên đúng phạm vi, như _IELTS Vocabulary: Health_, không tạo kỳ vọng luyện thi.

**UX principle:** _Choose your Collection → Pick your level or your Topics → Enjoy the same great practice → Remember the words._

## 10. Trí nhớ theo nghĩa, luyện nói tách riêng

Hệ thống theo dõi bốn kỹ năng (Reading / Writing / Listening / Speaking) cho mỗi nghĩa **đã bỏ** (backend `docs/DECISIONS.md`, "Skill system removed"). Lý do: một câu sai không cho biết người học "không nghe ra" hay "quên", và FSRS đã chấm việc nhớ. Hiện app chỉ theo dõi hai thứ:

| Theo dõi           | Đơn vị              | Người học thấy                                                                                                                           |
| ------------------ | ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| **Trí nhớ** (FSRS) | Nghĩa               | Chưa học / Đã học / Cần luyện. "Cần luyện" = trong 30 ngày gần đây sai nhiều lần, kể cả lần gần nhất; đây cũng là nguồn của luyện từ yếu |
| **Nói**            | Cách phát âm của từ | Chưa thử / Đang luyện / Trôi chảy                                                                                                        |

**Luyện nói không bao giờ đổi tiến trình học.** Bài đọc to cho người học thấy chữ rồi đọc lên, nên không phải bằng chứng nhớ: không đổi lịch ôn, không cho LP, không vào nhóm kết quả ôn / từ mới. Nói trong Daily là tùy chọn (mặc định tắt, bật ở onboarding hoặc Profile); ngoài ra có mode **Speaking Practice** riêng trong My Words. Gói free chấm trên máy (đúng/sai); Premium được chấm điểm phát âm từng âm tiết qua backend, trong một hạn mức số phút (gói năm tính theo năm, các gói khác theo tháng). Hết hạn mức thì chấm trên máy và báo đến khi nào có lại.

## 11. Phạm vi phát hành (chuẩn bị App Store review)

Bản MVP ban đầu chỉ cần khoảng 100 từ và 2 Collection để kiểm chứng gameplay. Bản gửi App Store review là **app trả phí theo gói đăng ký**, nên phải có đủ nội dung để gói Premium mang lại giá trị lâu dài (Guideline 3.1.2), và không bị coi là app quá mỏng (4.2).

### 11.1. Nội dung tối thiểu

| Yêu cầu                 | Mức tối thiểu                                                                                                                                              | Hiện trạng                                                             |
| ----------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| Số Collection phát hành | **4–5**, mỗi Collection có loại từ khác nhau rõ rệt: Everyday English, Business & Work, IELTS Vocabulary, TOEIC Vocabulary, và Academic Vocabulary nếu kịp | Seed có 4 Collection (Everyday English, Business & Work, IELTS, TOEIC) |
| Số từ mỗi Collection    | **≥ 1.000 Word** (đếm theo Word như giới hạn free, không đếm theo Meaning), mỗi Word có ít nhất 1 Meaning đã publish                                       | Seed có tổng cộng 120 từ; số từ trên production cần đếm lại            |
| Topic mỗi Collection    | 10–15 Topic, mỗi Topic khoảng 60–120 từ. Topic dưới 30 từ thì gộp lại hoặc ẩn                                                                              | Seed có 2 Topic mỗi Collection                                         |
| Mỗi Meaning             | IPA, audio (TTS), định nghĩa, ít nhất 1 ví dụ có bản dịch, `sense_tier`, đủ practice item để planner sinh đủ 5 vòng học                                    | Cần kiểm bằng script trước khi publish                                 |
| Ngôn ngữ giải thích     | Mọi Meaning đã publish phải có bản dịch nghĩa sang ngôn ngữ của **mọi thị trường mở bán**. Thị trường nào chưa đủ bản dịch thì chưa mở bán ở đó            | Mặc định `vi-VN`; 9 ngôn ngữ còn lại chưa có nội dung học              |
| Chất lượng              | Có người biên tập rà nội dung curated; từ do AI tạo chỉ nằm trong lộ trình riêng của người dùng                                                            | Đã có luồng duyệt nội dung AI và báo lỗi nội dung                      |

Tính nhanh: 5 Collection × 1.000 Word = ~5.000 Word (có trùng giữa các Collection), tức khoảng 5.000–6.000 Meaning cần audio, ví dụ và bản dịch. Với người học trung bình 5–10 từ mới mỗi buổi, một Collection đủ dùng 4–6 tháng; tổng nội dung đủ để gói năm có lý do tồn tại.

### 11.2. Phạm vi sản phẩm của bản phát hành

- **Chỉ hiện Collection/Topic đã đủ nội dung**; không có Collection "Coming soon" trong bản gửi review.
- **Onboarding:** chọn 1 Collection → trình độ hoặc ≥1 Topic → nhịp học → Ready → tạo tài khoản → bài học đầu tiên; đổi trình độ, Topic và Collection về sau.
- **Data:** membership Collection–Topic–Meaning, vocabulary entry dùng chung, bỏ trùng, giữ mastery khi đổi Collection.
- **Micro-lesson 3–5 từ**, đầu tư vào motion, feedback và usability.
- **Active recall + spaced repetition**, thống kê từ đã giới thiệu, đã tự nhớ được và đến hạn ôn; **không dự đoán band/score**.
- Chưa cần: AI chatbot, thế giới game, cốt truyện, asset riêng cho từng từ, curriculum thích nghi theo mục tiêu thi, luyện đề.

**Thứ tự ưu tiên:** validate core gameplay và hiệu quả ghi nhớ **cùng lúc** với việc người dùng chọn đúng Collection/Topic; không mở nhiều Collection rỗng hoặc nông.

### 11.3. Giá Premium

Premium bán qua App Store với năm sản phẩm (cấu hình và giá mở bán ở `docs/PREMIUM_SETUP.md`; product id ở `PremiumProduct`, backend `APPSTORE_PRODUCT_IDS` và `Syll.storekit` phải khớp nhau):

| Gói                       | Loại                          | Việt Nam (giá mở bán) | `Syll.storekit` (USD, để test) | Vai trò                                                                                    |
| ------------------------- | ----------------------------- | --------------------- | ------------------------------ | ------------------------------------------------------------------------------------------ |
| Năm                       | Đăng ký 1 năm                 | 399.000 ₫             | $39,99, 1 tuần dùng thử        | Gói chính; pill "tiết kiệm" chỉ hiện khi tiết kiệm thật so với gói tháng                     |
| Sáu tháng                 | Đăng ký 6 tháng               | 249.000 ₫             | $29,99                         | Mốc so sánh làm gói năm trông đáng hơn; bật/tắt được từ server                             |
| Tháng                     | Đăng ký 1 tháng               | 49.000 ₫              | $5,99                          | Lối vào rẻ nhất                                                                            |
| Trọn đời                  | Mua một lần                   | 1.490.000 ₫           | $99,99                         | Cho người ngại đăng ký; hiện riêng dưới "Hoặc trả một lần", không có ngày hết hạn           |
| Năm, ưu đãi chào mừng     | Đăng ký 1 năm, năm đầu trả trước giá thấp | 299.000 ₫ năm đầu, sau đó 399.000 ₫ | $29,99 năm đầu, sau đó $39,99 | Ưu đãi khi hết từ free; không bao giờ có trong danh sách gói thường                           |

- **Server chọn gói hiện trên paywall và thứ tự** (mặc định năm, sáu tháng, tháng, trọn đời), nên bật/tắt hay thử A/B một gói không cần cập nhật app. Gói nào chưa tạo trong App Store Connect thì đơn giản không hiện.
- **Ưu đãi khi hết từ free:** lần đầu người học free dùng hết số từ mới, và chưa từng có Premium, server mở một ưu đãi **48 giờ** (thời hạn thật, lưu ở server, không mở lại). Paywall khi đó mở thẳng vào màn ưu đãi, gói chào mừng thế chỗ gói năm. Ưu đãi cần giá giới thiệu của App Store, chỉ có khi Apple ID còn đủ điều kiện; không có thì paywall như thường. Phải là sản phẩm riêng vì Apple chỉ cho promotional offer với người đã/đang đăng ký.
- **Giá theo vùng:** App Store tự quy đổi từ giá USD, nhưng quy đổi theo tỷ giá vẫn quá cao ở thị trường tăng trưởng (Ấn Độ, Indonesia, Thái Lan, Brazil, Mexico, Việt Nam). Đặt tay giá thấp hơn trong App Store Connect, như mức Việt Nam ở trên. Nhóm Premium (Nhật, Hàn, Đài Loan, Ả Rập Xê Út) giữ theo quy đổi tự động.
- **Gói free luôn bật và phải dùng được thật:** 1 Collection (Collection lưu đầu tiên), không giới hạn số Topic, tối đa **90 từ mới trọn đời** (đếm theo Word, gồm cả từ tự thêm và "Tôi biết nghĩa này"; nghĩa mở rộng của từ đã mở không tính), ôn tập không bao giờ bị giới hạn, chấm nói trên máy, quảng cáo xen kẽ sau mỗi vài buổi học (mặc định 3). Như vậy người học thấy giá trị trước khi gặp paywall, và bản review không bị coi là app khoá hết tính năng.
- Đổi giá phải sửa cùng lúc hai nơi: App Store Connect và `Syll.storekit` (để test). Product id giữ nguyên.
- Các mức trên là giả thuyết. Sau khi ra mắt, đo tỷ lệ mở paywall → bắt đầu dùng thử → trả tiền theo từng thị trường và theo gói (kể cả tỷ lệ nhận ưu đãi chào mừng) rồi chỉnh giá.

### 11.4. Danh sách kiểm tra trước khi gửi review

- [ ] Nội dung đạt bảng 11.1 cho mọi Collection hiển thị.
- [ ] Đủ năm sản phẩm trong App Store Connect (bốn gói đăng ký trong nhóm "Syll Premium", gói chào mừng có giá giới thiệu trả trước 1 năm, gói trọn đời non-consumable), giá theo vùng đã đặt, khớp `Syll.storekit`.
- [ ] Paywall có giá, chu kỳ, điều khoản dùng thử, Restore, Terms of Use và **Privacy Policy**. Hai link đã trỏ tới https://syll.me/terms.html và https://syll.me/privacy.html (`LegalLinks`; `PrivacyPolicyURL` trong `VocabFlow-Info.plist`); App Store Connect phải khai cùng Privacy Policy URL và đặt Terms làm EULA riêng.
- [ ] Tài khoản demo cho Apple reviewer, đã qua onboarding và có sẵn từ đến hạn ôn; ghi vào App Review notes.
- [ ] Xoá tài khoản ngay trong app (Guideline 5.1.1(v)): đã có trong Settings.
- [ ] Đã chốt số từ free (`FREE_MAX_NEW_WORDS`, đang là 90); đã quyết `RANKING_ENABLED`, `REDEEM_ENABLED`, `PUZZLE_CHALLENGE_ENABLED` cho production. Gói free luôn bật, không còn cờ `FREEMIUM_ENABLED`.
- [ ] Puzzle Challenge chỉ bật khi đã có bộ tranh thật và đủ dữ liệu âm tiết, lỗi chính tả cho phần lớn kho từ; quảng cáo có thưởng đã cấu hình (`docs/daily-challenge.md` §7).
- [ ] Màn hình nào chưa có lối vào thì gỡ hẳn hoặc bật lại, không để dở dang (ví dụ Challenge Map).
- [ ] Bản dịch giao diện do AI dịch đã được người bản ngữ rà ở những thị trường mở bán (`docs/LOCALIZATION_MARKETS.md`).

## 12. Validation

So sánh với flashcard tiêu chuẩn trên bộ từ tương đương, cùng thời lượng và lịch ôn.

| Khía cạnh                              | Câu hỏi                                                                             |
| -------------------------------------- | ----------------------------------------------------------------------------------- |
| **Immediate recall**                   | Tự nhớ được bao nhiêu từ ngay sau học?                                              |
| **7-day retention**                    | Sau 7 ngày còn tự nhớ được bao nhiêu?                                               |
| **Learning efficiency**                | Số từ nhớ được mỗi phút có ít nhất ngang flashcard?                                 |
| **Enjoyment & voluntary continuation** | Có thú vị không; có tự chơi thêm run không?                                         |
| **Collection clarity**                 | Có hiểu vì sao chọn Collection trước, phân biệt được IELTS/TOEIC/Everyday/Business? |
| **Topic relevance**                    | Chọn đúng Topic quan tâm, không nghĩ phải học hết?                                  |
| **Level fit**                          | Trình độ đã chọn có hợp không: tỷ lệ "Tôi biết nghĩa này", kết quả lần ôn đầu theo mức? |
| **Onboarding funnel**                  | Tỷ lệ chọn Collection → trình độ/Topic → nhịp học → Ready → tạo tài khoản → hoàn thành run đầu? |
| **Puzzle Challenge**                   | Lượt chơi có kéo người học quay lại học thêm ngày không, mà không thay chỗ cho việc học? |
| **Cross-collection continuity**        | Từ/nghĩa trùng có giữ đúng tiến trình khi đổi Collection?                           |
| **Content scalability**                | Cùng mechanics áp dụng được cho Collection/Topic khác mà không cần gameplay mới?    |

Số liệu backend có sẵn để đo: kết quả từng task (`raw_events`, `result`), tín hiệu nhớ (`memory_observations`), trạng thái FSRS và lịch ôn (`user_meaning_progress`), nhóm kết quả của từng buổi (thống kê màn kết quả), lịch sử học (`GET /me/learning-journey`), độ hợp trình độ theo từng mức (`GET /admin/metrics/level-fit`: số lần "Tôi biết nghĩa này" và kết quả lần ôn đầu). **Không đo bằng** band IELTS hay điểm TOEIC.

## 13. Rủi ro chưa giải quyết

**Rủi ro số 1 vẫn là core interaction chưa được validate.** Nếu practice chỉ là quiz truyền thống đổi hình thức, thêm Collection/Topic cũng không tạo khác biệt bền vững.

- **Collection chỉ là tên gọi khác:** từ ở IELTS, TOEIC, Everyday gần giống nhau thì người dùng không thấy lý do chọn Collection.
- **Topic quá rộng hoặc quá nhiều:** cần curation, nhóm rõ, multi-select nhanh, không ép chọn hết.
- **Hai loại Collection khó hiểu:** người mới chọn một Collection theo chủ đề như IELTS mà không biết nó gần như toàn từ khó. Mô tả Collection ("Cần có nền tảng") là chỗ duy nhất nói điều này nên phải viết rõ; nếu một Collection theo chủ đề trải quá rộng thì tách thành hai Collection có tên rõ, không thêm trình độ vào nó.
- **Trình độ sai mà không đổi:** app không gợi ý lên/xuống trình độ; người học chỉ tự đổi trong Trọng tâm hoặc Profile, và nghĩa quá dễ được xử lý từng cái bằng "Tôi biết nghĩa này". Theo dõi số liệu độ hợp trình độ (§12) để quyết có cần gợi ý hay chế độ "Đúng mức tôi chọn" (đang hoãn) không. Nghĩa thiếu mức CEFR vẫn được học nhưng không thuộc hàng mức nào trên thẻ Đang học.
- **Content quá mỏng:** nội dung hiện tại (seed 120 từ) còn xa mức phát hành (~5.000 Word, §11.1). Đây là việc tốn nhiều công nhất trước khi gửi review: audio, ví dụ và bản dịch cho từng Meaning. Thiếu nội dung thì giảm số Collection, không giảm số từ mỗi Collection.
- **Sai lệch data/mastery:** trùng từ giữa Topic/Collection gây lặp, reset tiến độ, hoặc gộp nhầm nghĩa. Cần membership, mastery theo nghĩa, dedup.
- **Loãng định vị:** người dùng tưởng IELTS/TOEIC collection là app luyện thi. Dùng wording đúng phạm vi.
- **Mở rộng nội dung trước khi validate gameplay.**
- **Nội dung do AI tạo** (từ người dùng tự thêm): có thể sai. Nội dung này chưa qua biên tập, không vào catalog hay làm đáp án nhiễu, và chờ admin duyệt (xem [03_BACKEND.md](03_BACKEND.md)). Người học báo lỗi được nội dung chung; nghĩa họ đã tự sửa thì không báo được.
- **Gói free quá chặt hoặc quá lỏng:** giới hạn (1 Collection, 90 từ mới trọn đời (`FREE_MAX_NEW_WORDS`), chấm nói trên máy), quảng cáo và ưu đãi 48 giờ khi hết từ là giá trị thử nghiệm; chặt quá thì người học bỏ trước khi thấy giá trị, lỏng quá thì không ai nâng cấp. Bỏ giới hạn số Topic làm paywall mất một lý do, nhưng vẫn còn số từ mới, khoá Collection, chấm phát âm và quảng cáo.
- **Quá nhiều gói làm người học phân vân:** năm gói (tháng, sáu tháng, năm, trọn đời, ưu đãi chào mừng) là nhiều với một app từ vựng. Server bật/tắt được từng gói để thử; gói trọn đời có thể kéo người học khỏi gói năm.
- **Puzzle Challenge thành trò chơi tách khỏi việc học:** lượt chơi chỉ mở bằng ngày có học và đề lấy từ từ đã học, kết quả không đổi gì trong việc học. Rủi ro còn lại là nội dung (tách âm tiết, lỗi chính tả cho từng từ, 12 bức tranh đủ đẹp cho mỗi năm): tranh kém thì không biết trò chơi kém hay phần thưởng kém.
- **Year in Review chưa hoàn thiện:** số chốt trước khi mùa mở nên không đổi; trang không có dữ liệu thì bỏ, không có ngưỡng ẩn. Tên hiển thị chưa chốt (không dùng "Wrapped"); lịch sử mục tiêu tuần cần giữ đủ đến cuối năm.
- **LP và bảng xếp hạng kéo người học về phía cày điểm:** LP chỉ thưởng việc học thật (từ mới, ôn đúng hạn, luyện thêm có giới hạn), đúng sai như nhau, Challenge không có LP. Bảng xếp hạng vẫn đóng (`RANKING_ENABLED`) cho tới khi các điều kiện ra mắt được duyệt.

## 14. Concept và hiện trạng triển khai

| Concept | Hiện trạng (10/12/2026) |
| --- | --- |
| Collection → Topic → Vocabulary | **Đổi:** mỗi Collection chỉ có một cách chia (§3.2). **Theo trình độ:** học cả Collection, chọn trình độ, Topic nằm trong từng mức; thẻ Đang học có tiến độ theo mức. **Theo chủ đề:** chọn Topic, không có trình độ. Mỗi Topic hiện đã học / tổng; "đã học xong" được tính động nên nội dung mới mở lại Topic |
| Ưu tiên chủ đề, học lần lượt | **Thêm:** Collection theo trình độ có "Ưu tiên chủ đề" (tùy chọn, ưu tiên chứ không lọc); Collection theo chủ đề có "Học lần lượt" (kéo thả thứ tự, tự chuyển Topic). Thẻ Bài học hôm nay báo khi một Topic vừa học hết. Chế độ "Đúng mức tôi chọn" đang hoãn |
| Mastery theo nghĩa, dùng chung giữa Collection | Đã có: tiến trình lưu theo Meaning, không theo Topic. Giới hạn từ của gói free đếm theo Word |
| Onboarding không hỏi trình độ | **Khác một phần:** chỉ Collection theo trình độ hỏi trình độ từ vựng (A1–C2), bài kiểm tra xếp mức là tùy chọn; Collection theo chủ đề không hỏi. Trình độ sắp thứ tự từ mới (từ mức đó trở lên trước, rồi dễ hơn), không loại từ mới; chỉ bỏ nghĩa mở rộng dễ hơn mức. Mức CEFR của nghĩa chỉ hiện ở Chi tiết từ |
| Không bắt đăng ký trước run đầu | **Gần đúng:** onboarding chạy trước khi đăng ký, lựa chọn giữ trên máy; tài khoản (email, Apple, Google) tạo ở bước cuối, trước bài học đầu tiên, vì session và tiến trình đều ở backend. Không có tài khoản khách |
| First Learning Run trong onboarding | Đã có: "Bắt đầu bài học đầu tiên" ở bước Ready dẫn qua tạo tài khoản rồi vào thẳng bài đầu, không qua Home |
| Số từ/run chỉnh trước khi học | Bước Routine: độ dài buổi học (5 / 10 / 15 phút, app tự chia) hoặc số từ mới cố định (1–30), ngày học trong tuần, nhắc học, luyện nói trong Daily |
| Micro-lesson | Daily chia phần Ôn tập → Từ mới → Nghĩa mới, mỗi phần có màn mở đầu (các từ sắp gặp, một nút "Bắt đầu"); nghĩa mới học theo lượt riêng sau từ mới |
| Micro-victory | Một màn: Syllie ăn mừng (biến thể ngẫu nhiên), rồi tiêu đề, pill LP và các ô kết quả hiện dưới; chạm ô mở sheet chi tiết theo nhóm do server chọn |
| Spaced repetition | FSRS theo nghĩa, cân bằng chứng theo loại bài; từ đã vững (≥ 21 ngày) khi ôn được hỏi chủ yếu bằng tự nhớ. Daily ôn trước rồi mới học mới; nợ ôn nhiều thì có Ôn thêm, giảm từ mới tạm thời, tự cân bằng |
| Từ chưa biết phải được giới thiệu trước | Đã có, kèm "Tôi biết nghĩa này" (luôn bật): người học bỏ qua thẻ Learn của nghĩa đã biết, nghĩa đó được ôn lần đầu sau 7 ngày |
| My Vocabulary / Custom (mở rộng sau) | **Đã có sớm:** người dùng tự thêm từ, AI tạo nội dung nếu kho chưa có |
| Challenge Map / Match Madness | **Thêm ngoài concept**, thay cho Journey / Tổng ôn: chương 3 level nối cặp đua giờ, sao và điểm do server chấm; tách khỏi Daily, SRS và LP. Hiện ẩn: Home không còn thẻ dẫn tới map |
| Puzzle Challenge | **Thêm ngoài concept:** lượt chơi mở theo ngày có học, ba chặng nối từ / trọng âm / chính tả, phần thưởng là mảnh tranh ghép thành bộ 12 bức mỗi năm, có câu cược và một lần chơi lại. Không đổi SRS, LP hay ngày học. App và backend đã xong, có bản thử trong Practice Lab; production tắt (`PUZZLE_CHALLENGE_ENABLED`) đến khi có tranh thật và dữ liệu âm tiết, lỗi chính tả |
| Year in Review | **Thêm ngoài concept:** bộ trang nhìn lại năm (kỳ 1/12–30/11), ảnh chia sẻ dạng bộ tem, thẻ Home trong mùa 1/12–31/1, Album tem trong Profile. Đã nối backend; tên hiển thị chưa chốt |
| Tiến trình nhìn thấy được | **Thêm:** Learning Journey (lịch sử học), Ranking (LP, Tier có huy hiệu riêng, bảng xếp hạng tuần tự tham gia; bảng còn đóng), giá sách tranh ghép trong Profile |
| Bốn kỹ năng trên mỗi nghĩa | **Đã bỏ.** Chỉ còn trí nhớ theo nghĩa và trạng thái nói theo cách phát âm (§10) |
| Bốn mechanic để prototype | Thay bằng 7 template của backend. Bản demo Learn → Build → Recall cũ vẫn còn trong code nhưng không truy cập được từ UI |
| Mô hình kinh doanh | **Thêm:** gói free luôn bật (1 Collection, 90 từ mới trọn đời, không giới hạn Topic, chấm nói trên máy, quảng cáo xen kẽ) và Premium qua App Store: tháng, sáu tháng, năm, trọn đời, cùng ưu đãi chào mừng 48 giờ khi hết từ free (§11.3); server chọn gói hiện trên paywall; chấm nói Premium có hạn mức phút; mã đổi quà. Server quyết định ai là Premium |
| Chất lượng nội dung | **Thêm:** người học báo lỗi nội dung ngay trong bài, admin xử lý |
| Ngôn ngữ giao diện | 12 ngôn ngữ (`vi`, `en`, `hi`, `es`, `ja`, `pt-BR`, `ko`, `zh-Hans`, `zh-Hant`, `th`, `ar`, `id`; tiếng Ả Rập viết từ phải sang trái). Mặc định theo ngôn ngữ máy, đổi trong Settings |

## 15. Product thesis

**Syll giúp người dùng học và ghi nhớ từ vựng phù hợp với nhu cầu của họ: chọn một Collection (Everyday, Business, IELTS Vocabulary, TOEIC Vocabulary...), chọn trình độ từ vựng hoặc các Topic mình cần, rồi học bằng cùng một trải nghiệm gamified micro-lessons, active recall và spaced repetition. App tập trung làm cho việc học từ mới thú vị hơn và nhớ lâu hơn, không trở thành ứng dụng luyện thi hay dạy tiếng Anh toàn diện.**

**Short positioning:** _Vocabulary Learning for Different Needs._

**Product promise:** _Learn words. Enjoy the process. Remember for longer._

*Cập nhật: 10/12/2026.*
