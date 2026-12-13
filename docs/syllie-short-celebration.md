# Syllie ăn mừng ngắn cuối buổi học

Bản giao việc cho phiên làm trong Rive (Rive MCP). Viết ngày 13/12/2026.

**Việc cần làm trước:** dựng **một** biến thể ngắn, `rise` ("Trồi lên"), trong một **artboard mới** tên `CelebrateShort`, rồi dừng lại để xem trong Rive editor. Cho tới khi `rise` được duyệt: không sửa `CelebrateV2` hay bất kỳ artboard cũ nào, không ghi đè `syllie.riv` trong repo, không sửa code app, không dựng hai biến thể còn lại.

**Trạng thái (13/12/2026): đã chốt và dùng trong app.** Buổi thường chọn ngẫu nhiên một bản ngắn: `rise`, `closeup`, `swoop`, `dropSoft` (rơi từ trên, lún nhẹ một nhịp), `swoopWind` (`swoop` với gió thổi suốt, không vòng sóng). Cột mốc (số từ, học hết Collection, Tier mới) có ba cảnh riêng thay cho năm bản dài: `docs/celebration-milestones.md`. Các timeline ngắn chạy ở tốc độ 0,7 vì bản đầu (1,1s) quá nhanh: nổ màu 0,33s, bắt đầu co 1,28s, về chỗ 1,57s; số khung ở mục 4–5 là khung trên timeline. Phần dưới là bản giao việc ban đầu, giữ để tham khảo.

## 1. Vấn đề

Buổi học nào cũng kết thúc bằng một màn diễn dài. Tiêu đề, LP, các ô kết quả và nút đều đợi Syllie diễn xong (`CelebrationVariant.landing` trong `Syll/Features/Practice/Results/SessionCelebrationView.swift`).

| Biến thể | Nổ màu | Tiêu đề hiện | Nút bắt đầu hiện |
|---|---|---|---|
| `puff` | 1,0s | 2,8s | 3,4s |
| `fireworks` | 2,1s | 3,0s | 3,6s |
| `flip` | 2,2s | 2,3s | 2,9s |
| `loop` | 2,6s | 2,6s | 3,2s |
| `bounce` | 2,5s | 2,8s | 3,4s |

Học hết cả Collection cũng dùng đúng các màn diễn này, chỉ thêm cúp và tia sáng, nên cột mốc không nổi bật hơn buổi thường.

## 2. Học được gì từ Duolingo

Đo từ một bản quay màn hình (buổi 94%, ~56 hình/giây), tính từ lúc màn ăn mừng bắt đầu vẽ. Mới có một mẫu, chưa phân tích âm thanh.

| Thời điểm | Diễn biến |
|---|---|
| 0s | Dải màu quét ngang |
| 0,07s | Nhân vật lao vào, tiêu đề hiện cùng lúc |
| 0,35s | Vào đúng dáng, to đến mức bị cắt ở mép màn hình |
| 0,35–0,9s | Gần như giữ nguyên dáng, chỉ chân và vệt gió chuyển động |
| 0,9–1,05s | Co nhanh về cỡ thường, nền màu biến mất |
| 1,55–1,9s | Nút hiện dần, không đợi số liệu |
| 1,55–3,6s | Ba ô kết quả lần lượt đếm số |

Rút ra:

- Cao trào nằm **ở đầu**, không có dạo đầu.
- **Một dáng, một ý.** Cảm giác nhanh đến từ nền và cú đổi cỡ, không từ động tác phức tạp.
- Cú co từ rất to về cỡ thường chính là chuyển cảnh sang kết quả.

Chỉ học nhịp. Không chép dải màu chéo, dáng bay ngang giơ tay, hay hai tiêu đề nối nhau.

## 3. Chia bậc (đề xuất)

| Bậc | Khi nào | Hoạt ảnh |
|---|---|---|
| Thường | Đa số buổi | Một trong ba bản ngắn: `rise`, `closeup`, `swoop` |
| Hoàn hảo | Không sai câu nào | Bản ngắn, thêm vương miện |
| Cột mốc | Học hết Collection, mở Tier mới | 5 màn diễn hiện có |

5 timeline cũ **giữ nguyên**, không tua nhanh: cú lộn 2 giây nén còn 1 giây sẽ cuống, và nhạc của chúng viết theo từng khung hình.

## 4. Nhịp chung của bản ngắn

Khung hình tính ở 60 hình/giây; kiểm tra fps của timeline cũ trước khi đặt key.

| Khung | Giây | Việc xảy ra |
|---|---|---|
| 0–6 | 0–0,1 | Syllie bắt đầu ập vào ngay, không có khung trống. App hiện tiêu đề ở 0,1s |
| 6–20 | 0,1–0,33 | Tới dáng lớn, vượt quá một chút rồi về |
| 20–54 | 0,33–0,9 | **Giữ dáng lớn.** Chỉ thùy rung trễ, thân thở nhẹ, vòng sóng lan |
| 54–66 | 0,9–1,1 | Co nhanh về vị trí nghỉ, nảy nhẹ một lần |
| từ 66 | từ 1,1 | Vào đoạn lắc lư, giống `hold` của `CelebrateV2`. Nút bấm được từ ~1,2s |

## 5. `rise`: Trồi lên (làm trước)

Syllie bật lên từ mép dưới màn hình, to và vui, rồi co về chỗ của mình.

Các số dưới đây là điểm bắt đầu, chỉnh theo mắt:

| Khung | Thân | Mắt, thùy | Hiệu ứng |
|---|---|---|---|
| 0 | Dưới mép màn hình, phần đỉnh đã chớm thấy. Kéo dài: scaleX ~0,8, scaleY ~1,25 so với cỡ lớn | Mắt mở to, thùy bị kéo xuống dưới | Không có |
| 0–14 | Lao lên, chậm dần | Thùy trễ 2–3 khung | Vòng sóng đầu tiên bung ra ở ~f10 |
| 14 | Cao hơn đích ~20 pt, phồng: scaleX ~1,08, scaleY ~0,95 | Mắt chuyển sang cười híp | 10–14 hạt màu tỏa tròn |
| 20 | Dáng lớn: **gấp ~1,7 lần cỡ nghỉ**, tâm ở khoảng y 235, cao ~370 pt | Thùy vượt quá rồi bật về | Vòng sóng thứ hai, nhạt hơn |
| 20–54 | Thở nhẹ ±2%, nghiêng ±2° | Thùy rung tắt dần | Hạt rơi chậm và tan trước f54 |
| 54–62 | Co nhanh về cỡ nghỉ, hơi bẹp khi tới: scaleX ~1,06, scaleY ~0,94 | Thùy bạt ngược hướng co | Nền và vòng sóng mờ hết |
| 66 | Đúng tư thế nghỉ | Tư thế nghỉ | Sạch |

**Bố cục.** Artboard 390×844, vẽ từ đỉnh màn hình. Cỡ nghỉ: tâm ở y 230, cao ~220 pt. Tiêu đề SwiftUI nằm từ y 364 khi nghỉ; trong nhịp lớn nó sẽ nằm thấp hơn (~y 450) rồi trượt về 364 cùng cú co. Vì vậy ở nhịp lớn, Syllie không xuống dưới y ~430. Chữ không nằm trong Rive.

**Màu.** Nền trắng. Vòng sóng và mảng nền dùng tông rất nhạt: Blue 50 `#EEF3FD`, Blue 100 `#DCE6FB`. Hạt dùng lại màu của các biến thể hiện có. Không dùng Grape (chỉ dành cho Premium). Không phủ màu rực cả màn.

## 6. Hai biến thể sau

Chỉ làm khi `rise` đã được duyệt, cùng nhịp ở mục 4:

- **`closeup` (Áp sát):** gương mặt lao về phía màn hình, mắt cười híp, rồi lùi về chỗ.
- **`swoop` (Lướt vào):** bay từ bên cạnh, thân nghiêng, thùy bạt về sau; có thể dùng lại vệt gió của `fx_wind`.

## 7. Làm trong Rive

File trên cloud tên **"syllie"** (trước đây là "inky", còn thêm các artboard Periwinkle không dùng), bản xuất trong repo là `Syll/Resources/Animations/syllie.riv`.

### Artboard cũ: chỉ đọc

Đọc để lấy kích thước, tư thế nghỉ, màu hạt và cách chuyển sang `hold`. Không sửa, không đổi tên:

- Artboard, state machine và view model đều tên `CelebrateV2`.
- View model: `variant` (enum `CelebrateVariant`: puff, fireworks, flip, loop, bounce), `kind` (enum `CelebrateKind`: session, collection), `perfect` (bool), `play` (trigger).
- Các timeline thấy trong file: `v1_puff`, `v2_fireworks`, `v3_flip`, `v4_loop`, `v5_bounce`, `fx_confetti`, `fx_wind`, `perfect_crown`, `crown_wait`, `crown_sway`, `collection_trophy`, `rays_spin`, `celebrate_v2_face`, `hold`.

### Artboard mới: `CelebrateShort`

1. Đọc cấu trúc `CelebrateV2`: state machine, các layer, artboard lồng bên trong, và vương miện được canh giờ chung hay riêng theo từng biến thể (có timeline `crown_wait`).
2. Tạo artboard `CelebrateShort`, 390×844, đánh dấu Component. Nhân bản `CelebrateV2` rồi bỏ phần thừa, hoặc dựng mới nếu nhân bản kéo theo liên kết tới bản cũ.
3. State machine `CelebrateShort` và view model **riêng** `CelebrateShort`: `variant` (enum **mới** `CelebrateShortVariant`, trước mắt chỉ có `rise`), `perfect` (bool), `play` (trigger). Không thêm giá trị vào enum `CelebrateVariant`, vì enum đó thuộc về bản cũ. Không cần `kind`: học hết Collection dùng màn diễn dài.
4. **Cẩn thận với artboard lồng.** Nếu Syllie bên trong là một instance của artboard `Syllie`, sửa hình hay timeline của nó sẽ đổi mọi nơi đang dùng. Cần nét mặt hay chuyển động thùy mới thì nhân bản phần Syllie đó thành bản riêng cho `CelebrateShort`.
5. Dựng timeline `rise` và đoạn `hold`. Vương miện (khi `perfect`) nên rơi sau cú co, khoảng 1,2s.
6. Xem `rise` với `perfect` bật và tắt, rồi mở `CelebrateV2` xác nhận không có gì thay đổi. Dừng lại chờ duyệt.

Quy tắc bắt buộc:

- Syllie **không có tay, chân** hay chi nào. Biểu cảm chỉ bằng thân, mắt, thùy và chuyển động.
- Syllie không phải mực: không giọt mực, vệt mực.
- Khung đầu key **mọi** thuộc tính mà timeline dùng; khung cuối key đủ tư thế nghỉ (x/y/xoay/scale của thân, mắt, góc mắt, đỉnh thùy) và độ mờ 0 cho hiệu ứng. Thiếu key sẽ để sót dáng khi chuyển cảnh hoặc phát lại.
- App đặt giá trị view model **trước** khi state machine chạy; chuyển cảnh từ Entry phải đọc được `variant`.
- Rive chỉ xuất artboard được đánh dấu Component.
- Dùng Syllie đen (V1), không dùng các artboard màu Periwinkle (`SyllieV2`, `LoadingV2`, `CelebrateChallengeV2`, `CelebrateSessionV2`, `HomeSyllieV2`). `CelebrateV2` tuy có đuôi V2 nhưng là bản đen, dùng làm mẫu được.

### Xuất file: chỉ sau khi được duyệt

Bản tải về tên `inky.riv`, lưu đè thành `Syll/Resources/Animations/syllie.riv`, rồi tạo lại bản cho mockup:

```sh
printf 'window.SYLLIE_RIV="%s";\n' "$(base64 -i Syll/Resources/Animations/syllie.riv)" > design/ui-design-mockup/syllie-riv.js
```

## 8. Khi nào `rise` đạt

- Nhìn thấy Syllie ngay từ khung đầu, không có khoảng trắng.
- Tắt tiếng và chỉ xem một lần vẫn thấy rõ: ập vào → vui → về chỗ.
- Ở dáng lớn không bị rối: một dáng, một nhóm hiệu ứng.
- Cú co dứt khoát, không như thu nhỏ từ từ.
- Đoạn nối sang lắc lư không giật.
- Xem 5 lần liên tiếp không thấy phiền.

## 9. Sau khi duyệt nhịp: phần code (đề xuất)

Nên giữ `CelebrateShort` là artboard riêng cả sau khi duyệt, không gộp vào `CelebrateV2`: hai bậc tách hẳn, sửa bên này không ảnh hưởng bên kia. App chưa phát `rise` cho tới khi có các thay đổi này.

- `CelebrateV2Player` đang ghi cứng tên artboard và state machine `CelebrateV2`, và luôn đặt `kind`. Cần chọn artboard theo bậc; với `CelebrateShort` không đặt `kind`.
- `CelebrationVariant`: thêm `rise`, chia nhóm ngắn và nhóm cột mốc; `next()` chọn trong nhóm theo bậc, để bản ngắn không lọt vào lượt chọn của cột mốc. Cột mốc: `kind == .collection` hoặc `effort?.celebratedTierUp != nil`.
- `SessionCelebrationView`: bản ngắn hiện tiêu đề ở 0,1s tại vị trí thấp rồi trượt về 364 ở 0,9s; LP, các ô và nút hiện từ ~1,1s. Hiện tại mọi thứ gắn chung vào một cờ `showsCopy`, cần tách làm hai. Chạm để bỏ qua và Reduce Motion vẫn giữ.
- Âm thanh: `celebrate_rise`, ~1,2s, dựng bằng `design/sounds/celebration.py`. Theo quy tắc ở `design/sounds/README.md`, hợp âm chính rơi đúng khung nổ màu (~f14). Thiếu file này thì `soundtrack` trỏ vào âm thanh không tồn tại.
- `SylliePreviewView` (Settings → Syllie animations → Results) tự hiện biến thể mới vì dùng `allCases`; đây là chỗ xem thử.
- Cập nhật `design/ui-design-mockup/ui-mockup.html` (flow "Syllie ăn mừng · biến thể", `VARIANTS`), `design/DESIGN_SYSTEM.md`, `docs/syll/02_FRONTEND.md` và `CLAUDE.md`.
