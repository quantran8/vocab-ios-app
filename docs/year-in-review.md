# Năm học của bạn (Year in Review): nội dung và dữ liệu

**Trạng thái:** đang làm. App đã có luồng 12 trang, ảnh chia sẻ, card Trang chủ trong mùa, nối `GET /v1/me/year-review` (backend FRONTEND_FLOW §20); vào thử từ Cài đặt → Year in Review (năm thật từ server, hoặc dữ liệu mẫu); Album tem trong Hồ sơ (11.A1–11.A3). Tên hiển thị chưa chốt; không dùng "Wrapped" (tên sản phẩm của Spotify).

**Màn hình:** Luồng 11 trong [ui-mockup.html](../design/ui-design-mockup/ui-mockup.html#flow-year) (khung 11.P chạy thử được); quy tắc hình ảnh ở DESIGN_SYSTEM §7 "Năm học của bạn".

## 1. Nguyên tắc

1. **Chỉ số liệu học thật.** Không gán "kiểu người học", không so với người khác (không "top X%") ở bản đầu: lượng người học còn nhỏ thì phần trăm lệch và khó giải thích.
2. **Một quy tắc cho mọi trang:** trang nào không có gì để nói thì bỏ, giống ô kết quả buổi học. Không có ngưỡng ẩn kiểu "dưới N ngày thì hiện bản khác". Người học ít sẽ tự nhận bộ trang ngắn hơn.
3. **Ba cỡ dữ liệu** (DESIGN_SYSTEM §3.11): mỗi trang phải vẽ cho ít (1 ngày, 3 từ), vừa (40 ngày, 300 từ) và rất nhiều (365 ngày, 5.000 từ, 60 chủ đề, tên chủ đề dài).
4. **Chỉ là lịch sử.** Không đổi tiến độ, SRS, LP. Không có hành động nào ngoài chia sẻ ảnh.
5. **Speaking không đổi tiến độ**, lời văn của trang Phát âm giữ đúng điều này.
6. Đủ 12 ngôn ngữ, cả tiếng Ả Rập (phải sang trái). Ảnh chia sẻ cũng vậy.

## 2. Khi nào, ai thấy, vào từ đâu

- **Kỳ của một năm:** bộ năm Y đếm từ **1/12 năm Y−1 đến hết 30/11 năm Y**, ngày local theo `user_settings.timeZone`, cùng quy tắc ngày với Learning Journey (FRONTEND_FLOW §17). Mọi người cùng một kỳ, các kỳ nối liền nhau: không ngày học nào bị bỏ (tháng 12 vào bộ năm sau) hay tính hai lần.
- **Chốt sổ trước khi mở:** mùa mở ngày 1/12, ngay sau ngày cuối của kỳ, nên số liệu đứng yên ngay từ lần xem đầu tiên và không bao giờ đổi. Ảnh đã chia sẻ không bao giờ thành sai. Không dùng "tính đến hôm nay", không chốt theo lần xem đầu (mỗi người một ngày chốt là ngưỡng ẩn, DESIGN_SYSTEM §3.12).
- **Kỳ in rõ:** "2027" chứa tháng 12/2026, nên kỳ ("1/12/2026 – 30/11/2027", theo định dạng ngày của ngôn ngữ app) nằm ngay dưới năm trên bìa, dưới tên bộ trên ảnh chia sẻ và dưới năm ở mỗi dòng của Album tem.
- **Mở từ 1/12 đến 31/1 năm sau** (giờ local).
- **Ai thấy:** có ít nhất một ngày học trong năm đó.
- **Lối vào:** một card trên Home trong mùa, dưới Daily (11.0): card duy nhất phá quy ước card của app, học cách Wrapped làm card (DESIGN_SYSTEM §7). Nền là ảnh của đợt phát hành, số và chữ là code., và một dòng trên trang Learning Journey. Xem lại được nhiều lần trong mùa.
- **Không** bật lúc mở app, không chen vào giữa buổi học.
- **Sau mùa:** card Trang chủ biến mất; mọi năm xem lại được trong Album tem ở Hồ sơ (§6).

## 3. Các trang

Thứ tự dưới đây là thứ tự xem. "Dữ liệu" ghi nguồn ở backend; cột cuối cho biết hiện có giữ đủ đến cuối năm không. Số trong ngoặc là khung trong mockup.

| # | Trang | Nội dung | Hiện khi | Dữ liệu | Có sẵn? |
|---|---|---|---|---|---|
| 1 | Mở đầu (11.1) | Năm, kỳ, buổi học đầu tiên của năm; Syllie chào | Luôn có | `learning_sessions.committedAt` | ✅ |
| 2 | Từ vựng (11.2) | Số từ mới, số nghĩa mới của từ đã biết (`newMeanings − newWords`); 12 cột từ mới theo tháng, từ tháng 12 đến tháng 11 theo thứ tự của kỳ (dưới trục ghi năm dương lịch), tháng nhiều nhất | Có từ mới | Như `period` của Journey | ✅ |
| 3 | Từ đầu tiên và mới nhất (11.3) | Vé hành trình: Đi = từ đầu tiên, Đến = từ mới nhất (kèm nghĩa và ngày), quãng đường = số từ mới, thời gian = số ngày giữa hai từ. Chỉ một từ: chỉ "Từ đầu tiên" | Có từ mới | `user_meaning_progress.learnedAt` | ✅ |
| 4 | Chủ đề (11.4) | Số chủ đề; tối đa 6 chủ đề nhiều từ nhất và một nhóm "N chủ đề khác", mỗi nhóm có tên và số từ; các chủ đề học hết trong năm | Có từ mới | `newWordsByTopic`, `finishedInPeriod` | ✅ |
| 5 | Từ lội ngược dòng (11.5) | Nghĩa bị quên nhiều lần nhất trong năm mà lần gần nhất đã nhớ: ngày từng lần quên, ngày nhớ lại | Có nghĩa quên ít nhất 2 lần trong năm và lần gần nhất nhớ | `memory_observations` (`failed_recall`, `failed_recognition`, rồi `unaided_recall`/`assisted_recall`/`recognition_success`) | ✅ |
| 6 | Ôn tập và thành thạo (11.6) | Số từ đã ôn, số lượt ôn; số từ thành thạo **hôm nay** | Có lượt ôn | `reviewedWords`, `reviewedMeanings`, `masteredWords` (chỉ giá trị hiện tại) | ✅ |
| 7 | Nhịp học (11.7) | Số ngày học, số buổi, tuần đạt mục tiêu x/y, ngày học nhiều nhất. Hình: mỗi tuần có học một con tem, dấu bưu điện ghi số tuần đạt mục tiêu | Luôn có | Như Journey (`activeDays`, `studySessions`, `peakDay`, `goalWeeks`) + số tuần có học | ⚠️ lịch sử mục tiêu (mục 4.3) |
| 8 | Giờ học (11.8) | Khung giờ học nhiều nhất (sáng 5–12, chiều 12–18, tối 18–23, khuya 23–5) và tỷ lệ của nó; mặt đồng hồ 24 giờ; giờ bắt đầu nhiều nhất | Từ 5 buổi học | `learning_sessions.issuedAt` theo giờ local | ✅ |
| 9 | Phát âm (11.9) | Số từ đã luyện nói trong năm, số từ nói thành thạo trong năm, từ có điểm cao nhất **của bạn** (mọi thời gian, ghi rõ) | Có lần đọc trong năm | `user_speaking_progress`: `lastAssessedAt`, `fluentAt`, `bestScore` | ✅ (mục 4.1) |
| 10 | Nỗ lực (11.10) | LP kiếm trong năm, tuần nhiều LP nhất, Tier cao nhất mở trong năm. Hạng tuần tốt nhất kèm số người trên bảng tuần đó | LP > 0; phần hạng chỉ khi có tuần được xếp hạng | `user_effort_days`, `user_tier_unlocks.unlockedAt`, `weekly_rank_snapshots` | ✅ (mục 4.2) |
| 11 | Tranh ghép (11.11) | Số bức hoàn thành trong năm và **mọi bức** treo trên tường (một bộ năm khoảng 12 bức: 4 bức một hàng; năm hiếm hoi xong hơn 12 bức thì 6 bức một hàng), số mảnh đã ghép | Đặt ít nhất 1 mảnh | Placement của Puzzle | ❓ (mục 4.4) |
| 12 | Chia sẻ (11.12) | Ảnh là bộ tem kỷ niệm của năm: tem lớn dệt từ các từ đã học, mang số từ mới; tem nhỏ cho số ngày học, chủ đề số 1, từ lội ngược dòng (nếu có), mỗi tem một họa tiết khắc một màu (nhành lá, icon của chủ đề, vòng mũi tên ôn tập); dấu bưu điện. Story 9:16 hoặc vuông 1:1 | Luôn có | Lấy từ các trang trên | — |

**Số 0 không bao giờ hiện:** dòng, thẻ hay tem nào có giá trị 0 thì bỏ (0 từ nói thành thạo, 0 tuần đạt mục tiêu, 0 từ thành thạo, tem 0 bức tranh). Trang Tranh ghép có mảnh mà chưa xong bức nào thì số chính là số mảnh, không có tường tranh.

Bộ ngắn nhất (học 1 ngày, vài từ): 1 → 2 → 3 → 4 → 7 → 12.

Không có trang đặt mục tiêu năm sau: đây là nhìn lại năm đang xem, chen một việc cần làm vào cuối sẽ đổi giọng của cả luồng.

## 4. Backend

Chỉ sửa backend khi việc đó có ích ngoài màn này. Một con số xem một lần cuối năm không đủ lý do để lưu thêm dữ liệu, nên trang nào thiếu dữ liệu thì đổi nội dung trang theo dữ liệu đang có.

### 4.1 Không làm: lịch sử phát âm từng lần đọc

`user_speaking_progress` chỉ giữ một dòng mỗi cách đọc, với `bestScore` mọi thời gian. Trang Phát âm dùng đúng thế: "từ luyện trong năm" là `lastAssessedAt` trong năm (xem trong mùa có thể thiếu vài từ đã đọc lại sau 30/11), "fluent trong năm" là `fluentAt`, điểm cao nhất ghi là của mọi thời gian.

### 4.2 Không cần sửa: thứ hạng tuần

Lúc chốt tuần, `weekly_rank_snapshots` ghi điểm và hạng chính xác của từng người (hạng chỉ có khi người đó đang hiện trên bảng, `listed_at_close`), và job dọn dẹp không xoá bảng này. Chỉ `weekly_lp_scores` và `weekly_rank_stats` bị xoá sau 8 tuần. Số người trên bảng của một tuần thì đếm lại từ snapshot.

- Hạng tốt nhất = hạng nhỏ nhất trong năm; hoà thì lấy tuần muộn hơn.
- Luôn hiện kèm số người trên bảng tuần đó: lúc mới launch, "hạng 1" có thể là trong 5 người.
- Đổi `rankingPolicyVersion` giữa năm thì hạng các tuần không còn cùng thước đo. Chấp nhận được vì đây chỉ là con số của một tuần.

### 4.3 Nên làm, độc lập với màn này: lịch sử mục tiêu tuần

`goalWeeks` dùng mục tiêu của hôm nay cho mọi tuần cũ. Ai tăng mục tiêu từ 3 lên 5 ngày vào tháng 10 sẽ thấy các tuần trước đó bị tính là trượt, **ngay trên Journey kỳ "Tháng" và "Tất cả" hiện nay**. Lưu mỗi lần đổi mục tiêu (`userId`, `goal`, `effectiveFrom`) và tính mỗi tuần theo mục tiêu lúc đó. Đây là sửa lỗi Journey; Year in Review chỉ hưởng theo.

### 4.4 Chỉ kiểm tra: Puzzle

Repo backend trên máy (nhánh `develop` và `master`) chưa có code puzzle. Chỉ cần xác nhận placement có thời điểm đặt và không bị job dọn dẹp xoá; nếu không có thì trang Tranh ghép chỉ hiện tổng số tranh đã hoàn thành.

### 4.5 Endpoint (đã có, backend §20)

`pictures` trả mọi bức hoàn thành trong năm (trước đây 5 bức mới nhất): trang Tranh ghép treo hết.

`GET /v1/me/year-review?year=2027`, cùng một danh sách các năm đã có bộ (năm, đợt phát hành, hai số chính) cho Album tem, trả mọi trang trong một lần, mỗi trang là một trường tuỳ chọn (null thì app bỏ trang). Tách khỏi `learning-journey` vì trang Từ lội ngược dòng và Giờ học truy vấn nặng hơn; tính khi được gọi và cache theo người học trong ngày. Lỗi thì Home bỏ card lối vào, không hiện số 0.

### 4.6 Còn thiếu ở backend

- **Từ của năm cho nền dệt chữ:** bìa và tem lớn dệt từ chính các từ người học đã học trong năm. §20 chưa trả danh sách này; app đọc `opening.sampleLemmas` (khoảng 40 từ của năm, tuỳ chọn) nếu có, chưa có thì chỉ dệt từ đầu tiên, mới nhất và từ lội ngược dòng, nên nền tem nghèo hơn mockup.
- **Lần nhớ không cần gợi ý:** §20 không nói lần nhớ của từ lội ngược dòng là `unaided_recall` hay có gợi ý, nên câu cuối trang chỉ nói "bạn đã nhớ ra".

## 5. Trải nghiệm

- **Khái niệm:** cuốn sổ tem của năm. Dùng lại tem, dấu bưu điện và thẻ tem tuần của Hành trình; trang cuối là bộ tem kỷ niệm của năm, mỗi người một bộ khác nhau.
- **Điều hướng:** trang tự chạy, mỗi trang đủ lâu để xem chuyển động và đọc (bìa 5 giây, trang dữ liệu 6–8 giây, từ lội ngược dòng 9 giây); thanh đoạn của trang hiện tại đầy dần. Giữ ngón tay trên màn để tạm dừng, thả ra chạy tiếp. Chạm 2/3 bên phải sang trang sau ngay, 1/3 bên trái về trang trước, ✕ để đóng. Không tự chạy khi bật VoiceOver, khi app ở nền, và ở trang chia sẻ cuối (trang có nút). Một hàng trên cùng như header của buổi học: ✕ ở đầu, thanh đoạn ở giữa, nút loa ở cuối; ✕ và loa là nút tròn hệ thống (Liquid Glass) như `CloseRunButton`.
- **Màu:** mỗi trang phủ cả màn bằng một ramp theo nghĩa của nó (DESIGN_SYSTEM §7). Coral chỉ ở khoảnh khắc quên của trang 5. Card lối vào trên Home dùng Blue 500 với tem và dấu bưu điện. Ảnh chia sẻ nằm trên trang album màu ngà.
- **Chuyển động:** chạy lại mỗi lần mở trang: số đếm lên, cột mọc, tem đóng lần lượt, dấu bưu điện đập xuống, ô từ lật Coral sang Green, tranh treo lên tường. Giảm chuyển động: trang hiện ngay ở trạng thái cuối, số không chạy.
- **Âm thanh và rung:**
  - **Nhạc nền:** mỗi đợt phát hành một bài (không lời, ~90 giây, lặp liền), tạo bằng Suno; prompt ở `docs/year-review/<năm>-music-prompt.md`. Phát chế độ ambient: tôn trọng nút gạt im lặng, và không phát nếu người dùng đang nghe âm thanh khác (không ngắt nhạc của họ). Dừng khi giữ ngón tay, khi app xuống nền; tắt dần ~0,5 giây khi đóng luồng. Không phát khi bật VoiceOver.
  - **Âm nhấn:** ít và nhỏ hơn nhạc: máy bay vút qua (11.3), tuốt thẻ (11.6), đóng tem và dấu bưu điện, lật ô từ lội ngược dòng. Theo Cài đặt "Hiệu ứng âm thanh"; rung nhẹ mỗi lần đóng dấu.
  - **Nút loa** ở cuối hàng trên cùng: tắt / bật cả nhạc và âm nhấn của luồng, nhớ cho lần sau. Tắt tiếng thì icon loa gạch chéo.
- **Illustration:** mockup dùng lại Spot và Scene có sẵn (thẻ ôn tập, micro, cúp, huy hiệu Tier). Có thể cần vẽ thêm bằng skill `syll-illustration`: bìa sổ tem của năm cho trang 1, nếu muốn tem lớn của ảnh chia sẻ có tranh vẽ thay cho nền dệt chữ.
- **VoiceOver:** mỗi trang đọc liền một đoạn; biểu đồ có nhãn tóm tắt; nút "Trang sau" và "Trang trước" thay cho vùng chạm.
- **Ảnh chia sẻ:** không có tên hay email; dịch theo ngôn ngữ app, tiếng Ả Rập lật trái phải.

## 6. Qua các năm

Mỗi năm là một **đợt phát hành** mới, như tem bưu chính: hình thức cố định, diện mạo mới. Ảnh tổng kết năm hấp dẫn một phần vì mỗi năm trông khác (Spotify dựng lại toàn bộ diện mạo Wrapped mỗi năm), nhưng Syll giữ khung, vì màu của Syll mang nghĩa và đội nhỏ. Mockup: Luồng 11 "Qua các năm" (2027 cạnh đợt mẫu 2028).

| Lớp | Giữ qua mọi năm | Đổi mỗi năm |
|---|---|---|
| Khung | Cách đi trang (tự chạy, giữ để dừng, chạm để chuyển), quy tắc bỏ trang không có dữ liệu, trợ năng, giảm chuyển động, **nghĩa của màu** trên dữ liệu (Blue tiến độ, Green nhớ, Coral sai, Sun LP) | — |
| Đợt phát hành | Ý tưởng cuốn sổ tem; kết bằng bộ tem | Màu của đợt (chỉ ở bìa, card Trang chủ, bộ tem: những chỗ không mang nghĩa dữ liệu; chọn từ các ramp, không Coral, không Grape), hoa văn bìa, dáng và nền tem lớn, kiểu in biểu đồ (cột, chấm…), kiểu chuyển động từng trang, dấu bưu điện, giấy album |
| Nội dung | Các trang cốt lõi: Từ vựng, Nhịp học, Ôn tập, Chia sẻ | 1–2 trang mới theo tính năng hoặc dữ liệu mới; bỏ trang ít người có dữ liệu; tổng không quá khoảng 12 trang |

- **Đợt phát hành là cấu hình, không phải code:** màu của đợt, dáng tem, nền tem, hoa văn bìa, kiểu biểu đồ, kiểu chuyển động, dấu bưu điện. App có sẵn một bộ lựa chọn; mỗi năm chọn và phối, khoảng vài ngày thiết kế. Có thể chốt cùng lúc với bộ tranh năm của Thử thách ghép tranh.
- **Bộ tem đổi theo năm của người học:** tem nhỏ chỉ có khi trang tương ứng có (ngày học, chủ đề số 1, luyện nói, tranh ghép, hạng tuần, từ lội ngược dòng), bố cục tự xếp theo số tem. Cùng một đợt mà hai năm của một người vẫn khác nhau.
- **Sưu tầm:** mọi bộ nằm trong **Album tem** ở Hồ sơ (11.A1–11.A3), ngay dưới Bộ sưu tập tranh: khối xem trước tối đa 3 tem lớn mới nhất rồi "+N"; trang Album mỗi năm một dòng, mới nhất trên; một năm mở cỡ thật với "Xem lại năm …" (mở lại cả luồng, đúng đợt phát hành của năm đó), Chia sẻ, Lưu ảnh. Một bộ có từ 1/12 của năm đó nếu kỳ của nó có ngày học, và không bao giờ đổi. Trang album của năm mới dán nhỏ tem lớn của năm trước ở góc.
- **Kiểu biểu đồ có trần như nhau:** đợt nào cũng giữ hình dạng khi dữ liệu rất lớn. Ví dụ cột chấm của 2028: một chấm = 20, 50, 100… từ, chọn để tháng nhiều nhất không quá 12 chấm, có chú thích ngay trên biểu đồ.
- **Không làm:** gán "tuổi" hay "kiểu người học", đổi nghĩa màu.

### Ảnh card Trang chủ mỗi năm

Mỗi đợt phát hành có một ảnh nền card Trang chủ gen bằng AI, như bộ tranh của Thử thách. Năm, số, sticker, tem và nút luôn là code đặt lên trên, ở vị trí cố định trên lưới 342 × 320 (mockup 11.0s), nên ảnh phải theo brief này:

- **Tỉ lệ 342:320,** gốc ít nhất 1026 × 960 px (tốt nhất gen 2052 × 1920). `tools/year_review_backgrounds.py import <năm> <ảnh>` cắt giữa đúng tỉ lệ và xuất @2x/@3x vào Assets. Lưu ảnh gốc và prompt ở `docs/year-review/`.
- **Vùng an toàn** (toạ độ trên lưới 342 × 320):
  - **Dải trên, y 0–150, cả bề ngang:** dòng nhãn và năm cỡ 128pt màu trắng (`YearEdition.homeInk`). Vùng này phải tối hoặc đủ đậm để chữ trắng đọc được, ít chi tiết nhỏ, không có mảng trắng lớn. Năm nào bắt buộc sáng ở đây thì đổi `homeInk` sang Ink 950.
  - **Tem, x 270–330, y 125–190:** tem tuần dán nghiêng; nền gì cũng được.
  - **Dải sticker, y 160–265, x 10–330:** sticker có nền riêng (trắng, đen, Coral), nền ảnh có thể nhiều chi tiết.
  - **Nút, x 150–330, y 260–310:** viên trắng; nền phía sau không được trắng hoặc gần trắng.
  - Bốn góc bo 20pt bị cắt; mép ảnh được tràn.
- **Không chữ, không số, không logo** trong ảnh: chữ do AI vẽ thường sai và không dịch được.
- **Màu:** chủ đạo theo màu của đợt (`YearEdition`), vì bìa, bộ tem và ảnh chia sẻ vẽ bằng code theo màu đó. Không tím chủ đạo (Grape chỉ cho Premium). Không bắt chước bố cục hay biểu tượng của Wrapped.
- **Kiểm tra trước khi vào app:** đặt ảnh vào khung 11.0 của mockup (đổi đường dẫn ảnh) và soát chữ ở cả bốn vùng.

## 7. Còn mở

1. Tên hiển thị.
2. Trang Giờ học có đáng giữ không, hay cắt cho gọn.
3. Người học xoá tài khoản giữa năm rồi tạo lại: chỉ tính từ tài khoản mới (giống Journey).
