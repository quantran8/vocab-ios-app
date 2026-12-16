# Syll Design System

Tài liệu thiết kế của Syll (repo VocabFlow), app iOS học từ vựng tiếng Anh cho người Việt.

Bản trực quan đi kèm:

- [color-palette-v2.html](color-palette-v2.html): các dải màu và quy tắc 60 · 30 · 10.
- [ui-mockup.html](ui-design-mockup/ui-mockup.html): token, component và toàn bộ màn hình xếp theo luồng, trên grid 4.3. Góc dưới bên trái bật/tắt lưới cột (G), khoảng cách (S) và ghi chú (N).

---

## 1. Định hướng

Syll là app cao cấp cho người học trưởng thành, nhưng vẫn có cảm giác chơi. Hai vùng của app lấy cảm hứng từ hai nguồn khác nhau:

| Vùng               | Phạm vi                         | Cảm hứng  | Cảm giác cần đạt                                |
| ------------------ | ------------------------------- | --------- | ----------------------------------------------- |
| **Vùng luyện tập** | Mọi màn hình trong một buổi học | Duolingo  | Đã tay: thẻ và nút có cạnh dày, phản hồi rõ màu |
| **Vùng sản phẩm**  | Mọi thứ ngoài buổi học          | Brilliant | Bình tĩnh, gọn, nhiều khoảng trống              |

**Lấy cảm hứng, không sao chép.** Mượn nguyên tắc tổ chức (dải màu nhiều bậc, ít màu lõi, cạnh dày, phản hồi rõ ràng), không mượn giao diện. Không dùng lại màu, logo, minh họa, âm thanh hay chi tiết đặc trưng của hai app này, ví dụ thanh tiến độ dày có vệt sáng hay nút loa vuông nổi khối.

**Bản sắc riêng của Syll:**

- **Syllie:** mascot dáng đám mây, màu đen. Là lớp cảm xúc của app, không bao giờ thay đổi kết quả học.
- **Ink:** màu chữ và màu nút chính.
- **Blue trầm:** màu nhấn duy nhất của thương hiệu.

---

## 2. Ranh giới hai vùng

Màn hình đang yêu cầu người học trả lời, hoặc đang mở đầu hay kết thúc phần trả lời đó, thuộc vùng luyện tập. Còn lại thuộc vùng sản phẩm.

| Vùng luyện tập                         | Vùng sản phẩm                    |
| -------------------------------------- | -------------------------------- |
| Ôn từ bạn đã học, Đã ôn xong           | Trang chủ                        |
| Giới thiệu từ mới                      | Từ của tôi, Chi tiết từ, Thêm từ |
| 7 dạng bài tập                         | Hồ sơ, Cài đặt, sửa kế hoạch học |
| Kết quả cuối buổi và Chi tiết buổi học | Xếp hạng                         |
| Bài tập trong Practice Lab             | Đăng nhập, onboarding            |

---

## 3. Nguyên tắc chung

1. **Thành phần hệ thống giữ bản iOS.** Không tự vẽ lại những thứ iOS đã có: tab bar, thanh điều hướng và nút quay lại, Toggle, segmented control, DatePicker, Stepper hệ thống, sheet, Menu, pull-to-refresh, bàn phím. Chỉ được đặt tint theo bộ màu. Lý do: giữ đúng cảm giác native và hành vi trợ năng của iOS.
2. **Không tự vẽ popup giữa màn hình.**
   - Xác nhận dùng ConfirmSheet: `.sheet` vừa chiều cao nội dung, thay `.alert`. Kiểu phá hủy có icon nền coral-50, nút viền "Hủy" và nút Coral cạnh nhau; kiểu rời buổi học có Syllie.
   - Không dùng swipe action hay context menu: thay bằng nút ⋯ (vùng chạm 44pt) mở sheet hành động.
   - Hộp xác nhận luôn có cả nút hủy và nút xác nhận.
   - Sheet nhập liệu hay sheet thông tin đã có ✕ (`SheetCloseButton`) thì không thêm nút "Hủy" ở đáy: hai lối ra cho cùng một việc là thừa. Nút "Hủy" chỉ có trong ConfirmSheet, nơi không có ✕.
3. **Chữ chỉ khi có nghĩa.**
   - Mỗi dòng chữ phải cho người học biết thêm điều gì đó.
   - Không có chữ trang trí, không lặp thông tin đã có trên màn hình (một con số không xuất hiện lại ở tiêu đề và trên nút).
4. **Khoảng thở.** Không nhồi nhiều card hay item vào một màn hình. Ít phần hơn, khoảng cách rộng hơn.
5. **Không có dấu "." màu xanh cuối tiêu đề hay sau wordmark.** Tiêu đề là chữ thường.
6. **Mỗi màu một nghĩa** (xem 4.1). Không truyền thông tin chỉ bằng màu: trạng thái luôn kèm icon, chữ hoặc viền.
7. **Vùng chạm tối thiểu 44pt.**
8. **Chịu được nội dung dài.**
   - Bố cục phải ổn với Dynamic Type lớn, nhãn tiếng Việt dài và dữ liệu dài như tên người dùng hay tên Collection.
   - Text dài một dòng thì tự thu nhỏ tới 80% rồi cắt "…" ở cuối, không được làm vỡ bố cục.
9. **Luôn có phương án giảm chuyển động** khi người dùng bật Reduce Motion.
10. **Chỉ có giao diện sáng.**
11. **Thiết kế cho dữ liệu thật, không chỉ cho mẫu đẹp.** Mọi màn hiển thị dữ liệu phải có phương án cho cả ba trường hợp, và bản thiết kế (frame trong `ui-mockup.html` hoặc ghi chú) phải nói rõ từng trường hợp:
    - **Không có dữ liệu:** kỳ trống, người học mới, danh sách rỗng. Một dòng chữ nhẹ nói điều gì đang thiếu, không hiện số 0 to, không vẽ phần tử rỗng, không trách móc.
    - **Ít dữ liệu:** một vài mục, số 1. Phần nào không có gì để nói thì ẩn (không hiện "0 buổi", không hiện kỷ lục khi mọi ngày như nhau); lối vào chi tiết vẫn phải còn.
    - **Dữ liệu cực lớn:** hàng chục nhóm hay chủ đề, hàng nghìn mục, số 4–5 chữ số, lịch sử nhiều năm, nhãn dài ở mọi ngôn ngữ. Khối giữ nguyên hình dạng: phần xem trước có giới hạn trên trang, phần đầy đủ nằm trong sheet; không vẽ một phần tử cho mỗi ngày, mỗi tuần hay mỗi chủ đề.
    - Khi có bộ lọc kỳ (Tuần / Tháng / Tất cả), kiểm tra từng kỳ: mọi khối phải giữ cùng cấu trúc, chỉ đổi giá trị.
12. **Tường minh cho người học là trên hết.** Người học đến để tập trung vào việc học, không phải để hiểu app vận hành ra sao. Đừng bắt họ quan sát, suy luận hay nhớ quy luật. Khi nguyên tắc này mâu thuẫn với sự gọn gàng hay việc bớt một lần chạm, chọn tường minh.
    - **Nói thẳng.** Điều người học cần biết được viết bằng chữ dễ hiểu, đúng chỗ họ đang nhìn. Một pill nhỏ, một màu hay một độ đậm khác đi không được là tín hiệu duy nhất.
    - **Không nói bằng sự vắng mặt.** Hai loại nội dung khác nhau thì cả hai đều có nhãn, ở cùng một chỗ; không để người học suy ra "không có nhãn nghĩa là loại kia".
    - **Một luật, không ngưỡng ẩn.** Cùng một tình huống luôn cho cùng một màn, cùng vị trí, cùng tên nút. Không ẩn hay hiện màn theo điều kiện người học không nhìn thấy (ví dụ "từ 3 từ trở lên mới có màn nghỉ").
    - **Cùng khung, khác nội dung.** Các màn cùng loại dùng chung khung, nhưng che tiêu đề đi vẫn phải phân biệt được nhờ hình và nội dung, vì người học lướt chứ không đọc.
    - **Không phải thêm chữ cho nhiều.** Một câu rõ là đủ (xem 3.3); màn cần một đoạn giải thích thì sửa thiết kế, không thêm chữ.

---

## 4. Nền tảng thị giác

### 4.1 Màu

**Tỷ lệ 60 · 30 · 10** trên mỗi màn hình:

| Tầng | Màu             | Dùng cho                                                                |
| ---- | --------------- | ----------------------------------------------------------------------- |
| 60%  | Trắng `#FFFFFF` | Nền màn hình và card                                                    |
| 30%  | Ink             | Chữ, Syllie, nút chính, icon, viền. **Không bao giờ làm nền card.**     |
| 10%  | Nhấn            | Blue là chính; Green, Coral, Sun chỉ khi có trạng thái hoặc phần thưởng; Grape chỉ cho Premium |

Màu nhấn và màu trạng thái phải **tươi**, không làm trầm đi. Làm trầm khiến app tối lại.

**Dải màu.** Mỗi màu có 11 bậc, 50 → 950. Dùng tên dải và bậc (ví dụ `blue-500`), không dùng mã hex lẻ.

| Dải   | 50       | 100      | 200      | 300      | 400      | 500      | 600      | 700      | 800      | 900      | 950      |
| ----- | -------- | -------- | -------- | -------- | -------- | -------- | -------- | -------- | -------- | -------- | -------- |
| Ink   | `F7F7F9` | `EFEFF2` | `E2E2E7` | `C8C8D0` | `A3A3AE` | `80808C` | `62626D` | `4A4A54` | `34343C` | `222228` | `131217` |
| Blue  | `EEF3FD` | `DCE6FB` | `BACCF6` | `92AEEF` | `6A8DE6` | `3E68DB` | `3053C2` | `28449E` | `22387D` | `1A2A5B` | `0E1733` |
| Green | `EAFBF1` | `CFF5DE` | `A0EABE` | `6BDC9A` | `45D17E` | `2BC86A` | `1FA857` | `188646` | `12673A` | `0E4A2A` | `062615` |
| Coral | `FFF1EE` | `FFDFD8` | `FFBFB1` | `FF9883` | `FF7559` | `FF5A3C` | `E5432A` | `BA3421` | `8C2A1D` | `5E1E16` | `320E09` |
| Sun   | `FFFBEA` | `FFF4C5` | `FFE88A` | `FFD84A` | `FFC81F` | `FFB800` | `E09A00` | `B47800` | `875A06` | `5C3E08` | `301F03` |
| Grape | `F4F0FF` | `E8DFFF` | `D2C0FF` | `B497FF` | `9670FA` | `7C4FF0` | `6838D6` | `5329AE` | `3F2085` | `2C175C` | `1A0D38` |

**Nghĩa của từng dải**

| Dải   | Nghĩa                                                                                                               |
| ----- | ------------------------------------------------------------------------------------------------------------------- |
| Ink   | Chữ, icon, nút chính, viền và đường kẻ. Trung tính ngả tím rất nhẹ.                                                 |
| Blue  | Màu nhấn: tiến độ, đang chọn, focus, link, tint của hệ thống, nút mở đầu luyện tập. Trầm hơn `#4775F5` cũ một chút. |
| Green | Đúng, nhớ chắc, ôn tập. Giữ đúng hướng success cũ `#2BC86A`.                                                        |
| Coral | Sai, cần luyện, xóa.                                                                                                |
| Sun   | LP, sao, thành tựu, ăn mừng. Sun 400 còn là điểm lấp lánh của Premium (vương miện, nút Premium).                   |
| Grape | **Chỉ Premium** (màu nhận diện): paywall, lối vào Premium, card gói trên Hồ sơ. Không màn nào khác dùng.            |

Ngoài năm dải và Grape còn **bảng màu Tier** (4.7), chỉ dùng trên huy hiệu Tier, ánh sáng của cảnh mở khóa Tier (6.6) và thanh tiến độ LP ở card Tier.

**Quy ước bậc** (giống nhau cho mọi dải)

| Bậc | Dùng cho                                                  |
| --- | --------------------------------------------------------- |
| 50  | Nền tô nhẹ: panel phản hồi, thẻ đang chọn, nền icon       |
| 100 | Nền nhấn: pill, nhãn trạng thái                           |
| 200 | Viền card, cạnh dày của thẻ đang chọn, đúng hoặc sai      |
| 500 | Màu đại diện: viền trạng thái, thanh tiến độ, mặt nút màu |
| 700 | Cạnh dày của nút màu, chữ màu trên nền trắng              |
| 800 | Chữ trên nền tô nhẹ                                       |

**Token theo vai trò** (giữ tên trong `Colors.swift`, đổi giá trị)

| Token                                                                  | Giá trị                                      |
| ---------------------------------------------------------------------- | -------------------------------------------- |
| `canvas`, `surface`                                                    | `#FFFFFF`                                    |
| `ink` / `mutedInk`                                                     | ink-950 / ink-600                            |
| `stroke`, `track` / `neutralSurface` / `tileDepth`                     | ink-200 / ink-100 / ink-200                  |
| `primaryAction` / `primaryDepth`                                       | ink-800 / ink-950                            |
| `interactive`, `focusRing`                                             | blue-500                                     |
| `practiceAction` / `practiceDepth` (mới)                               | blue-500 / blue-700                          |
| `selectedSurface` / `selectedInk` / `selectedDepth`                    | blue-50 / blue-700 / blue-200                |
| `success` / `successSurface` / `successInk` / `successDepth`           | green-500 / green-50 / green-800 / green-200 |
| `error` / `errorSurface` / `errorInk` / `errorDepth`                   | coral-500 / coral-50 / coral-800 / coral-200 |
| `reward` / `rewardDepth`                                               | sun-500 / sun-700                            |
| `resultStrong` / `resultMid` / `resultWeakStripe`, `resultWeakSurface` | blue-600 / blue-300 / blue-300 trên blue-50  |

Asset `AccentColor` (tint của hệ thống) đổi sang blue-500.

**Dấu Collection.** Mỗi Collection có một màu tươi, chỉ dùng ở chấm cạnh tên, icon và thanh tiến độ của Collection đó. Không bao giờ làm nền card.

| Collection | Màu       |
| ---------- | --------- |
| Everyday   | `#2F9BF4` |
| Business   | `#14B8A6` |
| IELTS      | `#F0458A` |
| TOEIC      | `#FF8A1F` |
| Từ của tôi | `#FFB800` |

### 4.2 Chữ

Font San Francisco của hệ thống. Bản sắc đến từ độ đậm, không từ font riêng. Cỡ chữ theo text style của iOS; cột pt là cỡ mặc định.

| Vai trò      | Text style  | pt                  | Độ đậm  | Dùng cho                             |
| ------------ | ----------- | ------------------- | ------- | ------------------------------------ |
| Display      | Large Title | 34                  | Heavy   | Tiêu đề màn hình, kết quả            |
| Prompt       | Title 1     | 28–36               | Heavy   | Từ cần xử lý trong bài tập, căn giữa |
| Sheet Title  | Title 2     | 26                  | Heavy   | Tiêu đề sheet                        |
| Screen Title | Title 2     | 22                  | Bold    | Câu hỏi, tiêu đề section             |
| Choice       | Title 2     | 22 (thẻ nối cặp 19) | Regular | Đáp án; giữ Regular ở mọi trạng thái |
| Action       | Headline    | 16                  | Bold    | Nhãn nút                             |
| Body         | Body        | 17                  | Regular | Nội dung                             |
| Secondary    | Subheadline | 15                  | Regular | Chữ phụ                              |
| Eyebrow      | Caption     | 12                  | Bold    | Nhãn in hoa, giãn chữ 1.2            |
| Micro        | Caption     | 12–13               | Regular | Chú thích                            |

Tiêu đề dùng giãn chữ âm: khoảng -0.6 cho tiêu đề thường, -1.2 cho Display.

### 4.3 Grid và khoảng cách

**Grid của màn** (để đặt các khối lớn: card, thẻ đáp án, nút, ô luyện tập):

| Thông số      | Giá trị                                                          |
| ------------- | ---------------------------------------------------------------- |
| Số cột        | 4, giãn theo máy                                                 |
| Lề hai bên    | 24, mọi màn và sheet (`Spacing.screenGutter`)                    |
| Lề luyện tập  | 16, màn có thanh tiến độ luyện tập (`Spacing.practiceGutter`)    |
| Khe giữa cột  | 16 (`Spacing.gridGutter`)                                        |

- Một khối rộng 4 cột, 2 cột (cặp nút, card hai cột, hai bên của bài nối cặp) hoặc 1 + 3 (Syllie và nút trong panel bài tập).
- **Lề 16 hay 24:** màn nằm dưới thanh ✕ và tiến độ (mở đầu phần, thẻ học từ, mọi dạng bài, câu hỏi kiểm tra trình độ, bàn Match Madness, Practice Lab) dùng 16, kể cả panel dưới cùng, vì câu ví dụ, nghĩa và ô từ cần bề ngang. Mọi màn khác dùng 24: tab, trang con, onboarding, màn chờ và lỗi, ăn mừng, tổng kết, và sheet, kể cả sheet mở từ buổi học.
- Viền card vẽ vào trong, nên lề trong tính từ mép card.
- Đầu màn bám lề: nút quay lại bắt đầu từ lề trái, thanh tiến độ kéo tới lề phải, không có ô trống đối xứng.

**Bên trong khối** không bám cột của màn. Hàng 3 ô (Bài học hôm nay, 5/10/15 phút, Tổng kết) là một khối 4 cột chia ba phần bằng nhau, khe 8. Ô từ và chip xếp theo độ dài chữ, xuống hàng khi hết chỗ, khe 8. Khoảng trống lớn (giữa từ đang hỏi và đáp án, màn trống) là phần còn lại của màn, tự giãn theo máy.

**Thang khoảng cách**, sáu bậc:

| Token | pt | Dùng cho                                                                                   |
| ----- | -- | ------------------------------------------------------------------------------------------ |
| `xxs` | 4  | Hai dòng chữ đi liền nhau, icon sát chữ, ô chữ cái                                         |
| `xs`  | 8  | Giữa các ô cùng nhóm: đáp án, ô từ, chip, hai nút xếp dọc (chưa kể cạnh dày 3–4)            |
| `s`   | 12 | Chỉ bên trong thành phần (icon, chữ, mũi tên trong một hàng)                                |
| `m`   | 16 | Lề trong card, giữa hai card, tiêu đề section đến nội dung                                 |
| `l`   | 24 | Giữa hai nhóm, nhóm dưới không có tiêu đề riêng                                            |
| `xl`  | 32 | Trước một section có tiêu đề riêng                                                         |

Không dùng 6, 10, 14, 20, 40 và không cộng trừ token để ra một khoảng cách. Phép trừ chỉ dành cho căn quang học và vùng chạm tràn ra ngoài.

**Kích thước thành phần** không theo thang này: vùng chạm tối thiểu 44, nút 50, thẻ đáp án 60, thẻ nối cặp 84, cạnh dày 3–4, viền 2. Phần của iOS (thanh trạng thái, tab bar, thanh điều hướng, vùng an toàn) giữ nguyên.

### 4.4 Bo góc

Dùng bo góc liên tục (continuous corner).

| Thành phần                               | pt                |
| ---------------------------------------- | ----------------- |
| Nút hành động, pill, chip, thanh tiến độ | Bo tròn hoàn toàn |
| Thẻ đáp án, ô nhập, thẻ chữ cái          | 14–16             |
| Card                                     | 20                |
| Sheet, panel phản hồi (hai góc trên)     | 24–28             |

### 4.5 Viền và độ sâu

**Viền:**

- Card và item có viền dùng **2pt**; khi cần nét nhẹ thì 1.5pt.
- Đường kẻ giữa các dòng trong card: 1.5pt ink-100.

**Không shadow, không cạnh dày cho card hay item.** Độ sâu chỉ dành cho những thứ bấm được hoặc cần nhấn mạnh:

| Bề mặt                                     | Cạnh dày                                                          |
| ------------------------------------------ | ----------------------------------------------------------------- |
| Nút Ink, Blue, Green, Coral                | 4pt, màu bậc 700 của dải (Ink dùng 950)                           |
| Nút viền trong luyện tập ("Bỏ qua")        | 3pt ink-200 ("Tôi biết nghĩa này" là nút chữ, không viền, không cạnh dày) |
| Thẻ đáp án lúc bình thường                 | 3pt ink-200                                                       |
| Thẻ đáp án đang chọn / đúng / sai          | 3pt blue-200 / green-200 / coral-200                              |
| Card, dòng danh sách, ô thống kê, nền icon | Không có                                                          |

Khi nhấn, bề mặt lún xuống bằng đúng độ dày cạnh. Shadow mềm chỉ dùng cho vật đang được nhấc lên (thẻ đang kéo) và các control gốc của iOS.

### 4.6 Icon

SF Symbols, nét vừa. Luôn kèm nhãn hoặc mô tả cho VoiceOver. Icon trong card dùng ô vuông bo 12 với nền bậc 50 của màu mang nghĩa (Sun cho thử thách, Green cho ôn tập) hoặc ink-50. Icon đứng trước nhãn nhỏ (tiêu đề ô kết quả) thì 16pt, không ô nền, màu bậc 600 của dải mang nghĩa; chữ nhãn giữ màu Ink.

Một nghĩa một icon, dùng lại ở mọi nơi: ôn tập `arrow.clockwise`, học mới `sparkles`, nói `mic`, luyện ngẫu nhiên `shuffle`, từ còn yếu `scope`, thêm từ `plus`, nghĩa khác `book`, Premium `crown.fill`.

### 4.7 Illustration

Style "vẽ tay từng vật" (bảng so sánh các hướng: [illustration-style.html](illustration-style.html), hướng F). Danh sách màn dùng Spot/Scene: [illustration-inventory.md](../docs/illustration-inventory.md). Illustration nói **thứ này là gì**, còn Syllie nói **cảm xúc**.

**Dùng ở đâu:**

| Cỡ    | Kích thước | Chỗ dùng                                                                                                                             |
| ----- | ---------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| Spot  | 40–72pt    | Trong card, trên ô bo 20 nền bậc 50 của ramp chính: các phần của Daily card, lối vào luyện tập ở Từ của tôi, bước Lịch học của onboarding. Hình 48×44 đứng đầu mỗi dòng của khối Hoạt động ở Hành trình |
| Scene | 160–220pt  | Màn trống, màn "xong" (hết từ trong phạm vi, đã ôn hết), lỗi (mất kết nối, server), xin quyền thông báo, giới thiệu bài kiểm tra trình độ |

- **Tranh ghép** của Thử thách ghép tranh (đã duyệt, chưa làm) không theo mục này: đó là tranh để sưu tầm, có chất hội hoạ, cảnh và màu tự do, kể cả tím. Một bộ 12 bức chung một chất liệu, bộ sau đổi chất liệu. Yêu cầu ở [daily-challenge.md](../docs/daily-challenge.md) mục 3. Tranh chỉ xuất hiện trong trò chơi, ở card của nó trên Trang chủ và khối Bộ sưu tập ở Hồ sơ.
- Chỉ ở vùng sản phẩm. Vùng luyện tập (bài tập, giới thiệu từ, kết quả) chỉ có Syllie. Ngoại lệ:
  - Màn trạng thái toàn màn (`StatusScreen`: không có gì để luyện, đã học hết, lỗi) dùng Scene cả trong buổi học, vì không hỏi người học trả lời gì. Màn chờ (Syllie bay) giữ nguyên.
  - Màn mở đầu mỗi phần của buổi học (Ôn, Từ mới, Nghĩa mới; 6.1) dùng đúng Spot của phần đó ở Daily card, cỡ 136pt, không nền ô, không có Syllie. Ở đây Spot **chạy một lần** khi màn vào (Lottie sinh từ chính SVG bằng `motion.py` của skill syll-illustration, khung cuối là hình tĩnh, không lặp).
- **Hình chuyển động** chỉ ở chỗ đánh dấu một việc người học vừa làm và ít gặp: ba màn mở đầu phần (Spot, 0,9s), Đã học hết từ mới C1 (hũ, 1,4s), Đã đổi mã Premium 6.7a (rương mở, 1,2s), Kiểm tra email O1 (phong bì, 0,9s). Chạy một lần khi màn vào, khung cuối là hình tĩnh; Reduce Motion: hình tĩnh. Không ở Trang chủ, ô dữ liệu, màn trống, lỗi (gặp lại mỗi lần thử lại), paywall, cạnh Syllie, và không ở C2 (cùng hình hũ nhưng là màn giới hạn).
- Mỗi màn tối đa một Scene, hoặc một hàng Spot trong cùng một card. Không đặt trong danh sách, chi tiết từ, Cài đặt hay sheet dữ liệu. Ngoại lệ Scene nhỏ (160–200pt): sheet trống hoàn toàn (Từ đã thêm), sheet "Không phải từ" khi thêm từ (3.7, chữ đã nhập ngay dưới hình), và bước Tạo tài khoản của onboarding (0b.8, nhỏ để ba nút đăng ký vẫn ở nửa trên màn).
- **Huy hiệu Tier** (`tier-0-spot` … `tier-7-spot`, `Illustration.tierBadge(level:key:)`) là một bộ riêng, theo cách các huy hiệu giải đấu làm: cùng một cuốn sách mở khắc chìm ở giữa, bậc đọc ra từ **dáng khung và màu**, nên vẫn nhận ra ở 24pt trên dòng bảng xếp hạng.
  - Khung tăng dần: khiên tròn đáy, khiên nhọn đáy, lục giác, bát giác, bát giác cạnh lõm, sao 8 cánh, hoa 16 cánh có tia Sun. "Chưa có Tier" là khiên trống màu Ink, chưa khắc.
  - **Bảng màu Tier** (ngoại lệ của 4.1, chỉ dùng ở huy hiệu, ánh sáng cảnh mở khoá và thanh tiến độ LP của card Tier): Đất nung, Cam, Ngọc lam, Xanh trời, Hồng, Chàm, Vàng Sun cho Tier 1 → 7. Tránh Green (ôn tập), Coral (lỗi) và Grape (Premium). Giá trị trong `TIER` của `gen.py` (màu viền huy hiệu, `TierKey.accentRGB`).
  - Hiện trần, không đặt trên ô nền: thẻ Tier ở Hồ sơ 40pt, cạnh tên trên dòng bảng xếp hạng 24pt (cấp 0 không hiện gì). Không có chữ hay số trong hình.
  - Nổi bằng một gờ sáng chạy dọc mép trên và mép phải của lòng huy hiệu, theo đúng dáng khung, thay cho vệt bóng.
- Premium có một vật riêng, **rương thẻ từ** (Grape, viền và ổ khóa Sun; chỉ Premium được dùng Grape, 4.1): nắp hé, thẻ nhô ra ở paywall; đóng (Spot) ở card Nâng cấp trên Hồ sơ; mở hẳn, có tia Sun ở màn Đã đổi mã. Cùng một vật ở cả ba chỗ để lối vào Premium trông giống paywall mà nó mở ra. Paywall không có Syllie.

**Kỹ thuật:**

- Vector phẳng, không gradient, không bóng mờ, không viền đen, không mặt đất hay mảng nền phía sau. Vật đứng lơ lửng trên nền trắng hoặc ô bậc 50.
- **Không có quy tắc tô bóng chung.** Mỗi vật được vẽ như một hoạ sĩ vẽ, không ghép từ hình chữ nhật và hình tròn nhìn thẳng (đó là chất liệu của UI).
- **Nhìn nghiêng 3/4:** mỗi vật lộ ít nhất hai mặt (trên và trước, hoặc trước và bên). Ánh sáng từ bên phải: mặt bên phải và mặt trên sáng hơn, mặt trái tối hơn.
- **3–4 tông mỗi chất liệu**, lấy từ một ramp, đặt đúng vào các mặt thật: vật tròn có phần tối hình lưỡi liềm, vật trụ có dải tối bên trái, hộp có từng mặt riêng. Vật phẳng mỏng (thẻ, tem) một tông.
- **Chi tiết nhỏ** làm nên chất vẽ tay: gờ nắp, miệng hũ, băng keo, nhãn có mã vạch, lưới và công tắc micro, khối chữ có chữ cái. Mỗi vật 2–4 chi tiết.
- **Vệt bóng:** tối đa một, chỉ trên vật bóng (thuỷ tinh, kim loại).
- **Spot** giữ 2–3 chi tiết đặc trưng của vật, nét to hơn bản Scene, để không thành một khối trơn. Vật mà một phần không đủ nói nó là gì (micro để bàn cần cả giá và đế) giữ đủ dáng, chấp nhận hẹp trong ô.
- Thẻ và ô chữ: nền trắng, viền 2pt ink-200 như card. Chi tiết kim loại (khoen, đầu cắm) dùng Ink.

**Màu:** chỉ 5 ramp của app. Mỗi hình có **một ramp chính** và **một màu nhấn nhỏ**. Ramp chính mang nghĩa như nền icon:

| Ramp  | Nghĩa                                                     |
| ----- | --------------------------------------------------------- |
| Green | Ôn tập                                                    |
| Blue  | Từ mới, học, kết nối                                      |
| Sun   | Xong, thử thách; tia Sun 4 cánh là màu nhấn chung cho niềm vui |
| Coral | Lỗi, thiếu                                                |
| Ink   | Phụ tùng (khoen, nắp, kim loại), không làm ramp chính     |

Grape chỉ dành cho Premium (4.1): chỉ rương thẻ từ của Premium dùng Grape làm ramp chính. Huy hiệu Tier dùng bảng màu Tier riêng, không theo bảng trên.

**Nội dung:**

- Vẽ **đồ vật của thế giới học từ**: thẻ học, chùm thẻ có khoen, ô chữ, hũ chữ, thùng, sổ, máy bay giấy, phong bì.
- **Không vẽ đồ vật toán học hay khoa học** (cân, bánh răng, bóng đèn, sổ biểu đồ, hình khối hình học). Chủ đề là thứ giữ illustration khác Brilliant, vì kỹ thuật vẽ gần với họ.
- Không vẽ phần tử UI: dấu ✓ tròn, icon wifi, thanh tiến độ, nút.
- Không có chữ giao diện trong hình. Chỉ cho phép ký tự Latin đơn lẻ trên ô chữ hoặc thẻ học, vì đó là nội dung tiếng Anh.
- Hình nói **loại**, không nói **số lượng**: 10 hay 1.284 từ ôn dùng cùng một hình. Màn trống và màn "xong" luôn là hai hình khác nhau.
- Hình có hướng (máy bay, vệt bay, mũi tên) được lật khi dùng ngôn ngữ phải-sang-trái.

**Scene không có Syllie.** Scene chỉ vẽ đồ vật: đồ vật đã nói đủ màn này là gì, và Syllie đứng cạnh mọi hình thì không còn đáng chú ý ở những chỗ cần. Syllie chỉ xuất hiện khi có việc để làm:

- Chào và đồng hành: mở app, đăng nhập, chào và sẵn sàng ở onboarding, Home.
- Phản ứng với người học: vùng luyện tập, kết quả, ăn mừng.
- Chờ: Syllie bay ở màn chuẩn bị và lưu buổi học.

Màn mới mặc định không có Syllie. Muốn thêm thì phải trả lời được Syllie đang phản ứng với điều gì người học vừa làm; "cho đỡ trống" không phải lý do. Không đặt Scene và Syllie trên cùng một màn. Syllie không bao giờ được vẽ lại theo style phẳng. Đồ vật không có mặt, mắt hay tay chân, và không vẽ thêm người hay con vật nào.

**Chuyển động:** illustration luôn tĩnh, kể cả Spot trong Daily card: Trang chủ được mở nhiều lần mỗi ngày và đã có Syllie chuyển động.

**Sản xuất:** vẽ trong Figma, xuất PDF vector (Preserve Vector Data) vào `Assets.xcassets`. Spot vẽ riêng, đơn giản hơn, không thu nhỏ từ Scene. Illustration là trang trí, ẩn với VoiceOver; nghĩa nằm ở tiêu đề và dòng phụ bên dưới.

### 4.8 Ảnh đại diện

Chữ đầu của tên công khai trên một trong 24 nền hoạ tiết do người học chọn (`AvatarView`, `AvatarPattern`; hình sinh từ `design/avatars/gen.py`, xem `design/avatars/index.html`).

- **Không dùng Syllie** (cậu ấy là giọng của app, không phải người học), không con vật hay nhân vật dễ thương (trẻ con), không upload ảnh (ảnh công khai thì phải kiểm duyệt).
- **Vùng sau chữ luôn là một màu trơn:** không đường viền nào của hoạ tiết đi vào vùng 44 × 34 (trên khung 96) và vòng tròn bán kính 24 ở giữa. Hoạ tiết chỉ nằm quanh viền.
- Hai màu mỗi nền, lấy từ các ramp của app, trừ Grape (chỉ Premium). Chữ trắng trên nền tối, Ink 950 trên nền sáng, tương phản từ 4,5:1 với cả hai màu.
- Chữ ExtraBold bằng 0,46 cạnh ảnh, không phóng theo cỡ chữ hệ thống; là chữ thật của app, không nằm trong file hình.
- Tròn 40pt trên bảng xếp hạng, 56pt trong lưới chọn (4 cột); vuông bo 20 cỡ 64pt ở Hồ sơ. Key lạ hoặc thiếu: chữ Blue 700 trên Blue 100.
- Trang trí, ẩn với VoiceOver; tên luôn đứng cạnh.

---

## 5. Thành phần

### 5.1 Nút

Cao **50pt**, bo tròn hoàn toàn, chữ 16 bold, rộng hết chiều ngang.

| Loại            | Mặt / cạnh dày                       | Khi nào dùng                                                                                                                       |
| --------------- | ------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------- |
| **Ink** (chính) | ink-700 / ink-950                    | Hầu hết hành động: Kiểm tra, Tiếp tục trong buổi học, Học từ mới, Xong, Lưu thay đổi, Bắt đầu, Tra từ, Thêm từ, Tiếp tục luyện tập |
| **Blue**        | blue-500 / blue-700                  | Chỉ nút mở vào luyện tập từ bên ngoài: "Tiếp tục" trên card Bài học hôm nay, "Luyện ngay" ở Từ của tôi                             |
| **Green**       | green-600 / green-800                | Chỉ "Tiếp tục" trong panel trả lời đúng                                                                                            |
| **Coral**       | coral-600 / coral-800                | Chỉ "Thử lại" trong panel trả lời sai                                                                                              |
| **Viền**        | Trắng, viền 2pt ink-200              | Hành động phụ: Hủy, Đăng xuất. Trong luyện tập có cạnh dày 3pt                                                                     |
| **Link chữ**    | blue-600, hoặc coral-700 khi phá hủy | Sửa, Xem chi tiết, Quản lý từ đã thêm, Xóa tài khoản                                                                               |
| **Vô hiệu**     | ink-100, chữ ink-400, không cạnh dày | Khi chưa đủ điều kiện, ví dụ "Kiểm tra bản sửa" chưa có chỗ sửa                                                                    |

Mặt nút Ink dùng ink-800 trên cạnh ink-950 (đổi từ ink-700 ngày 14/11/2026 theo yêu cầu).

**Thứ tự nút ở đáy màn:**

- **Hành động phụ luôn nằm dưới nút chính, không bao giờ đứng trước.** "Tiếp tục" rồi "Tôi biết nghĩa này" (nút chữ cao 44, cách nút chính 8, dưới nó chỉ còn vùng an toàn); trong panel chấm điểm là "Thử lại" rồi "Tiếp tục" hoặc "Bỏ qua" (nút viền cao 50).
- **Trợ giúp cho bài đang làm nằm trên nút chính**, vì nó phục vụ câu trả lời chứ không phải lối đi khác: "Xem đáp án", "Hiện gợi ý 1/2". Hàng chữ cao 44, cách nút 8. "Xem đáp án" căn phải theo mép nút.
- Không có hành động phụ thì nút chính ở sát đáy (8pt trên vùng an toàn), cùng một độ cao ở màn mở đầu và bài tập.
- Hai nút cạnh nhau (sheet xác nhận, Bỏ qua / Tiếp của bài kiểm tra trình độ) chia 2 + 2 cột, khe 16.

| Màn         | Trợ giúp (trên) | Nút chính | Hành động phụ (dưới) |
| ----------- | --------------- | --------- | -------------------- |
| Mở đầu phần | không có        | Bắt đầu   | không có             |
| Thẻ từ      | không có        | Tiếp tục  | Tôi biết nghĩa này   |
| Bài tập     | Xem đáp án      | Kiểm tra  | không có             |

### 5.2 Card và danh sách

- **Card:** nền trắng, viền 2pt ink-200, bo 20, không shadow.
- **Dòng:** nhãn bên trái, giá trị đậm bên phải. Không cần icon nếu nhãn đã rõ.
- **Số thống kê chỉ để xem** (ví dụ "248 Từ đã học"): đặt trong card để có điểm tựa, không có mũi tên.
- **Mũi tên ›** chỉ đặt ở những gì chạm được.

### 5.3 Header và điều hướng

- **Trang con (push):** thanh điều hướng của iOS chỉ có nút quay lại; iOS 26 vẽ nút này thành vòng tròn kính, dưới iOS 26 giữ mũi tên của hệ thống. Nút ✕ và nút quay lại tự vẽ (màn không có thanh điều hướng) thì dưới iOS 26 là vòng tròn ink-100 36pt. Không đặt tiêu đề trên thanh. Tiêu đề lớn nằm trong nội dung, mỗi màn một tiêu đề.
- **Sheet:** grabber của hệ thống, nút đóng ✕ ở góc phải (bước trong sheet có thêm ‹ ở góc trái), vẽ như nút trên thanh điều hướng: vòng tròn kính trên iOS 26, icon ink trơn trước đó (`SystemBarButtonLabel`, giống nút bánh răng ở Hồ sơ). Một luồng nhiều bước (ví dụ Thêm từ) nằm trong **một sheet**, chuyển bước bên trong sheet. **Trang con** của một sheet (từ trang chính đi sâu một mục rồi quay lại: Trình độ và Thứ tự học trong sheet Trọng tâm) thì đẩy bằng `NavigationStack` thật: back hệ thống, vuốt từ cạnh trái để về, ✕ trên thanh điều hướng đóng cả sheet; lựa chọn giữ trong nháp, nút Lưu chỉ ở trang chính. Không chồng nhiều sheet lên nhau, trừ sheet Báo lỗi nội dung mở từ Chi tiết từ: nó mở chồng lên để sheet cha giữ nguyên nghĩa đang mở.
- **Tab bar:** tab bar của iOS, bốn mục Trang chủ, Từ của tôi, Xếp hạng, Hồ sơ. Tint blue-500.
- **Buổi học:** nút ✕ trơn (icon ink-400, không vòng tròn, vùng chạm 44pt; `FlowHeader`) và thanh tiến độ cao 10pt màu blue-500, không có vệt sáng. Ô ✕ rộng 24pt bắt đầu từ lề (vùng chạm 44pt tràn ra hai bên), thanh kéo tới lề phải. Thanh đếm riêng từng phần của buổi học, nên trống ở màn mở đầu phần. ✕ là lối thoát duy nhất của buổi học, không có nút "Đóng". Cờ báo lỗi nội dung không bao giờ nằm ở header: ở cuối thanh tiến độ nó đọc như vạch đích (xem 6.2 và 6.4).

### 5.4 Điều khiển

| Thành phần                                            | Quy định                                                                        |
| ----------------------------------------------------- | ------------------------------------------------------------------------------- |
| Toggle                                                | Bản iOS, `.tint` blue-500 khi bật. Dòng toggle không có dòng phụ: lời giải thích nằm sau ⓘ cạnh nhãn (`InfoPopoverButton`, popover 280pt như ⓘ của Bài học hôm nay) |
| Segmented control, DatePicker, Stepper hệ thống, Menu | Bản iOS, chỉ đặt tint                                                           |
| Stepper số từ (− số +)                                | Thành phần riêng: card có hai nút tròn ink-100 và số lớn ở giữa                 |
| Chọn ngày học                                         | Thành phần riêng: ô bo 12, viền 2pt; đang chọn thì nền blue-50 và viền blue-500 |
| Chip Topic                                            | Viên thuốc có icon; đang chọn thì viền 2pt blue-500 và nền blue-50              |
| Ô nhập                                                | Viền 2pt ink-200, bo 16; khi focus thì viền blue-500 kèm vòng blue-100          |
| Pill trạng thái                                       | Cao 24, chữ 12 bold, nền bậc 50 hoặc 100, chữ bậc 700 hoặc 800                  |
| Pill mức CEFR của nghĩa                               | Như pill trạng thái, luôn Ink 100 / chữ Ink 700 cho mọi mức: không tô "dễ" hay "khó" so với trình độ. Nghĩa không có mức thì không có pill (không "?"). Chỉ ở Chi tiết từ (mọi bộ), không bao giờ trên thẻ học. Badge mức trên card Đang học cùng màu. VoiceOver: "Mức B2" |
| Số thứ tự trên chip / hàng                            | Tròn 20pt Blue 500, số 11 ExtraBold trắng; thay icon của chip khi chủ đề có thứ tự học (5.9) |

### 5.5 Thẻ đáp án

Cao 60pt (thẻ nối cặp 84pt), viền 2pt, luôn có cạnh dày 3pt. Các cách sửa chính tả của Thử thách ghép tranh (4 chữ rồi "Xóa", câu nào cũng vậy) cũng là thẻ này, không có card bao ngoài: chữ cái 20pt Semibold. Một hàng 5 thẻ cùng rộng: 4 thẻ chữ dưới "Thay bằng", khe 16pt, rồi phím xóa dưới "Hoặc". Phím xóa chỉ có ⌫ (như bàn phím iOS; chữ "Xóa" không vừa ~63pt ở ngôn ngữ dài), VoiceOver đọc "Xóa", và màu phím chức năng khi chưa chọn: nền Ink 100, cạnh dày Ink 300, chữ Ink 800 (như phím xóa xám của bàn phím); chạm rồi thì như mọi thẻ. Không bao giờ Coral. Chữ căn giữa, 22pt (thẻ nối cặp 19pt), Regular ở mọi trạng thái: không in đậm khi chọn, vì chữ đậm hơn làm dòng chữ nhảy. Màu đổi ngay khi chạm. Đúng/sai chỉ thể hiện bằng màu thẻ, không có dấu ✓/✕.

| Trạng thái          | Giao diện                                                       |
| ------------------- | --------------------------------------------------------------- |
| Bình thường         | Nền trắng, viền ink-200, cạnh dày ink-200                       |
| Đang chọn           | Nền blue-50, chữ blue-700, viền blue-500, cạnh dày blue-200     |
| Đúng                | Nền green-50, chữ green-800, viền green-500, cạnh dày green-200 |
| Sai                 | Nền coral-50, chữ coral-800, viền coral-500, cạnh dày coral-200 |
| Không còn chọn được | Chữ ink-400                                                     |

### 5.6 Nút âm thanh (loa và micro)

Một họ nút, hai cấp. Cùng icon nét, cùng màu Blue, cùng cách báo trạng thái.

| Cấp              | Dùng ở                                                                               | Giao diện                                                                                                                                                  |
| ---------------- | ------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Cạnh IPA**     | Giới thiệu từ và dưới từ trong sheet (44, IPA 19pt), trong card nghĩa (36, IPA 17pt) | Tròn phẳng, nền blue-50, icon blue-600, không cạnh dày. Vùng chạm luôn 44pt                                                                                |
| **Giữa bài tập** | Loa của đề nghe, micro của Đọc to                                                    | Một kích thước chung: nút 128pt mặt blue-500, icon trắng, cạnh dày 5pt blue-700, đứng một mình, lúc nghỉ không có quầng hay đĩa nền. Nhấn lún như nút Blue |

| Trạng thái      | Cạnh IPA                                                                    | Giữa bài tập                                                                                                                                                                                  |
| --------------- | --------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Đang phát       | Vạch sóng trên icon chạy 1 → 2 → 3, lặp lại (mỗi bước 280ms); nền không đổi | Như cột bên: vạch sóng chạy 1 → 2 → 3, mặt giữ blue-500                                                                                                                                       |
| Đang ghi        |                                                                             | Icon đổi thành ■ dừng (chạm là kết thúc lượt ghi); quầng tô màu (blue-100 trong, blue-50 ngoài) kèm gợn sóng, chỉ hiện khi nghe thấy giọng và lớn nhỏ theo độ lớn giọng, vạch mức âm dưới nút |
| Không dùng được | ink-100 / ink-400                                                           | Mặt ink-100, icon ink-400, không cạnh dày                                                                                                                                                     |

Icon loa có 3 vạch sóng. Gợn sóng quanh nút chỉ dành cho ghi âm, vì chỉ micro đo âm thanh thật; loa đang phát chỉ chạy vạch sóng trên icon. Reduce Motion: loa hiện đủ 3 vạch đứng yên; micro một vòng đứng yên, không gợn sóng. Âm thanh không tự phát.

### 5.7 Trạng thái đang tải

| Đang chờ | Hiện |
| --- | --- |
| **Nội dung** có hình dạng biết trước (danh sách, card, trang) | Khung xám (skeleton) |
| **Thao tác** vừa bấm (đăng nhập, lưu, mua, đổi mã, chấm bản ghi) | Vòng quay của iOS cạnh nút, hoặc trạng thái riêng của bài |
| **Cả màn** chưa biết sẽ ra gì (soạn buổi học, tra từ) | Syllie bay (`SyllieLoadingView`) |

Quy tắc của khung xám (`Skeleton.swift`, frame 9.4–9.4e):

- Khối ink-100, đúng bố cục của nội dung thật: cùng card, lề, chiều cao dòng (`SkeletonLine` lấy chiều cao từ font), để nội dung hiện ra mà không nhảy.
- Chữ đã biết (tiêu đề màn, tiêu đề khối, từ đang xem) hiện thật, không thành khung. Không hiện số 0 giả.
- Danh sách vẽ 6–8 dòng, trang tiếp theo 2 dòng. Đã có dữ liệu cũ thì giữ dữ liệu cũ khi tải lại, không quay về khung.
- Vệt sáng trắng lướt theo chiều đọc, mọi card cùng nhịp; viền card đứng yên. Reduce Motion: khung đứng yên.
- VoiceOver đọc mỗi khung là một mục "Đang tải".

### 5.8 Toast

Một dòng xác nhận việc người học vừa làm đã xong (`Toast.swift`, frame 8.6–8.6c; lưu lỗi trong sheet: 4.2b): "Đã cập nhật lịch học", "Đã gửi báo cáo. Cảm ơn bạn!".

- **Ở trên**, ngay dưới thanh trạng thái, trượt xuống từ mép trên (Reduce Motion: chỉ mờ dần). Không bao giờ ở dưới: chỗ đó là của nút chính và tab bar.
- Capsule ôm vừa chữ (rộng tối đa bằng màn trừ lề 24) trên nền nổi của hệ thống: Liquid Glass (`glassEffect(.regular)`) trên iOS 26+, material mờ (`.regularMaterial`) và một bóng mềm trên iOS cũ hơn. Không viền thẻ: ngoại lệ duy nhất của quy tắc viền `Borders.card`, vì toast nổi trên nội dung chứ không nằm trong nó, và nền kính đã tách nó khỏi card bên dưới. Cao tối thiểu 48, bo 24: một dòng là capsule, hai dòng (tối đa) giữ góc bo đó.
- Đầu dòng là icon tròn đặc 24pt nói loại toast, để biết trước khi đọc: **thành công** Green 500 ✓, **thông tin** Blue 500 i, **lỗi** Coral 500 !. Chữ callout semibold Ink 900, căn đầu dòng. Không có loại cảnh báo (Sun trên nền trắng không đủ tương phản).
- Lỗi đi bằng toast chỉ khi không có chỗ nào báo tại chỗ. Lưu trong một sheet mà lỗi thì sheet ở lại, lỗi hiện ngay trên nút, giữ nháp (sheet Trình độ / Trọng tâm / Lịch học, báo lỗi nội dung).
- Một toast mỗi lúc: toast mới thay toast cũ, không xếp chồng. Không có ✕: tự ẩn sau 2 s + 0,04 s mỗi ký tự (tối đa 6 s, thêm 3 s khi VoiceOver bật), vuốt lên để ẩn sớm. Thành công kèm haptic success, lỗi kèm haptic error; VoiceOver đọc ngay khi hiện.
- Host đặt ở gốc app nên toast còn khi màn đổi bên dưới; một view có thể nằm trong sheet (báo lỗi nội dung từ Chi tiết từ) có host riêng, vì sheet che host gốc.

### 5.9 Danh sách sắp xếp được (kéo-thả)

Chỉ dùng khi người học tự đặt thứ tự và thứ tự đó đổi kết quả (hiện có một chỗ: Thứ tự học của bộ theo chủ đề, 4b.10 trong `ui-mockup.html`).

- Một card, mỗi hàng: số thứ tự (5.4), icon, tên và một dòng phụ, tay nắm ≡ Ink 400 ở mép phải (vùng chạm 44pt). Chỉ kéo bằng tay nắm; chạm phần còn lại của hàng không làm gì.
- Kéo theo kiểu sắp xếp danh sách của iOS: hàng nhấc lên có bóng mềm và phóng nhẹ (đây là chỗ thứ hai, sau toast, được có bóng), chỗ sẽ thả là ô Blue 50, các hàng khác dịch chỗ, số thứ tự cập nhật ngay. Reduce Motion: hàng không phóng, các hàng đổi chỗ không trượt.
- Danh sách ngắn (chỉ những gì người học đã chọn), không bao giờ cả kho. Mục đã xong nằm ở nhóm riêng phía dưới, không kéo được.
- Thứ tự chỉ có tác dụng sau "Lưu thay đổi" (chưa đổi gì thì nút mờ); nhãn trạng thái của hàng ("Đang học") ẩn trong lúc kéo.
- VoiceOver: mỗi hàng có hai thao tác "Đưa lên" / "Đưa xuống" (accessibility actions), đọc vị trí mới sau mỗi lần.
- Không dùng swipe hay context menu để sắp xếp, như mọi chỗ khác trong app.

---

## 6. Vùng luyện tập

### 6.1 Thứ tự một buổi học

1. Đang chuẩn bị (Syllie bay).
2. **Mở đầu phần Ôn**, rồi các bài ôn.
3. **Mở đầu phần Từ mới**, rồi thẻ từ mới và bài tập của chúng.
4. **Mở đầu phần Nghĩa mới**, rồi thẻ nghĩa mới và bài tập của chúng.
5. Đang lưu tiến độ (với buổi chỉ có từ ôn, bước lưu diễn ra trước khi sang từ mới).
6. Ăn mừng và Tổng kết trên cùng một màn (6.6).

**Màn mở đầu phần** (`PartOpeningView`). Phần nào có trong buổi thì luôn có màn của phần đó, không ngưỡng, kể cả phần chỉ có 1 mục hay người học đã bấm "Tôi biết nghĩa này" cho mọi từ mới. Ba màn cùng khung, từ trên xuống:

| Khối       | Ôn                                             | Từ mới              | Nghĩa mới                                                       |
| ---------- | ---------------------------------------------- | ------------------- | --------------------------------------------------------------- |
| Đã xong    | (trống)                                        | "✓ Đã ôn 9 từ"      | "✓ Đã học 5 từ mới"                                             |
| Tên phần   | Ôn từ đã học                                   | Học từ mới          | Học nghĩa mới                                                   |
| Một câu    | 9 từ bạn đã học, giờ ôn lại để nhớ lâu hơn.    | 5 từ bạn chưa học.  | Bạn đã biết 2 từ này. Giờ học thêm cho mỗi từ một nghĩa nữa.    |
| Spot 136pt | Chùm thẻ                                       | Thùng và thẻ từ     | Thẻ nghĩa mới                                                   |
| Ô từ       | Từ + Topic                                     | Chỉ có từ           | Chỉ có từ (không ghi "+1": luôn là 1, câu trên đã nói)          |

- Dòng "đã xong" cao 24 và giữ chỗ khi trống, nên tiêu đề không nhảy vị trí. Buổi không có phần trước đó thì để trống.
- **Đếm phần vừa xong** (`FinishedPartCountView`), trước khi màn mở đầu phần sau hiện ra, trên cùng một màn và không có nút riêng: các từ vừa xong hiện thành ô trắng giữa màn, từng ô bay vào dòng đếm ("Đã ôn 1 từ", 2, 3…), đếm đủ thì dòng đó thu nhỏ thành dòng "✓ Đã ôn 9 từ" và **ở lại**, phần còn lại của màn hiện ra bên dưới. Dài khoảng 1,5 giây sau khi màn trượt vào, 5 hay 40 từ cũng vậy. Chạm vào vùng từ để bỏ qua.
  - **Ô luôn trắng.** Không Green (ô đáp án viền Green nghĩa là "đúng", mà từ trong danh sách có thể đã làm sai), không Sun (thành tựu lớn: LP, cúp, ăn mừng). Con số nói "đã làm", không nói đúng hay sai; không có tổng đúng/sai hay LP, hai số đó ở Tổng kết.
  - Syllie ở cột của Syllie trong bài tập, vui một nhịp khi đếm đủ; màn mở đầu sau đó không có Syllie. Nút "Bắt đầu" chỉ hiện cùng màn mở đầu.
  - Đếm đủ: tiếng `part_done` và một lần rung nhẹ (loại "lựa chọn"), không dùng tiếng "đúng".
  - Từ bấm "Tôi biết nghĩa này" không được đếm. Biết tất cả: không đếm, dòng đã xong là "✓ Bạn đã biết cả 5 từ". Không biết được các từ vừa ôn: không đếm, dòng là "✓ Đã ôn xong".
  - Reduce Motion hoặc VoiceOver: không đếm, vào thẳng màn mở đầu với dòng đã xong.
  - Phần cuối của buổi không có bước này: màn kết quả làm việc đó.
- **Màn mở đầu không có Syllie, không hiện nghĩa.** Nghĩa học ở thẻ ngay sau đó; đọc trước vài giây dễ tưởng mình đã biết và bấm "Tôi biết nghĩa này".
- **Chuyển động:** chỉ các ô từ, giống nhau ở cả ba màn. Màn trượt vào xong (360ms) thì từng ô nảy nhẹ vào chỗ theo thứ tự đọc: mờ thành rõ, lên 8pt, phóng từ 0,85. Mỗi ô cách nhau 60ms, ô cuối bắt đầu không quá 500ms sau ô đầu, nên 20 từ không lâu hơn 9 từ. Ô giữ sẵn chỗ, bố cục không nhảy; tiêu đề, câu, hình và nút đứng yên. Reduce Motion: hiện ngay.
- Một nút "Bắt đầu", bấm được ngay. ✕ là lối thoát duy nhất: chưa có gì chưa lưu thì thoát luôn, có rồi thì hỏi như mọi lúc trong buổi học.
- Danh sách dài thì cuộn, mép dưới mờ dần trên nút ghim.
- Random, Weak, Luyện nói chỉ có một phần nên không có màn này. Không biết được các từ ôn (backend cũ và tải thư viện lỗi) thì vào thẳng bài.
- Backend cũ trộn từ mới và nghĩa mới trong một cụm bài: không chèn màn giữa cụm. Màn Từ mới có cả hai nhóm ô từ, mỗi nhóm một tiêu đề ("5 từ mới", "2 nghĩa mới của từ đã biết").

### 6.2 Khung chung của mọi bài tập

| Từ trên xuống | Nội dung                                                                                                                                               |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Header        | ✕ và thanh tiến độ                                                                                                                                     |
| Câu hỏi       | Căn trái, Screen Title. Buổi học thật: cờ báo lỗi (`ContentReportButton`, icon `flag` ink-400, vùng chạm 44pt) ở cuối dòng đầu của câu hỏi; câu dài xuống dòng trong phần còn lại, cờ ở lại dòng đầu. Bài không có dòng câu hỏi: cờ ở góc phải trên vùng nội dung. Đang ghi âm/gửi bản ghi: cờ ink-200, không chạm được. Không có trong Practice Lab, Thử thách, kiểm tra trình độ. |
| Đề            | **Hoặc** chữ căn giữa, **hoặc** một nút loa giữa bài tập (5.6), cùng nút với micro của Đọc to. Không có dạng vừa chữ vừa loa. Câu nghe không hiện chữ. |
| Nội dung      | Thẻ đáp án, câu có chỗ trống, chữ cái…                                                                                                                 |
| Panel đáy     | Syllie 1 cột bên trái, hành động 3 cột bên phải (4.3)                                                                                                  |

### 6.3 Panel đáy

| Trạng thái                | Panel                                             | Hành động                                                                                            |
| ------------------------- | ------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| Đang trả lời              | Nền trắng                                         | Link "Xem đáp án" phía trên, căn phải; nút Ink "Kiểm tra"                                                      |
| Có gợi ý (Gõ từ, Xếp chữ) | Nền trắng                                         | Chip gợi ý "a \_ \_ \_" (khi đã mở), rồi hàng "Hiện gợi ý 1/2" (blue-700) và "Xem đáp án", rồi nút "Kiểm tra" |
| Đúng                      | green-50, "Chính xác!" + đáp án                   | Nút Green "Tiếp tục"                                                                                 |
| Sai, còn lượt             | coral-50, "Chưa đúng / Thử lại, hoặc xem đáp án." | Link "Xem đáp án", nút Coral "Thử lại"                                                               |
| Đã xem đáp án             | blue-50, "Đáp án đây" + đáp án                    | Nút Ink "Tiếp tục"                                                                                   |
| Hết lượt                  | blue-50 (không đỏ), "Đáp án đúng" + đáp án        | Nút Ink "Tiếp tục"; thẻ sai vẫn giữ màu Coral                                                        |
| Nối cặp                   | Nền trắng                                         | Không có nút Kiểm tra; link "Xem đáp án" và dòng "Đã ghép N cặp"                                     |

Rời buổi học: nút ✕ mở sheet có Syllie, nút Ink "Tiếp tục luyện tập" và nút viền phẳng (không cạnh dày) chữ coral "Rời đi không lưu".

### 6.4 Giới thiệu từ

- Từ lớn ở giữa; ngay dưới là loại từ (chữ nghiêng 15, ink-500: loại từ thuộc về từ, không phải tiêu đề của nghĩa), rồi IPA kèm nút loa tròn blue-50.
- **Chuyển động:** chỉ từ lớn, theo một trong sáu kiểu hiện chữ (`IntroMotionHost`), chọn ngẫu nhiên theo chính tả nên mỗi từ luôn một kiểu. Kiểu ghép âm tiết (từng âm tiết hiện lần lượt rồi khép lại thành từ) chỉ dành cho từ có từ hai âm tiết và backend có gửi `syllables`; từ khác chọn trong năm kiểu còn lại. Từ dài thì các âm tiết thu nhỏ lúc còn tách để không tràn mép; chạm vào từ để bỏ qua hoặc xem lại. Nghĩa, ví dụ và nút đứng yên để đọc được ngay. Reduce Motion: từ hiện ngay.
- **Một card duy nhất, gọn:** nhãn loại thẻ (eyebrow Blue 700: "Từ mới" hoặc "Nghĩa mới của từ đã biết"; nhãn dài thì xuống dòng) (không có pill mức CEFR: trình độ đã thấy qua tiến độ theo mức trên card Đang học, và "B2" không giúp nhớ nghĩa; mức của nghĩa ở Chi tiết từ), Nghĩa (thông tin chính, 26 Heavy), đường kẻ, câu ví dụ kèm bản dịch. Trong câu ví dụ, từ đang học được tô nền blue-100.
- Định nghĩa tiếng Anh ẩn sau hàng "Xem chi tiết ⌄" (ink-500) ở đáy card; chạm thì card mở rộng tại chỗ, hiện khối Định nghĩa (có eyebrow), hàng đổi thành "Thu gọn ⌃". Chỉ là trình bày, không đổi tiến độ buổi học.
- Buổi học thật: cờ báo lỗi ở mép phải hàng đáy card, cùng hàng với "Xem chi tiết" (chữ và chevron dồn trái, cờ một vùng chạm 44pt riêng). Luôn thấy, không phải mở chi tiết; không đặt cạnh nghĩa (quá nổi) và không lơ lửng ở góc màn. Thẻ không có định nghĩa: hàng đáy chỉ có cờ.
- Link "Nghĩa khác (N)" nằm **ngoài** card, ngay dưới: card là nghĩa đang học, còn nghĩa khác chỉ để tham khảo, không thuộc bài học. Chỉ hiện khi từ có nghĩa khác. Pill luôn là số đếm thường (Blue), kể cả khi đã học vài nghĩa.
- Hai nút: "Tiếp tục" (Ink), rồi "Tôi biết nghĩa này" bên dưới (nút chữ ink, không nền, không viền; 5.1). Một nhãn cho cả từ mới và nghĩa mới: bấm chỉ ghi nhận nghĩa trên thẻ, các nghĩa khác của từ vẫn đến sau. Buổi học hằng ngày luôn có bước kiểm tra đã biết, nên đây là màn giới thiệu từ duy nhất.
- **Nghĩa mới** (`newItemKind: "expansion"`, nghĩa chưa học của từ đã biết): cùng màn, cùng card với từ mới; khác nhãn trên card. Không liệt kê nghĩa đã biết: số nghĩa tăng mãi theo thời gian. Muốn xem thì mở "Nghĩa khác".
- **Không có nhãn "thành thạo" cho từ** (đã cân nhắc và bỏ): nhãn khẳng định quá mức (vài tuần nhớ chắc chưa phải thành thạo) và cần giải thích mới hiểu. `masteredWords` / `mastered` của backend không hiện ở đâu. "Thành thạo" chỉ dùng cho phát âm, luôn kèm chữ "Nói".
- **Từ mới và nghĩa mới** (mọi nơi liệt kê cả hai): trong danh sách (Tổng kết), nhận diện bằng chỗ nhấn và ngữ cảnh, không bằng màu hay nghĩa đã biết. Trong buổi học thì luôn có nhãn (màn mở đầu phần và nhãn trên thẻ). Từ mới nhấn vào *từ* (từ đậm, nghĩa Ink 500). Nghĩa mới nhấn vào *nghĩa* (nghĩa đậm Ink 950, từ Semibold Ink 600). Ngữ cảnh: tiêu đề nhóm ("2 nghĩa mới của từ đã biết"); nơi không có nhóm theo loại thì thêm chữ "· nghĩa mới" sau nghĩa.
- **Từ ngữ:** "từ" luôn là Word, "nghĩa" luôn là Meaning. Một con số đếm cả hai thì dùng nhãn trung tính ("Học mới"), không gọi là "từ mới".

### 6.5 Các dạng bài tập

| Dạng               | Điểm chính                                                                                                                                     |
| ------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Chọn đáp án        | 3–4 thẻ đáp án                                                                                                                                 |
| Điền vào chỗ trống | Từ được chọn bay vào ô trống; chỗ cũ trong ngân hàng từ để lại ô xám giữ chỗ                                                                   |
| Gõ từ              | Nhãn "Câu trả lời của bạn", ô nhập lớn, có gợi ý theo nấc                                                                                      |
| Xếp chữ            | Ô chữ 54×54; từ dài thì mọi ô thu hẹp đều để cả từ nằm trên một dòng. Vùng trả lời là dòng kẻ; chữ đã dùng để lại ô xám để hàng chữ không nhảy |
| Nối cặp            | Hai cột thẻ cao bằng nhau; cặp đúng khóa màu Green, đang chọn màu Blue                                                                         |
| Sửa lỗi chính tả   | Chạm một ô chữ để mở bàn phím "Thay bằng" trong card; phím cao 50pt, chữ 20pt, card đệm ngang 8pt để phím rộng nhất có thể. Câu cược của Thử thách ghép tranh dùng đúng bàn phím này cho mọi chữ, luôn hiện (phím mờ khi chưa chọn chữ) với "↺ Hoàn tác" ở góc phải hàng nhãn; chữ đã xóa rời khỏi từ |
| Đọc to             | IPA của bản ghi dưới từ (17pt Ink 500). Nút giữa bài tập (5.6) với icon micro; nút phụ "Không thể nói lúc này"                                  |

**Đọc to có chấm điểm (T7b).** Chỉ khi backend chấm điểm; bản ghi chấm trên máy (chỉ đúng/sai, không có điểm) giữ kết quả T7. Sau khi dừng ghi, app gọi API chấm điểm:

- **Đang chấm:** từ ở chỗ đề chuyển Ink 300, có một vệt sáng quét theo hướng đọc (Reduce Motion: đứng yên). Micro ở trạng thái off, dòng hướng dẫn thành "Đang chấm điểm…". Panel không có nút, Syllie lặp thinking. Lỗi hoặc quá thời gian dùng trạng thái "Không chấm được" có sẵn (Thử lại / Bỏ qua).
- **Tổng điểm là thông tin chính:** vòng 176pt (cùng khung với micro, nét 14pt, nền Ink 100) thay chỗ nút micro, số 56pt đếm lên. Dưới vòng, thay dòng hướng dẫn, là tiêu đề theo band của tổng điểm (server gửi, client không tự chia ngưỡng): Excellent! / Good job (Green 700), Almost there (Sun 700), Keep practicing (Coral 700). Vòng cùng màu với tiêu đề.
- **Từ giữ ở chỗ đề**, âm tiết tô màu chữ theo band từng âm (server gửi): good Green 700, poor Coral 600. Màu lan theo hướng đọc sau khi vòng đếm xong. Không ô, không điểm trên từ; IPA vẫn ở dưới từ như lúc ghi. VoiceOver đọc nhóm từng âm ("ci, chưa tốt").
- **Panel đáy chỉ có chi tiết:** một dòng gọn ("Các âm đều tốt" hoặc "Cần luyện: ci, ate") và "Chi tiết ⌄" bên phải, rồi Syllie và nút. Chạm "Chi tiết" mở rộng panel ngay tại chỗ (không mở sheet; panel cao lên như sheet iOS đổi detent: spring `panelExpand`, gần như không vượt quá, cùng một chuyển động khi mở và thu gọn; các dòng không tự trượt mà lộ ra theo mép panel): mỗi âm tiết một dòng 36pt gồm âm (tô màu), IPA, điểm; chạm lại để thu gọn. Nền panel Green 50 khi đạt ("Tiếp tục" Green), Coral 50 khi chưa đạt ("Thử lại" Coral + "Tiếp tục" phụ). Thử lại đưa micro về chỗ vòng điểm và từ về Ink.
- **Lỗi chấm điểm** (mạng, server lỗi, quá thời gian): từ về Ink, IPA giữ nguyên, micro off, dòng trạng thái "Chưa chấm được bản ghi." Panel info Blue 50: "Không kết nối được" + "Bản ghi của bạn vẫn còn. Thử gửi lại nhé.", Syllie idle. "Thử lại" (Ink) gửi lại đúng bản ghi cũ; "Bỏ qua" (phụ). Không có nút ghi lại.
- Backend không gửi điểm theo âm tiết: không tô màu, không có dòng chi tiết. Copy luôn giữ ý luyện nói không ảnh hưởng tiến độ.

### 6.6 Kết quả

- **Một màn cho cả ăn mừng và kết quả** (1.12): Syllie ăn mừng toàn cỡ. Buổi thường dùng ngẫu nhiên một biến thể **ngắn** (tiêu đề hiện gần như ngay, nút từ ~1,6s); **cột mốc** có ba cảnh riêng, không ngẫu nhiên (nút từ ~2,8s): số từ đã học (con số đếm lên theo pháo hoa), học hết Collection (các ô từ gộp thành cúp), mở Tier mới (ánh sáng bung ra thành huy hiệu). Trùng nhiều mốc thì phát mốc hiếm nhất, mốc còn lại thành card dưới hàng tile (`docs/celebration-milestones.md`). Khi Syllie về chỗ, tiêu đề ("Làm tốt lắm" / "Đã ôn xong" / "Buổi học hoàn hảo"), viên "+45 LP", nhóm kết quả (tiêu đề nhóm + hàng tile) và nút lần lượt hiện bên dưới. Không có dòng phụ đếm số và không có card LP: tile đã nói con số, tổng LP ở đầu Trang chủ. Màn thấp hơn nội dung thì phần dưới Syllie cuộn, nút ghim ở đáy. Bấm Continue khi server chưa lưu xong thì người học ở lại câu cuối: nút Continue quay vòng chờ, ✕ bị khoá, không qua màn chờ riêng. Màn kết thúc chỉ mở khi đã biết có mốc hay không, nên chỉ ăn mừng một lần.
- **Tile cho từng phần có số liệu:** Ôn tập "7/9 · nhớ chắc", Học mới "2/4 · nắm ngay" (đếm cả nghĩa mở rộng nên không gọi "Từ mới"; tách "3 từ mới · 1 nghĩa mới" ở đầu khối trong sheet). Tile không có Spot vì màn có Syllie (4.7); tiêu đề tile có icon 16pt không ô nền (4.6), màu 600, mỗi ô một màu để ba ô không lẫn nhau: Ôn tập vòng mũi tên Green, Học mới `sparkles` Sun (tia Sun của Spot từ mới), Nói `mic` Blue (nút micro của bài đọc to); Luyện tập (Ngẫu nhiên, Từ còn yếu) `shuffle` Green, Còn cần luyện `scope` Coral. Ngoại lệ có chủ đích: Sun ở đây không phải LP, Nói ở Từ của tôi vẫn Green. Tile trống thì ẩn. Có ghi âm được chấm thì thêm tile Nói "2/3 · nói đúng". Mỗi tile chỉ có số và chú thích, không có link riêng. Hàng tile có **tiêu đề nhóm** cao 44: eyebrow "Kết quả" canh trái và "Chi tiết ›" (Blue 600) ở cuối hàng, mở sheet từ đầu; chạm tile cũng mở sheet đó, cuộn tới khối của tile. Không đặt link đứng riêng dưới hàng tile (trông lơ lửng), không gộp tile vào một thẻ có vạch ngăn (trông cứng như bảng). Các nhóm yếu hơn chỉ xuất hiện trong sheet chi tiết, không lặp lại trên tile.
- **LP:** chỉ viên "+N LP" dưới tiêu đề. Buổi được 0 LP thì thêm một dòng nhỏ dưới viên giải thích vì sao (mỗi từ chỉ được LP một số lần trong ngày).
- **Mở khoá Tier:** cảnh `unlock`: huy hiệu 104pt trên Syllie, tiêu đề "Bạn vừa mở khóa …" và câu chuyện của Tier ngay dưới. Chỉ khi buổi này còn học hết Collection (cúp được ưu tiên) thì Tier mới là một card dưới hàng tile: huy hiệu Tier 40pt (như card Tier ở Hồ sơ), "Bạn đã mở khoá …" và câu chuyện của Tier. Không có Syllie trong card vì màn đã có Syllie.
- **Nút:** "Xong" (Ink); với Random, Weak hoặc Luyện nói thêm "Luyện tiếp" (viền) bên dưới.
- **Đánh giá buổi học** (1.12c–1.12g; backend FRONTEND_FLOW §13.8): chỉ sau Daily ở chế độ Tự động, vì chỉ ở đó câu trả lời đổi được độ dài buổi. Mọi thứ nằm trong cụm nút ghim ở đáy.
  - Người học tự đánh giá: nút `.plain` "Đánh giá buổi học" dưới "Xong" mở sheet vừa khít: tiêu đề "Đánh giá buổi học", dòng phụ hỏi thẳng "Buổi này nặng hay nhẹ?", ba hàng **Nhẹ · Vừa · Nặng**, mỗi hàng ghi tác dụng ("Buổi sau ngắn hơn"). Một chạm là gửi, sheet đóng, toast báo hệ quả. Đã trả lời thì nút biến mất. Chữ là Nhẹ/Nặng, không Dễ/Khó: server chỉ đổi độ dài buổi.
  - App chủ động hỏi chỉ khi server bảo (response commit có `loadFeedback.ask`, backend FRONTEND_FLOW §13.8), không ngẫu nhiên và không mỗi buổi: server đo dấu hiệu (buổi Daily thứ 2 và thứ 5 ở một thời lượng, buổi dài hơn 1,3 × thời lượng đã chọn, buổi Daily trước bị bỏ giữa chừng, buổi đang bị rút ngắn và đã 5 buổi chưa hỏi), tối đa một lần mỗi 7 ngày, bỏ qua 3 lần thì chỉ hỏi lại khi đổi thời lượng. App không có luật hỏi riêng. Khi đó hàng "Buổi này: Nhẹ · Vừa · Nặng" (chip trắng chia đều) thay nút, ngay trên "Xong"; trả lời xong hàng đổi tại chỗ thành dòng ✓ nói hệ quả, không toast.
  - Câu hệ quả nói đúng điều sẽ xảy ra: Nhẹ không bao giờ vượt thời lượng đã chọn, nên chỉ hứa "dài lại một chút" khi buổi đang bị rút ngắn; Nặng khi đã ngắn nhất chỉ sang 5 phút trong Hồ sơ.
- **Buổi học dùng hết từ mới của Collection** (1.12a): cảnh `complete` có cúp Sun trên đầu Syllie, tiêu đề "Bạn đã học hết …". Hai nút thay "Xong": "Chọn bộ từ khác" (Ink) và "Để sau" (viền). Không có card hoàn thành.
- **Sheet Chi tiết buổi học:**
  - Mỗi khối có thanh tỷ lệ ba mức: blue-600 / blue-300 / sọc blue-300 trên blue-50.
  - Mỗi nhóm có ô màu tương ứng, dòng giải thích và lịch gặp lại.
  - Mỗi từ có nguyên nhân (blue-700) và chi tiết kỹ năng hoặc ngày học.
  - Nhóm mạnh thu gọn sẵn.
  - Khối Học mới: "3 từ mới · 1 nghĩa mới" bên phải eyebrow; nghĩa mở rộng nằm trong nhóm theo kết quả như từ mới; dòng của nó theo quy tắc "Từ mới và nghĩa mới" (6.4): từ Ink 600, dòng phụ "**trở nên** · nghĩa mới".
  - Khối Nói: thanh hai mức (nói đúng / chưa đạt), nhóm Chưa đạt và Nói đúng (đều mở sẵn); mỗi từ có "Điểm N" (blue-700) và tên band như màn chấm điểm. Backend cũ không gửi nhóm: thay bằng dòng "Nói đúng: 2/3 từ". Đã nói thành thạo / Cần luyện lại là nhóm không ô màu, thu gọn sẵn. Dòng cuối: "Phần nói không ảnh hưởng tiến độ học của từ."

### 6.7 Quy tắc nội dung trong bài học

- Không lộ đáp án trước khi bài tập kết thúc. Đáp án chỉ nằm trong panel đáy.
- Âm thanh không tự phát. Ngoại lệ: Thử thách ghép tranh tự đọc từ ở hai câu trọng âm đầu và sau khi trả lời ([daily-challenge.md](../docs/daily-challenge.md) mục 2).
- Mỗi lúc chỉ có một hành động chính.
- Sai không bị phạt về cảm xúc: giọng trung tính, luôn có đường đi tiếp.

---

## 7. Vùng sản phẩm

- **Đăng nhập và đăng ký:**
  - Màn đăng nhập (0.1) chỉ để chọn cách vào: bầu trời của màn Chào (Blue 200 → 100 → 50, mây trắng tan vào nền), Syllie lơ lửng ở giữa, rồi các nút. Không có tiêu đề: nút "Đăng nhập bằng email" đã nói đây là màn gì (VoiceOver vẫn đọc "Đăng nhập"). Không có các từ bay; đó là của riêng màn Chào. Form email là trang con (0.1a), không có Syllie.
  - Ô nhập có nhãn phía trên, nút mắt cho mật khẩu, "Quên mật khẩu?" là link.
  - Nút email Ink, rồi "hoặc tiếp tục với", rồi Apple và Google cạnh nhau: nút viền, chỉ có logo từ file chính thức của mỗi hãng, không đổi màu hay tỉ lệ. Dùng chung ở 0.1 và Tạo tài khoản (0b.8). Lỗi của Apple/Google hiện ngay dưới hai nút.
  - Dòng điều khoản: 12pt Ink 500, link Ink 700 đậm (không Blue, để không nổi hơn link của app).
  - Link "Tạo tài khoản" ghim ở đáy màn hình.
  - Lỗi hiện ngay dưới ô nhập (viền Coral, chữ coral-700 kèm icon), không dùng alert.
  - Tạo tài khoản và đặt lại mật khẩu là trang con có nút quay lại của iOS. Quy tắc mật khẩu hiện trực tiếp (tick Green khi đạt). Ô mã dùng chữ số đơn cách và tự điền mã của iOS.
  - Màn "Kiểm tra email của bạn": Scene phong bì đang bay (4.7), email in đậm.
- **Onboarding** (sau lần đăng nhập đầu): Chào → Trình độ (có thể qua bài kiểm tra) → Bộ từ → Chủ đề → Lịch học → Sẵn sàng. Đã thiết kế, chưa có trong app: Chào → **Bộ từ** → **Trình độ** (bộ theo trình độ) hoặc **Chủ đề** (bộ theo chủ đề) → Lịch học → Sẵn sàng, thanh 3 đoạn: không ai bị hỏi thứ không có tác dụng với bộ mình chọn.
  - **Màn Chào** (0b.2): chỉ một câu chào ("Chào mừng đến với Syll", không phải khẩu hiệu: người học đã tải app rồi; cũng không phải lời Syllie, vì cậu ấy đang mải chơi; từng chữ trượt lên và hiện dần lần lượt, không nảy, rồi đứng yên; chữ chạy xong tấm "hide" mới rung và Syllie mới ló ra, để mắt chỉ theo một thứ mỗi lúc), một nút, một link "Đã có tài khoản? Đăng nhập" (luôn hiện, mở thẳng màn đăng nhập); không dòng phụ, không dòng điều khoản (nằm ở Tạo tài khoản và Đăng nhập). Hình chiếm khoảng hai phần ba màn trên nền trời chuyển sắc Blue 200 → Blue 50 với quầng sáng mềm (không vẽ cụm mây nào phía trên: Syllie là đám mây duy nhất), biển mây trắng ở đáy tan vào phần tiêu đề (ngoại lệ, các bước sau nền trắng): các từ trôi lơ lửng quanh Syllie, và chữ nói gì thì cậu ấy chơi đúng trò đó (trốn sau "hide", nhún trên "bounce", rồi ngủ trên "sleep"); từ đang chơi sáng Blue 500 và hiện nghĩa theo ngôn ngữ hiển thị. Các từ nền có màu pastel bậc 100 (Blue, Green, Coral, Sun; không Grape) chỉ để trang trí, ngoại lệ của riêng màn này; mọi từ, kể cả ba từ để chơi, cùng bồng bềnh quanh chỗ của mình và nảy lên khi Syllie đáp gần đó. Không có gì đi ra từ người Syllie. Giảm chuyển động: một khung đứng yên, Syllie ló ra sau "hide".
  - Mỗi màn một câu hỏi, một hành động chính; nút vô hiệu tới khi đã chọn.
  - Các bước giữa có header chung: nút quay lại tròn và thanh đoạn blue-500 (4 đoạn trong app, 3 theo thiết kế mới), không có chữ "Bước n/4".
  - Lựa chọn một (ngôn ngữ, trình độ, bộ từ) là các dòng trong một card với dấu tick tròn; chủ đề là chip có icon.
  - **Mỗi bộ từ có một cách chia** (backend `organizedBy`, chưa có trong app): dòng bộ từ có mô tả nói bộ dành cho ai ("Hợp với người mới bắt đầu" / "Cần có nền tảng") và đúng một nhãn, chỉ hai loại: "**Theo trình độ** · A1–C2 · 3.480 từ" hoặc "**Theo chủ đề** · 19 chủ đề · 11.950 từ" (TOEIC, Business cũng là theo chủ đề). Không bao giờ viết "CEFR". Bộ theo trình độ đứng đầu, chọn sẵn.
  - Số luôn là **số từ** (Word, không phải nghĩa), không bao giờ "khoảng". Chip chủ đề có số (Ink 400, Blue 500 khi chọn); thanh dưới bước Chủ đề có dòng tổng ("3 chủ đề · 3.130 từ").
  - Bước Chủ đề chỉ ở bộ theo chủ đề: không chọn sẵn, tiêu đề "Bạn cần ôn chủ đề nào?". Chưa chọn gì: nút vô hiệu, dòng trên nút là lời nhắc Ink 500 (không phải lỗi). Gói miễn phí không giới hạn số chủ đề.
  - Onboarding chỉ có phần cốt lõi: không có "Ưu tiên chủ đề" hay "Học lần lượt" (chỉ ở sheet Trọng tâm).
  - Lịch học hỏi **thời lượng**, không hỏi số từ: "Mỗi buổi bạn muốn học khoảng bao lâu?" với ba ô lớn 5 / 10 / 15 phút (nhãn Nhẹ nhàng / Vừa sức / Chăm chỉ; chọn: viền 2pt Blue 500, nền Blue 50), dòng phụ "Syll tự chia thời gian cho từ ôn và từ mới." Không hỏi toggle nghĩa mở rộng.
  - Lịch học: dưới ô thời lượng là card Toggle "Luyện nói" (mặc định tắt). ⓘ cạnh nhãn mở popover "Đọc to từ trong các bài học. Đúng hay sai đều không ảnh hưởng tiến độ học của bạn." Câu này luôn phải có: luyện nói chỉ để tập phát âm. Ở Hồ sơ, "Luyện nói" là dòng Toggle (cùng ⓘ) ngay trong card "Lịch học của bạn", trên "Học thêm nghĩa mới": bật/tắt là lưu ngay, không mở sheet Lịch học, và sheet không có mục này.
  - Trình độ: card "Chưa chắc? Làm bài kiểm tra" đứng đầu, rồi 6 trình độ, mỗi dòng có tên tiếng Việt và một ví dụ làm được gì. Thiết kế mới (chưa có trong app, chỉ ở bộ theo trình độ): tiêu đề "Vốn từ của bạn ở mức nào?", phụ đề "Syll đưa từ ở mức này trở lên trước, rồi mới đến từ dễ hơn."; dòng dưới tên mức là vài chủ đề chính của mức rồi "và N chủ đề khác" (không bao giờ "+N": không nói N cái gì). Chủ đề chính là chủ đề đặc trưng nhất của mức (backend chọn), tối đa 3 tên và 2 dòng kể cả phần đuôi; dài hơn thì bớt tên, phần đuôi không tách giữa hai dòng. Bài kiểm tra là vùng luyện tập (thẻ đáp án có cạnh dày, "Bỏ qua" + "Tiếp"). Kết quả ghi "Trình độ từ vựng của bạn" và một câu nói nó dùng để làm gì: "Từ mới sẽ bắt đầu gần mức B1."
  - **"Trình độ từ vựng"** ở mọi nơi (Sẵn sàng, Trang chủ, Hồ sơ), không phải "Trình độ" hay "Trình độ tiếng Anh": app chỉ đo từ vựng. Không bao giờ viết "Bạn đạt B1".
  - Sẵn sàng: nút quay lại về Lịch học (chưa lưu gì trước bước tài khoản), Syllie đọc qua card kế hoạch (`reviewWatch`) rồi gật đầu "sẵn sàng" một lần (`reviewReady`), tóm tắt là các dòng nhãn / giá trị trong một card (bộ theo trình độ: "Bộ từ · Everyday", "Trình độ từ vựng · B1 · Trung cấp"; bộ theo chủ đề: "Bộ từ · IELTS · 3 chủ đề", không có dòng trình độ; "Từ để học · 3.480 từ"), nút Blue "Học bài đầu tiên".
- **Trang chủ:**
  - Lời chào tách hai dòng: "Chào buổi sáng" (17pt Semibold, ink-500) và tên (26pt Heavy, ink-950) trên một dòng. Tên dài tự thu nhỏ tới 80% rồi cắt "…". Syllie rộng khoảng 88pt bên phải, không có bóng.
  - Card "Bài học hôm nay" chỉ nói buổi học kế tiếp có gì ("10 từ ôn · 5 từ mới") và nút Blue "Bắt đầu". Phần nào bằng 0 thì bỏ, không ghi "0 từ ôn": chỉ "5 từ mới" hoặc "10 từ ôn"; cả hai bằng 0 thì ẩn dòng. Không có thanh tiến độ.
  - Lần tải đầu, card là khung xám (5.7): ba ô, số, nhãn và số phút; nút "Bắt đầu" mờ. Không hiện số tạm rồi đổi. Tải lỗi thì hiện mục tiêu từ mới đã lưu và nút bấm được; tải lại thì giữ số cũ.
  - **Đã học hôm nay** (1.1c, 1.1d): card giữ nguyên hình, chỉ đổi chữ: eyebrow "Buổi tiếp theo", nút Blue "Học thêm" (không phải "Học tiếp", đọc như làm tiếp bài dở). Không thêm dòng "Hôm nay bạn đã học": tem hôm nay ở Hành trình đã nói. Hôm nay đã học = ngày hôm nay của người học có `completed` trong `learning-journey.week.days`; chưa tải được Hành trình thì card như chưa học. Hết từ trong phạm vi thì card giữ tên "Bài học hôm nay". Không chuỗi ngày, không đếm ngược.
  - Chân card có tối đa một dòng. Đã học hôm nay và có từ yếu (`wordStats.needPracticeWords`): "Còn N từ cần luyện thêm" / "Luyện riêng những từ bạn hay sai" (bia Coral), chạm là bắt đầu Từ còn yếu. Ngược lại là dòng chờ ôn bên dưới. Chưa học hôm nay thì không có dòng từ yếu.
  - Dòng phụ 15pt Ink 500 "Khoảng 10 phút · thêm 2 nghĩa mới": thời lượng từ `sessionSize.estimatedMinutes` ở cả hai chế độ (0 thì bỏ), luôn là "Khoảng", không đồng hồ; nghĩa mở rộng chỉ ở dòng phụ, không vào tiêu đề.
  - Thử thách (Match Madness) tạm ẩn.
  - **Card Thử thách ghép tranh** (10.0 và 10.0a trong `ui-mockup.html`): ngay dưới card Bài học hôm nay, cách 16pt. Một hàng: bức đang ghép 64pt, tên, một dòng việc tiếp theo (14pt: Semibold Ink 950 khi làm được ngay, Ink 600 khi phải học thêm), một dòng mảnh tranh (13pt Semibold Sun 800), dấu ›. Cả card bấm được, không có nút. Không chấm đỏ, đếm ngược, chuỗi ngày.
    - Ẩn đến khi người học xong buổi học đầu tiên; sau đó luôn hiện.
    - Dòng mảnh tranh đếm trong bức hiện tại ("Mảnh tranh: 9/15"). Đủ bộ thì hình là 4 bức ghép ô vuông, và một câu Sun 800 "Bạn đã sưu tập đủ bộ tranh năm 2027" thay cả hai dòng.
    - Chưa đủ từ: "Học thêm N từ để mở", không dấu ›, không bấm được. Lần tải đầu: khung xám. Tải lỗi mà không có dữ liệu cũ: ẩn card.
  - **Thử thách ghép tranh** (luồng 10; mới có bản thử trong Practice Lab). Chữ trên màn hình gọi là "lượt", không gọi là "đề" và không đánh số.
    - Từ Trang chủ, màn chính (10.1) được push như mọi trang của Trang chủ (back hệ thống, ẩn tab bar); vào lượt chơi thì ẩn thanh điều hướng và tắt vuốt back. Từ Hồ sơ và Lab vẫn phủ toàn màn với ✕.
    - Màn chính (10.1) có hai phần: card lượt chơi (bức đang ghép 190pt, tình trạng lượt, luật) và khối xem trước Bộ sưu tập (4 ô bo 16, "Xem tất cả"). Nút ghim ở đáy. Cách chọn từ chỉ nằm trong popover ⓘ.
    - Bộ sưu tập (10.16): từ màn chính của trò chơi là sheet toàn màn (✕), từ Hồ sơ là màn riêng có nút quay lại; hai cột ô 163pt bo 20, luôn đủ 12 ô. Nhãn dưới ô: tên tranh khi đã ghép (14pt Bold Ink 950, tối đa 2 dòng), "5/8 mảnh" (Sun 800), "8 mảnh" (Ink 500). Chỉ bức đã ghép bấm được: mở phòng tranh (10.17–10.17c, `PuzzleGalleryView`), màn duy nhất không nằm trên nền canvas. Tường ngà `galleryWall` (ngoài năm ramp, chỉ màn này; trắng sang ngà là bước chuyển nhẹ, không bao giờ là phòng tối), mỗi lúc một bức trong `GalleryFrame` (nẹp đen mờ 10pt có độ dày, mat trắng giấy 26pt, đường cắt vát 2pt, tranh lùi sau mép mat, bóng ấm hai lớp), `GalleryLabel` kiểu biển bảo tàng (rộng tối thiểu 208pt, giãn theo tên tranh tới hết bề ngang khung, hai dòng cùng cao ở mọi bức: tên tranh 16pt Semibold Italic, rồi "Bức 3/12 · 5 mảnh" 13pt Ink 600; không gạch ngang, không bóng mềm, chỉ bóng sát 1pt; góc vuông, chữ căn trái, dưới mép phải khung), chấm vị trí là dấu hiệu vuốt duy nhất. Không vẽ phòng, không có đèn. Lưu là tranh trơn, chia sẻ là tranh trong khung kèm biển tên. Từ bộ thứ hai: hàng chip năm (`SelectChip`, bộ đã đủ mang cúp) dưới tiêu đề, mới nhất được chọn khi mở, mỗi lúc một bộ, không có "Tất cả" (10.16). Khối xem trước dùng lại ở Hồ sơ, dưới card Tier, khi đã ghép ít nhất một mảnh (10.19).
    - Mảnh úp: Sun 300, viền và cạnh dày Sun 600; chỉ thấy hình dáng, không thấy tranh. Khung ghép 342pt, ô trống Ink 50 viền Ink 300. Khay Ink 50 bo 20, tối đa 3 mảnh cùng tỉ lệ. Khớp thì mảnh lật lên. Sai thì bật về khay, không màu đỏ; ô gợi ý sau 3 lần sai: Sun 100 viền Sun 600.
    - Đã đủ bộ: màn chính (10.1f) là poster 12 bức, nền Sun 50, viền 2pt Sun 400, không có luật chơi. Lúc vừa đủ có màn chúc mừng liệt kê 12 bức (10.14e).
    - Màn giữ hay cược (10.12) có nền Sun 50, không dùng nền tối. Không bao giờ cho biết số chữ sai. Ở câu cược, mảnh đang cược (pill Sun 100) thay chỗ 3 mạng.
    - Ghép xong một bức (10.13f): pháo giấy, không có Syllie (cậu ấy bay ngang sẽ che bức tranh vừa ghép).
    - Hết mạng ở lần chơi đầu (10.8a): sheet vừa khít (`FittedSheet`) mở ngay trên câu cuối, sau khi đáp án đúng đã hiện: Syllie phản ứng 120pt, tiêu đề, một dòng nói chơi lại chặng nào, nút quảng cáo rồi "Để sau" bên dưới. Không đếm ngược, không ép; vuốt xuống là "Để sau" → kết quả (10.14a), vẫn còn lời mời. Màn kết quả không có mảnh (10.14a–c): Syllie 120pt trên tiêu đề, `oopsSquish` khi hết mạng, `oopsSlip` khi thua cược, chạy một lần rồi về idle.
  - Khi số từ chờ ôn vượt ngưỡng, card Bài học hôm nay có thêm một dòng dưới đường kẻ: "Còn N từ khác chờ ôn" / "Ôn riêng 10 từ, không có từ mới" (N = số từ đến hạn trừ phần bài học đã lấy). Chạm để bắt đầu buổi chỉ ôn. Không đặt thành card riêng tên "Ôn thêm": tách khỏi bài học thì không đọc được mục đích.
  - **Đã học hết Collection:** card Bài học hôm nay nói thẳng trạng thái (icon cúp nền sun-50, "Bạn đã học hết …", một dòng hướng dẫn), nút Blue "Ôn N từ" (không có từ đến hạn thì "Luyện tập") và nút viền "Chọn bộ từ khác". Không hiện "Ôn thêm". Khối Đang học: dòng dưới thanh tiến độ đổi thành pill "Hoàn thành" kèm tổng số từ. Chỉ hết các Topic đang chọn thì nút viền là "Chọn thêm chủ đề".
  - Khối "Đang học": tiến độ Collection, rồi tối đa 3 hàng ("Xem tất cả (N)" mở tại chỗ; "Xem tất cả" luôn là dòng cuối, không hàng nào đứng sau nó); mọi thanh tiến độ dùng màu dấu của Collection. Bộ theo chủ đề: các Topic. Bộ theo trình độ (chưa có trong app): các **mức**, ba mức bắt đầu từ trình độ của người học (ở C1, C2: ba mức cuối), mở rộng là cả sáu A1 → C2; hàng mức có badge mức trung tính (Ink 100), tên, thanh, "đã học / tổng" và mũi tên. Chạm một mức mở ba chủ đề của mức đó (thụt vào thẳng với tên mức) và "Xem cả N chủ đề của B1 ›" mở sheet chỉ để xem; một mức mở một lúc. Dòng tên Collection chỉ có chấm màu và tên (tên dài thu nhỏ tới 80% rồi cắt "…"); số từ "128 / 600 từ" nằm dưới thanh.
  - Dưới tên Collection là dòng chỉ để đọc (14pt Ink 500, chưa có trong app). Bộ theo trình độ: "Trình độ từ vựng B1"; có ưu tiên chủ đề thì thêm một dòng "Ưu tiên Travel và 1 chủ đề khác", luôn một hàng (tên cắt "…", phần đuôi không bị cắt), chỉ tính chủ đề còn từ. Bộ theo chủ đề không có dòng trình độ; học lần lượt thì "Đang học Environment & climate change · tiếp theo Technology & the internet" (xuống dòng khi dài; Topic có số thứ tự, chủ đề đang học đứng đầu). Không có hàng bấm riêng: "Đổi" ở tiêu đề mở sheet Trọng tâm. Ba Topic hiện trước là ba Topic vừa có từ mới gần nhất.
  - **Chủ đề ưu tiên học hết** (4b.6b) và **tự sang chủ đề sau** (học lần lượt, 4b.11a): không hỏi, không sheet; card Bài học hôm nay có một dòng Green 50 ("Đã học hết Travel. Từ mới giờ đến từ các chủ đề khác." / "Đã học hết … Giờ sang …") đến khi bắt đầu buổi kế tiếp.
  - "N cái khác" luôn viết bằng chữ ("và 7 chủ đề khác", "và 21 từ khác"), không bao giờ "+N" trơ: người học phải biết N đếm cái gì.
  - Khối "Hành trình của bạn" (sau Đang học, chỉ là lịch sử): link "Xem chi tiết" bên phải tiêu đề (cả card cũng bấm được), không có dấu ›. Dòng đầu "Tuần này · 23–29/11" nói thời gian cho cả card. Dưới là "2/3 ngày học" (số lớn duy nhất, nhãn cùng dòng) rồi thẻ tem; dưới đường kẻ là "+24 từ mới" (cỡ nhỏ hơn) và tên các từ mới nhất ("resilient, meticulous, ambiguous và 21 từ khác", tối đa 2 dòng; tuần chưa có từ: "Chưa có từ mới"). Ngày học đứng trước vì gắn với mục tiêu tuần và khối Đang học ngay trên đã đếm từ. Tem luôn một hàng, tối đa 56pt, từ 5 ô trở lên thì thu nhỏ: số ô = số ngày học người học chọn (không phải 7 ngày, nên ngày nghỉ theo kế hoạch không bao giờ trông như bị bỏ lỡ), mỗi ngày có học một tem cùng nét với illustration `stamps-small` (giấy Blue 200, viền là một đường bao liền có lỗ tròn khoét vào, răng đều nhau và mỗi góc là một răng đủ; khung tranh Blue 700 với một nhành lá một màu Blue 200), thứ của ngày đó chữ trắng dưới nhành lá, không có dấu ✓, đặt thẳng, không phong cảnh (mặt trời trên đồi trông trẻ con và giống icon ảnh trống); tem vẽ bằng code vì mang dữ liệu; ô trống là chỗ dán răng cưa Ink 100 như trang sổ tem (`stampbook`), không viền đứt; tem vượt mục tiêu cùng tranh, màu Green (giấy Green 200, khung Green 700); đủ mục tiêu thì dấu bưu điện tròn Green "ĐÃ ĐẠT" (hai vòng, một dải ngang mang chữ, SYLL ở trên, nhành lá ở dưới, bốn vạch sóng, nghiêng 12°) ở góc trên bên phải card, ngang dòng số, không chiếm chỗ của tem. Mục tiêu đếm ngày học, không đếm buổi. Chưa học bao giờ: "Hành trình bắt đầu từ một từ". Lỗi chỉ là một dòng "Chưa tải được hành trình · Thử lại", không hiện số 0 giả và không chặn Bài học hôm nay.
- **Từ của tôi:**
  - Card thống kê có thứ bậc: "Từ đã học" là số chính (30pt) bên trái; "Cần luyện thêm" và "Nói thành thạo" là tập con của nó nên nhỏ hơn (19pt), xếp chồng bên phải, số thẳng cột. Cột trái chỉ rộng vừa nội dung, phần còn lại cho cột phải; nhãn dài thì xuống dòng, không cắt "…".
  - Khối Luyện tập: Từ còn yếu và Luyện nói bắt đầu ngay, nên là hai ô cạnh nhau cao bằng nhau, nút Blue sát đáy ô (giãn hết bề ngang ô) để hai nút luôn thẳng hàng. Nút Luyện nói có icon micro, chữ "Nói ngay"; nút Từ còn yếu là "Luyện ngay". Luyện tập ngẫu nhiên là một dòng có › bên dưới vì còn bước chọn nguồn từ. Không có từ yếu thì ô đó nói rõ ("Không có từ nào cần luyện") và nút "Luyện ngay" vẫn hiện nhưng vô hiệu.
  - Không đặt nút cạnh tiêu đề trong một dòng: tiêu đề bị ép xuống dòng ở ngôn ngữ dài và các dòng nhấp nhô.
  - Danh sách từ: từ đậm, IPA ở dòng dưới (chỉ khi mọi nghĩa của từ, kể cả nghĩa chưa học, đọc giống nhau), chấm xanh lá cho số nghĩa đã học.
  - **Từ bạn đã thêm** (sheet): mỗi từ một dòng, các nghĩa đã thêm nối bằng "; ". Chạm dòng mở Chi tiết từ; nút ⋯ với từ một nghĩa mở thẳng Menu gốc của iOS (Sửa, Khôi phục bản gốc, Xóa); với từ nhiều nghĩa mở sheet hành động: một card, mỗi nghĩa là một dòng (pill "Đã sửa" nếu đã sửa) với nút ⋯ là Menu đó, dưới card là link Coral "Xóa tất cả nghĩa". Xóa hỏi bằng ConfirmSheet: "Xóa tất cả nghĩa của “…”?" khi xóa hết, "Xóa nghĩa này?" khi từ còn nghĩa khác, "Xóa từ này?" khi là nghĩa cuối.
- **Chi tiết từ:** mỗi nghĩa là một card mở/đóng, mở được nhiều card cùng lúc (loa dưới từ theo card vừa mở gần nhất). Card mở có hai phần, chia bằng `CardDivider`: nội dung của từ (Định nghĩa, Ví dụ kèm bản dịch, link báo lỗi) rồi tiến độ của bạn (Trí nhớ, Phát âm, ngày học).
  - Card nghĩa đóng: tên nghĩa chiếm cả bề ngang, bên phải chỉ có mũi tên (căn giữa phần đầu card); không đánh số. Từ đọc khác nhau: IPA + loa một dòng riêng ngay dưới nghĩa. Dưới cùng là hàng pill. Mỗi nghĩa có đúng một pill trạng thái: Chưa học (ink) · Đã học (green, ✓) · Cần luyện lại (coral, trả lời sai lần gần nhất, định nghĩa của Từ yếu). Pill thấy được cả khi card đóng; chỉ là chữ, không bấm được, không có dòng giải thích (không chen vào nội dung từ). Không đặt "Cần luyện lại" trong khối Trí nhớ: nó đo thứ khác độ nhớ. Pill mức CEFR của nghĩa (5.4) đứng **sau** pill trạng thái (trạng thái là thứ người học tìm, mức là thông tin tra cứu), ở mọi bộ, để người học thấy vì sao nghĩa C2 chưa được dạy. Không có pill nào cạnh mũi tên: nhãn trạng thái dài nhất (es "Necesita práctica") không được ép tên nghĩa (chưa có trong app).
  - IPA và audio thuộc từng nghĩa. Mọi nghĩa đọc giống nhau thì IPA và loa nằm dưới từ, một lần.
  - Các nghĩa đọc khác nhau (lead /liːd/, /led/) thì dưới từ không có IPA hay loa. Mỗi card có IPA và loa tròn blue-50 ngay dưới nghĩa, hiện cả khi thu gọn. Loa là nút riêng, chạm vào không mở/đóng card.
  - Nghĩa chưa học của một từ đã biết: card mở có nút viền nhỏ "+ Học nghĩa này" (cả chiều ngang card). Chạm thì pill thành "Buổi tới" (đồng hồ, Blue 50 / Blue 700), nút biến mất, không toast.
  - Mỗi nghĩa đang mở có link "Báo lỗi nội dung" (ink muted, icon cờ) ngay sau Ví dụ, trên đường chia, tức là ngay dưới thứ nó báo; nghĩa đang hiện bản người học tự sửa thì không có. Card đóng không có cờ.
- **Hành trình học tập** (trang con từ Trang chủ, chỉ là lịch sử, không bắt đầu gì): tiêu đề lớn, ngay dưới là segmented Tuần / Tháng / Tất cả (mặc định Tháng) nằm ngoài mọi card vì nó lọc cả trang, rồi dòng "Theo dõi từ …" (13pt Ink 500); tiêu đề mỗi phần ghi kỳ đang chọn. Mọi khối giữ cùng hình dạng ở cả ba kỳ, chỉ đổi giá trị; không vẽ gì theo từng ngày hay từng tuần ngoài số cột có trần (xem 3.11).
  - **Vốn từ của bạn:** số chính là tổng vốn từ ("2.418 từ", 34pt ExtraBold), dưới là "**+128** từ mới tháng này · **+13** nghĩa mới" (nghĩa mới = `newMeanings − newWords`, 0 thì bỏ). Cột số từ mới theo khoảng: Tuần → mỗi ngày, Tháng → mỗi tuần, Tất cả → mỗi tháng tới 24 tháng, rồi mỗi quý, rồi mỗi năm. Cột Blue 300, khoảng đang diễn ra Blue 500; khoảng không học là gạch 4pt Ink 200, ngày chưa tới chỉ có nhãn. Trục y bên trái: số nguyên từ 0, bước tròn 1 / 2 / 5 × 10ⁿ, tối đa 4 bước (12pt Ink 500), lưới ngang 1pt Ink 100, vạch 0 Ink 200. Không có số trên đỉnh cột: chạm một cột (vùng chạm cao hết biểu đồ) thì cột thành Blue 700 và nhãn nền Ink 800 "**+40 từ** · 16/11 – 22/11" hiện ở dải 32pt luôn chừa sẵn phía trên, nên không che cột và không đẩy trang; chạm lại để ẩn, đổi kỳ thì bỏ chọn. VoiceOver đọc từng cột. Tất cả: 5–8 cột theo tháng thì cách một cột một nhãn, trên 8 cột chỉ ghi năm ở cột đầu mỗi năm. Không dùng đường cộng dồn (luôn đi lên, không nói gì riêng).
  - **Từ mới [kỳ]** ("+N" bên phải tiêu đề): tối đa 11 ô từ mới nhất (thường 3 hàng) (ô từ viền 2pt Ink 200, cạnh dày 4pt, chỉ có từ); còn nữa thì ô phẳng "+N" (Ink 100) cuối hàng và link "Xem tất cả N từ ›"; đủ trên card thì link "Xem nghĩa ›". Chạm ô mở Chi tiết từ. Không có thanh ghép, màu hay dòng theo chủ đề trên trang.
  - **Sheet mọi từ của kỳ** (detent lớn): hàng chip lọc cuộn ngang ("Tất cả N", rồi chủ đề nhiều từ trước; icon chủ đề tô `topics.color` đậm thêm 25% là chỗ duy nhất có màu chủ đề; chip chọn là `.chip.on` chung). Bảng từ (cột từ 96pt, nghĩa đã học trong kỳ nối " · ", tối đa 2 dòng; không có tiến độ nghĩa: đó là trạng thái hiện tại của từ, xem ở Chi tiết từ) nhóm theo thời gian (Tuần → ngày, Tháng → tuần, Tất cả → tháng): mỗi nhóm một card, nhãn ngoài card phía trên (ô lịch 28pt, khoảng ngày 17pt Bold, "+N từ"), dính khi cuộn. Mặc định mọi nhóm mở; chạm nhãn để đóng/mở một nhóm, không lưu.
  - **Hoạt động [kỳ]:** một card ba điểm nhấn, mỗi dòng một hình 48×44 (tem, cúp, thẻ trên vòng lặp) và một câu (17pt Bold + 14pt Ink 500): "13 ngày học · 3/4 tuần đạt mục tiêu", "Ngày chăm nhất: 5 buổi · 18 thg 11" (chỉ khi ngày đó vượt số buổi thường gặp nhất của kỳ), "Ôn lại 86 từ · trong 26 buổi học" (từ khác nhau; một buổi = một lần tới Tổng kết, chuỗi Daily là 1). Dòng không có gì để nói thì ẩn; không còn dòng nào thì một câu nhẹ.
  - **Trống:** người học mới → một card giải thích thay cả trang; kỳ trống khi đã có lịch sử → vốn từ vẫn hiện, cột là gạch, Từ mới và Hoạt động mỗi phần một dòng nhẹ, không số 0 to, không nút học.
- **Báo lỗi nội dung** (sheet vừa nội dung): tiêu đề "Báo lỗi nội dung", từ hoặc câu hỏi bên dưới, "Bạn thấy vấn đề gì?" là một card các lý do với dấu tick tròn (chọn một, không chọn sẵn), ô "Chi tiết bổ sung (không bắt buộc)" (bắt buộc với Vấn đề khác, tối đa 500 ký tự), nút Ink "Gửi báo cáo"; không có nút "Hủy" (✕ ở đầu sheet là lối ra, mờ khi đang gửi). Gửi xong: đóng sheet, toast "Đã gửi báo cáo. Cảm ơn bạn!", bài học giữ nguyên. Lỗi hiện dưới ô, giữ nháp. "Đáp án của tôi đáng lẽ được chấp nhận" chỉ có sau khi đáp án bị chấm sai.
- **Luyện tập ngẫu nhiên:** các nguồn từ nằm thẳng trên màn (không sheet), một card với dấu tick tròn, mặc định Tất cả từ đã học. Chọn một Collection thì Topic mở ra ngay dưới dòng đó, trong cùng card, kèm nhãn "Chủ đề · 2/6".
- **Hồ sơ:** Tier, LP và tiến độ lên Tier kế gộp trong một card dưới tên. Thanh tiến độ mang màu của Tier hiện tại (màu viền huy hiệu bên cạnh); chưa có Tier thì Sun 500. Chạm ảnh đại diện hay "Sửa" mở cùng sheet tên và ảnh.
  - Lịch học: "Mỗi buổi học · Khoảng 10 phút" (Theo thời gian) hoặc "· 10 từ mới" (Theo số từ); "Từ ôn / buổi" và "Tự cân bằng ôn và từ mới" chỉ ở Theo số từ. Toggle "Học thêm nghĩa mới" (lưu ngay, ⓘ) ở cả hai.
  - Sheet Sửa lịch học: segmented "Theo thời gian / Theo số từ" (không trộn "Tự động" vào hàng số). Theo thời gian: ba ô 5 / 10 / 15 phút. Theo số từ: stepper từ mới mỗi buổi, rồi "Từ ôn / buổi". Không có toggle "Học thêm nghĩa mới" trong sheet: như "Luyện nói", nó chỉ là dòng Toggle trên card Hồ sơ, lưu ngay.
  - Các sheet Trình độ / Trọng tâm / Lịch học: "Lưu thay đổi" thành "Đang lưu…" (không vuốt đóng được) cho tới khi có kết quả. Thành công: sheet đóng, toast thành công (5.8). Lỗi: sheet ở lại, lỗi Coral ngay trên nút, giữ nguyên những gì đã chọn.
  - Khối "Trọng tâm của bạn" (thay "Trình độ của bạn" và các chip chủ đề; chưa có trong app): dòng bộ từ kèm nhãn loại bộ; bộ theo trình độ thêm hàng "Trình độ từ vựng · B1 ›" (mở trang Trình độ) và, khi có, "Ưu tiên Travel và 1 chủ đề khác"; bộ theo chủ đề không có hàng trình độ. "Sửa" mở sheet Trọng tâm.
- **Phạm vi học và trình độ từ vựng** (Luồng 4b trong `ui-mockup.html`, đặc tả `docs/scope-and-level-proposal.md`; chưa có trong app). Mỗi bộ từ có **một cách chia**, ghi trên dòng của bộ: **theo trình độ** (Everyday: chọn trình độ, học cả bộ; chủ đề nằm bên trong từng mức) hoặc **theo chủ đề** (IELTS, TOEIC, Business: chọn chủ đề; trình độ không có tác dụng, cả ở backend, nên không hiện ở đâu). Phần mở rộng ("Ưu tiên chủ đề", "Học lần lượt") chỉ nằm trong sheet Trọng tâm, mặc định tắt, không có trong onboarding. Chế độ "Đúng mức tôi chọn" hoãn lại.
  - **Sheet Trọng tâm:** chip bộ từ, dưới chip một dòng nhãn của bộ đang chọn ("**Theo trình độ** · A1–C2 · 3.480 từ"); đổi bộ thì dòng này đổi cùng phần bên dưới. Bộ theo trình độ: phần "Trình độ" (một hàng "Trình độ từ vựng · B1 ›", đẩy sang trang Trình độ trong sheet) rồi "Ưu tiên chủ đề". Bộ theo chủ đề: hàng "Thứ tự học" rồi phần "Chủ đề" (chip có số từ, không chọn sẵn). Chuyển sang bộ theo trình độ khi chưa từng có trình độ: hàng "Chọn trình độ" (Blue 600), nút Lưu khoá, dòng trên nút "Chọn trình độ để lưu".
  - **Trang Trình độ:** câu "Syll đưa từ ở mức này trở lên trước, rồi mới đến từ dễ hơn.", bài kiểm tra, A1–C2 chọn một (dòng chủ đề chính như onboarding). Không card bằng chứng, không gợi ý đổi trình độ. Lưu xong: toast "Từ mới sẽ gần mức B2 từ buổi sau".
  - **Ưu tiên chủ đề** (bộ theo trình độ): chip chủ đề, không chip nào chọn sẵn, câu luôn hiện "Không bắt buộc. Chủ đề bạn chọn đến trước, rồi đến các từ khác." Ưu tiên, không lọc: không bao giờ có trạng thái hết từ vì ưu tiên. Không giới hạn số chủ đề, không link "Chọn tất cả"; chọn hết thì dòng trên nút "Ưu tiên cả 12 chủ đề: thứ tự như không ưu tiên." Chủ đề ưu tiên đã học hết: chip vẫn chọn, có ✓ và "đã học hết" thay số.
  - **Học lần lượt** (bộ theo chủ đề): một hàng "Thứ tự học ›" trên các chip (dưới chip sẽ bị đẩy khỏi màn), ghi cách đang dùng ("Xen kẽ các chủ đề · Từ thông dụng trước" hoặc "Lần lượt từng chủ đề · Trước hết: …"); dưới hai chủ đề hàng vẫn ở đó nhưng mờ, ghi "Chọn từ 2 chủ đề để sắp xếp". Chạm đẩy sang trang Thứ tự học: hai cách đều có tên và mô tả (không dùng công tắc), chọn "Lần lượt" thì danh sách kéo-thả hiện ngay dưới (5.9). Lần lượt: chip có số thứ tự. Tự chuyển chủ đề, không hỏi.
- **Cài đặt:** nhóm thành card; chỉ giữ dòng phụ có nghĩa; bỏ dòng không chọn được.
- **Xếp hạng:**
  - Segmented control của iOS.
  - Dòng của bạn nền blue-50 kèm pill "Bạn"; top 1 số hạng màu Sun.
  - Chưa có báo cáo người chơi: dòng không có nút ⋯.
- **Thêm từ:** một sheet, các bước Nhập → Đang tra → Kết quả → Đã thêm, cùng Sửa, Tìm nghĩa khác, Không phải từ.
  - Kết quả cho thêm nhiều nghĩa một lần: mỗi nghĩa là một card chọn được (dấu tick tròn, đang chọn viền blue-500 nền blue-50), nhóm theo loại từ. Nghĩa đầu được chọn sẵn; nghĩa đã có trong lộ trình hoặc đã học thì không chọn được. Từ hai nghĩa chọn được trở lên: link "Chọn tất cả" ⇄ "Bỏ chọn tất cả" cạnh tiêu đề. Không có nhãn "Do AI tạo" hay "Do AI dịch".
  - Card mở ra hiện Định nghĩa, Ví dụ và link "Sửa nghĩa này"; mở được nhiều card cùng lúc. Nút chính đếm số nghĩa đã chọn ("Thêm 2 nghĩa"). "Tìm nghĩa khác" là link dưới danh sách.
  - IPA và loa theo quy tắc của Chi tiết từ: mọi nghĩa đọc giống nhau thì nằm dưới từ, một lần; đọc khác nhau thì mỗi card có dòng IPA + loa riêng dưới nghĩa (loa nền trắng trên card đang chọn).
  - Sửa: từ được tô trong câu ví dụ luôn là từ đang thêm, tự tô, không có bước chọn từ. Câu ví dụ không còn từ đó thì báo lỗi ngay dưới ô và chưa cho lưu.

- **Premium và gói miễn phí** (Luồng 6 trong `ui-mockup.html`):
  - **Màu nhận diện Premium:** khối Grape (ramp riêng, chỉ dùng cho Premium), Sun 400 làm điểm lấp lánh (vương miện, nút Premium), một gradient chữ ký Grape 500 → Coral 400 (`PremiumGradient.accent`) cho chữ "Premium". Nền pha màu (`PremiumGradient.wash`): Grape 100 → Grape 50 → Coral 100, chéo, ở độ đậm đầy đủ.
  - **Nút Premium** (`ActionButtonStyle.Kind.premium`): Sun 400, nhãn một màu Sun 900 (chữ và vương miện đứng trước), cạnh dày Sun 600, không gradient, không lấp lánh. Chỉ dùng cho Premium: lối vào (Trang chủ hết từ miễn phí, card nâng cấp trên Hồ sơ) và nút ghim đáy của paywall. Không nút nào khác màu Sun. Link mở paywall (đọc to, Trọng tâm) là chữ Grape 600 kèm vương miện.
  - **Paywall là màn sản phẩm duy nhất được nhiều màu sắc** (ngoài Năm học của bạn, ở dưới, nơi mỗi trang chỉ một ramp) (bố cục paywall của Brilliant, chất liệu của Syll: chữ SF, card 2pt). Không serif, không Syllie, không pill khuyến mãi tối. Sheet lớn, hai bước trong một NavigationStack: bước 2 được push, quay lại bằng nút back hệ thống hoặc vuốt từ cạnh, ✕ trên thanh điều hướng trong suốt; trên cùng là wash Premium mờ dần về trắng trước bảng/gói. Chỉ nút Premium ghim đáy.
  - Key visual: rương thẻ từ nắp hé (illustration `chest-peek`, §4.7): rương Grape nhìn 3/4, đai và ổ khóa Sun, ba thẻ từ trắng mép Grape nhô ra khỏi khe nắp, một tia Sun. Trang trí, VoiceOver bỏ qua.
  - Bước 1 (so sánh): eyebrow "Syll Premium" Grape 700, tiêu đề h-display "… với / Premium" (`PremiumWord`: gradient chữ ký + dải sáng quét như nút "Bắt đầu"; Reduce Motion: không quét), một dòng theo giới hạn vừa gặp, rồi bảng. Bảng xếp **từ có đến không**: quyền lợi gói Miễn phí cũng có (✓) ở trên, rồi những gì chỉ Premium có (✕); trong nhóm ✕, giới hạn vừa gặp đứng đầu, chữ đậm, kèm mức miễn phí. Cột Miễn phí là dải Ink 50 bo góc trên, thiếu là ✕ trắng trên tròn Ink 200. Cột Premium cao hơn, khối Grape 500 phẳng (không cạnh dày), chữ "Premium" trắng, lòng trắng bo 13pt. Mọi tick (cả cột Miễn phí) là tròn Grape 500 phẳng, tick trắng. Nút: "Xem các gói".
  - Bước 2 (chọn gói, 6.2): rương nhỏ (72pt), tiêu đề "Chọn gói Premium" (Premium tô gradient), "Học không giới hạn. Hủy bất cứ lúc nào." Server chọn gói và thứ tự (`features.appStorePaywall`, tối đa bốn: Hằng năm chọn sẵn, 6 tháng, Hằng tháng, rồi dòng "Hoặc trả một lần" và Trọn đời). **Mỗi gói một hàng** để thấy hết không cần cuộn: tick bên trái, tên và một dòng chi tiết ("399.000 ₫ / năm", "Thanh toán mỗi tháng", "Không gia hạn"), giá/tháng bên phải (Trọn đời: giá, dưới là "một lần"). Gói đang chọn nền Grape 50, viền 2pt Grape 500, tick Grape; gói khác trắng viền 2pt Ink 200, vòng tròn trống. Gói 6 tháng đứng ngay dưới gói năm để so giá/tháng trực tiếp; nó không có pill. Dùng thử là pill Grape 100 chữ Grape 800 (không Green). Mức tiết kiệm thật là pill Coral 500 chữ trắng vắt trên mép hàng gói năm, chỉ ở đó. Giá, tiền tệ và thời gian dùng thử luôn lấy từ App Store. Điều khoản gia hạn (nhắc Trọn đời là mua một lần), khôi phục, "Có mã?", Điều khoản, Chính sách nằm trong nội dung. Nút ghim đổi theo gói: "Bắt đầu dùng thử miễn phí", "Đăng ký", "Mua trọn đời", "Nhận ưu đãi".
  - **Ưu đãi khi chạm giới hạn** (6.2b): thay bước 1 khi paywall mở vì hết từ miễn phí, trong lúc `limitOffer` còn hạn và App Store cho Apple ID này giá năm đầu; tự mở một lần sau buổi học làm chạm giới hạn. Một gói duy nhất: "Hằng năm · năm đầu", giá năm đầu to, giá năm thường gạch ngang (giá thật sẽ trả từ năm thứ hai), "Chỉ … / tháng", dòng "Từ năm thứ hai: … / năm". Hạn ghi bằng giờ thật ("Ưu đãi đến 21:30, thứ Năm 10 thg 12"), không đếm ngược. "Xem các gói khác" mở bước 2, nơi gói ưu đãi đứng ở chỗ gói năm (một gói không có hai giá).
  - Không bịa nội dung marketing: không "Phổ biến nhất", không khuyến mãi giả, không đồng hồ đếm ngược. Pill chỉ hiện khi có mức tiết kiệm thật; giá gạch ngang chỉ là giá người học thật sự trả nếu không có ưu đãi.
  - Paywall tự đóng khi server xác nhận Premium. Lỗi hiện dưới nội dung, không dùng alert.
  - Lượt miễn phí đếm theo **từ**; nghĩa mới của từ đã biết không tốn lượt. Hết lượt: card Bài học hôm nay vẫn có ôn và nghĩa mới ("10 từ ôn · 2 nghĩa mới · khoảng 7 phút", nút Blue "Bắt đầu"), chỉ từ mới bị khóa.
  - Giới hạn hiện ở nơi người học gặp nó, không chặn trước. Gói miễn phí không giới hạn số chủ đề (đã chốt; app và backend còn giới hạn, xem `docs/scope-and-level-proposal.md` 5.1).
  - **Chip bị khóa** (`TopicChip.isLocked`): khi đã đủ giới hạn, chip chưa chọn mờ 40% như control bị vô hiệu nhưng vẫn chạm được, chạm mở paywall với giới hạn đó đứng đầu. Chỉ dùng cho bộ từ vựng: gói miễn phí giữ bộ lưu đầu tiên, sheet Trọng tâm khóa các bộ khác (Onboarding không khóa). Bảng so sánh có dòng "Mọi bộ từ vựng" (Miễn phí: 1 bộ); chạm bộ bị khóa đưa dòng này lên đầu nhóm ✕. Hết từ miễn phí: card Bài học hôm nay như khi học hết Collection, nhưng icon là vương miện Grape 600 nền Grape 50, chữ "Premium" trong câu tô gradient; nút Blue ôn tập và nút Premium "Dùng Premium".
  - Bản ghi chấm trên máy giữ kết quả đúng/sai, thêm link Grape "Nhận điểm phát âm với Premium" dưới micro. Luyện nói vẫn không ảnh hưởng tiến độ.
  - Premium hết thời lượng chấm phát âm (6.5a): chấm trên máy như gói miễn phí nhưng không có link Premium; dưới micro là dòng trạng thái thường "Bạn đã dùng hết thời lượng chấm phát âm đến <ngày>. Lượt đọc này được kiểm tra trên máy." Không chặn, không mở paywall.
  - Xem chủ động: sheet "Gói của bạn" (6.6b) có card "Chấm phát âm" dưới card thông tin, gồm "Còn n/m phút", thanh Grape 500 trên rãnh Ink 100 theo phần còn lại và dòng "Đặt lại <ngày>"; hết phút (6.6c) thì dòng phụ nói lượt đọc được kiểm tra trên máy đến ngày đó.
  - **Hồ sơ:** khối tài khoản chỉ có tên và "Sửa" (không pill gói). Ngay dưới là khối gói, hiện một lần:
    - Chưa Premium (6.6): card nâng cấp nền wash Premium, viền 2pt Grape 200, huy hiệu tròn Grape 500 có vương miện Sun 400 trước tiêu đề Ink, một dòng quyền lợi Ink 700, số từ miễn phí đã dùng với thanh Grape 500 trên rãnh trắng, nút Premium "Nâng cấp Premium" (thao tác duy nhất). Không khối Grape đặc (quá gắt cho Hồ sơ). Không nút đóng.
    - Premium (6.6a): card trạng thái một dòng, nền Grape 50 trơn (không Coral), viền 2pt Grape 200, huy hiệu Premium, chữ "Premium" Ink, ngày gia hạn/hết hạn, dấu ›. Chạm mở sheet "Gói của bạn" (6.6b): card thông tin (gói, gia hạn hoặc hết hạn, giá App Store), một dòng về hủy trong App Store, link "Khôi phục giao dịch" và "Nhập mã", nút viền "Quản lý gói đăng ký" ghim đáy. Premium do mã đổi: "Hết hạn", không giá, không nút quản lý.
  - **Cài đặt không có Premium:** Cài đặt chỉ giữ thiết lập của app.
  - Quảng cáo (chỉ gói miễn phí): toàn màn hình, sau mỗi N buổi học (server cấu hình), chỉ khi quay về Trang chủ sau màn Tổng kết. Không bao giờ trong buổi học, lúc mở app, hay chồng lên bước tiếp theo người học vừa chọn.
  - Giọng văn: nói rõ giới hạn và lợi ích, không dọa mất dữ liệu, không đếm ngược, không ép mua.

- **Năm học của bạn** (Year in Review, đề xuất; Luồng 11 trong `ui-mockup.html`, nội dung ở `year-in-review.md`):
  - Một chuỗi trang toàn màn mở từ một card trên Trang chủ (1/12–31/1). Bộ năm Y đếm kỳ 1/12 năm Y−1 – 30/11 năm Y, chốt sổ trước khi mùa mở nên số không bao giờ đổi; kỳ in dưới năm trên bìa, dưới tên bộ trên ảnh chia sẻ và trong Album tem. Biểu đồ tháng chạy từ tháng 12 đến tháng 11, năm dương lịch ghi dưới trục. Khái niệm là cuốn sổ tem của năm: dùng lại tem, dấu bưu điện và thẻ tem tuần, không mượn hình của app khác.
  - **Ngoại lệ 60·30·10:** mỗi trang được phủ cả màn bằng **một** ramp, chọn theo nghĩa của nó ở 4.1: Blue cho từ vựng, vé hành trình (từ đầu tiên và mới nhất) và giờ học, Green cho ôn tập và phát âm, Sun 400 cho LP, tường ngà của phòng tranh cho tranh ghép, trắng cho các trang còn lại. Coral chỉ ở khoảnh khắc quên của trang từ lội ngược dòng, rồi chuyển sang Green. Không Grape, không nền tối.
  - Trang tự chạy theo thời lượng của từng trang (đủ để xem chuyển động và đọc); giữ ngón tay để dừng; chạm 2/3 phải: trang sau, 1/3 trái: trang trước. Không tự chạy khi bật VoiceOver, khi app ở nền, và ở trang chia sẻ cuối. Một hàng như `FlowHeader`: ✕ ở đầu, thanh đoạn (đoạn hiện tại đầy dần) ở giữa, nút loa ở cuối; ✕ và loa là nút tròn hệ thống như mọi màn không có thanh điều hướng (`SystemBarButtonLabel`: Liquid Glass từ iOS 26, nút tròn Ink 100 trước đó), vì nền phủ màu và tranh cần nút có nền riêng (tắt / bật nhạc nền và âm nhấn của luồng, nhớ cho lần sau; tắt thì loa gạch chéo). Nhạc nền ambient: tôn trọng nút gạt im lặng, không chen vào âm thanh người dùng đang nghe, không phát khi bật VoiceOver.
  - Mỗi trang một số chính (72–88pt ExtraBold, thu nhỏ khi 5–6 chữ số), một hình từ dữ liệu, một hoặc hai câu. Chuyển động chạy mỗi lần mở trang, đi qua `MotionCoordinator`; giảm chuyển động thì trang hiện ngay ở trạng thái cuối, số không chạy.
  - **Hình chính là con số:** khi một trang có hình chuyển động cho một số lượng, số chạy theo hình chứ không đếm riêng (11.3: quãng đường đếm theo máy bay giấy trên vé; 11.6: số từ ôn nhảy theo từng thẻ chia xuống chồng, năm lớn thì tuốt nhanh, chồng tối đa 18 thẻ). Không vẽ vài vật tượng trưng cạnh một số lớn: người xem sẽ đọc là "vài từ".
  - Syllie chỉ ở trang mở đầu (chào). Không có trang hỏi mục tiêu năm sau: luồng chỉ nhìn lại năm đang xem.
  - Card lối vào trên Trang chủ (11.0) là card duy nhất được phá quy ước card của app, học cách Wrapped làm card: mảng hình học lớn tương phản cắt tràn mép (vòng tròn có vòng đồng tâm như dấu bưu điện, hai cung ở đáy), năm cỡ rất lớn, sticker cắt dán xoay lệch (từ mới, ngày học, từ lội ngược dòng), vân hạt giấy, nút viên trắng có nút tròn đen. Nền là ảnh của đợt phát hành (`tools/year_review_backgrounds.py`); chữ, số, sticker và nút là code trên cùng lưới 342 × 320, card giữ tỉ lệ đó trên mọi máy. Chỉ ramp của Syll, không Grape. Chỉ trong mùa, luôn dưới Bài học hôm nay, tĩnh.
  - Trang không có dữ liệu thì bỏ, không có trang trống (3.11, 3.12).
  - **Album tem** (Hồ sơ, 11.A1–11.A3): khối ngay dưới Bộ sưu tập tranh, chỉ khi có ít nhất một bộ: dải giấy album ngà với tối đa 3 tem lớn mới nhất (mỗi tem đúng đợt phát hành của năm nó) rồi "+N". Trang Album: mỗi năm một dòng (ảnh bộ tem thu nhỏ, năm, hai số), mới nhất trên. Một năm: sheet toàn màn, bộ tem cỡ thật, nút Ink "Xem lại năm …", dưới là cặp Chia sẻ / Lưu ảnh.
  - **Qua các năm:** mỗi năm một đợt phát hành (`year-in-review.md` §6). Khung và nghĩa màu của dữ liệu giữ nguyên; màu của đợt chỉ ở bìa, card Trang chủ và bộ tem; hoa văn, dáng tem, kiểu biểu đồ, chuyển động và dấu bưu điện đổi theo đợt.
  - Ảnh chia sẻ là bộ tem kỷ niệm của năm trên trang album màu ngà (`galleryWall`): tem lớn răng cưa nền dệt từ các từ người học đã học, tem nhỏ theo nghĩa màu (Ink ngày học, Sun chủ đề, Green từ lội ngược dòng), dấu bưu điện mực Ink 800. Họa tiết trên tem là hình khắc một màu như nhành lá của tem tuần, lấy từ dữ liệu (icon của chủ đề, không vẽ riêng từng chủ đề); không dùng tranh nhiều màu trên tem. Ảnh xuất ra là một vật thể nên được có bóng nhẹ, khác card trong app.

**Giọng văn:** rõ, ngắn, tôn trọng người đọc. Không reo hò, không gây áp lực.

---

## 8. Chuyển động, âm thanh, rung

Mọi chuyển động đi qua `MotionCoordinator`. Khi bật Reduce Motion: chuyển màn hình thành mờ dần, bỏ phóng to thu nhỏ, chuyển động bay, hiệu ứng lắc và pháo giấy.

| Khoảnh khắc                    | Thời lượng                                     |
| ------------------------------ | ---------------------------------------------- |
| Nhấn (lún xuống bằng cạnh dày) | 120ms                                          |
| Đổi trạng thái                 | khoảng 240ms                                   |
| Từ hoặc chữ bay vào ô          | khoảng 220ms                                   |
| Panel phản hồi xuất hiện       | khoảng 360ms, từ dưới lên                      |
| Chuyển bước                    | 360ms                                          |
| Hình ở màn mở đầu phần         | 0,9s một lần, từ lúc màn trượt vào xong; Reduce Motion: hình tĩnh (6.1) |
| Syllie ở màn Sẵn sàng          | 0,3s sau khi màn bắt đầu trượt vào (lúc đã gần dừng) thì đọc card kế hoạch bên dưới (`reviewWatch`, một vòng 1,6s), rồi gật một lần (`reviewReady`, 1,05s), rồi idle; Reduce Motion: chỉ tư thế gật (0b.7) |
| Hình C1, Đã đổi mã, Kiểm tra email | một lần khi màn vào: 1,4s, 1,2s, 0,9s (4.7) |
| Ô từ ở màn mở đầu phần         | bắt đầu sau hình 400ms, cách nhau 60ms, ô cuối không quá 500ms (6.1) |
| Đếm phần vừa xong              | mỗi ô bay 300ms, cách nhau 90ms, cả đoạn khoảng 1,5s (6.1) |
| Thanh tiến độ                  | 400ms                                          |
| Vệt sáng của khung đang tải    | 1,2s, lặp lại mỗi 1,6s (5.7)                   |
| Lắc khi sai                    | 400ms, chỉ ở Chọn đáp án và Nối cặp            |
| Mở app                         | Syllie liếc sang, nhìn lại, nảy nhẹ (0,9s), còn chờ tải thì bay lên gần mép trên và lượn ở đó giữa các vệt gió Ink mờ, rồi từ đúng chỗ đó phóng khỏi màn (khoảng 0,4s; tải xong ngay thì phóng từ giữa màn, khoảng 0,6s); bay xong màn đầu mới hiện. Giảm chuyển động: Syllie đứng yên rồi mờ đi |
| Ăn mừng cuối buổi              | Syllie bay vào, pháo giấy theo nhịp của Syllie |
| Pháo giấy bung (`ConfettiBurst`) | khoảnh khắc thắng (thắng cược, ghép xong một bức, kết quả Challenge): hai ống bắn chéo lên từ hai góc dưới, mỗi ống phủ nửa màn của mình, mất đà gần đỉnh rồi rơi; khoảng 5s |
| Mưa confetti (`.rain`)         | ăn mừng kéo dài (đủ 12 bức, dịp lớn sau này): bắn xuống từ trên mép màn; khoảng 4s |
| Cả hai bản pháo giấy           | lực cản và trọng lực thật (vận tốc chỉ dần về tốc độ rơi 230–360pt/s, không chậm rồi nhanh lại), một lần (lặp chỉ khi màn cần), tự rơi hết không tắt ngang; màu Sun, Coral, Blue, Green, không Grape; không phải pháo hoa (nền trắng); Reduce Motion: không có |

- **Rung:** ba loại (lựa chọn, đúng, sai), người dùng tắt được trong Cài đặt.
- **Âm thanh hiệu ứng:** chỉ trong vùng luyện tập.

---

## 9. Checklist khi thiết kế màn hình mới

**Mọi màn hình**

- [ ] Thuộc vùng nào? Đã lấy cảm hứng đúng nguồn mà không sao chép?
- [ ] Thành phần hệ thống có đang dùng bản iOS gốc không?
- [ ] Tỷ lệ 60 trắng · 30 Ink · 10 nhấn? Card có nền trắng (không nền Ink, không pastel tràn lan)?
- [ ] Khối bám grid 4 cột, lề 24 (màn luyện tập 16); khoảng cách chỉ dùng 4 · 8 · 12 · 16 · 24 · 32 (xem 4.3)?
- [ ] Hành động phụ nằm dưới nút chính, trợ giúp cho bài nằm trên (xem 5.1)?
- [ ] Card viền 2pt, không shadow? Cạnh dày chỉ có ở nút và thẻ đáp án?
- [ ] Mọi dòng chữ đều có nghĩa, không lặp thông tin?
- [ ] Đủ khoảng thở, không nhồi nhét?
- [ ] Ổn với tên dài, nhãn tiếng Việt dài và cỡ chữ lớn?
- [ ] Không có dấu "." xanh cuối tiêu đề?
- [ ] Có phương án Reduce Motion? Vùng chạm từ 44pt?
- [ ] Đã xem với không có dữ liệu, ít dữ liệu và dữ liệu cực lớn (xem 3.11), ở mọi kỳ của bộ lọc?
- [ ] Chờ nội dung thì có khung xám đúng hình nội dung, không phải vòng quay (xem 5.7)?
- [ ] Người học lần đầu thấy màn này có hiểu ngay mà không phải đoán, so sánh hay nhớ quy luật nào không (xem 3.12)?

**Vùng luyện tập**

- [ ] Một câu hỏi, một đề (chữ hoặc loa), một hành động chính?
- [ ] Panel đáy đủ trạng thái: gợi ý, xem đáp án, đúng, sai còn lượt, hết lượt?
- [ ] Không lộ đáp án trước khi kết thúc?

**Vùng sản phẩm**

- [ ] Một hành động chính?
- [ ] Màn trống, xong hoặc lỗi có Scene theo 4.7? Illustration vẽ đồ vật học từ, đúng ramp mang nghĩa, không chữ giao diện?
- [ ] Mũi tên › chỉ ở chỗ chạm được?
