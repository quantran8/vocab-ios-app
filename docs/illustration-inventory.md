# Illustration: danh sách màn hình

Danh sách các chỗ dùng Spot và Scene theo [DESIGN_SYSTEM.md §4.7](../design/DESIGN_SYSTEM.md), lấy từ code hiện tại. Mỗi dòng ghi đồ vật đề xuất, ramp chính, và hình làm gì khi không có, có ít hoặc có rất nhiều dữ liệu (§3.11).

Nguyên tắc chung cho dữ liệu:

- **Scene chỉ xuất hiện khi màn không có gì để hiện** (trống, xong, lỗi). Có dù chỉ một mục dữ liệu là Scene biến mất, nội dung thay chỗ nó.
- **Scene chỉ có đồ vật, không có Syllie** (§4.7).
- **Spot không đổi theo số lượng.** 1 hay 1.284 dùng cùng một hình; con số nằm dưới hình và phải chứa được 5 chữ số.
- Màn có bộ lọc kỳ (Journey Tuần/Tháng/Tất cả): một kỳ trống khi tài khoản đã có dữ liệu **không** hiện Scene, các khối giữ nguyên dáng với số 0 (§3.11). Scene chỉ dành cho tài khoản chưa có gì.

## Spot

| # | Màn / chỗ | Hiện giờ | Đồ vật đề xuất | Ramp | Không có dữ liệu | Ít | Rất nhiều |
|---|---|---|---|---|---|---|---|
| S1 | Home, Daily card: phần **Từ ôn** | chữ + số | Chùm thẻ học trắng xòe quanh khoen, mép xanh, `ringcards-spot` | Green | Phần 0 từ thì bỏ cả cột (người học mới chỉ thấy từ mới) | 1 từ: cùng hình, số "1" | 1.284: cùng hình, số 5 chữ số không xuống dòng |
| S2 | Home, Daily card: phần **Từ mới** | chữ + số | Thùng mở, một thẻ bật ra, tia Sun | Blue | Bỏ cột khi 0 (chỉ còn ôn, hoặc hết từ) | 1 từ | 40 từ |
| S3 | Home, Daily card: phần **Nghĩa mới** | chữ + số | Thẻ quen, thẻ nghĩa mới rút ra từ phía sau, tia Sun, `newmeaning-spot` | Blue (nhấn Sun) | Bỏ cột khi 0 | 1 nghĩa | 15 nghĩa |
| S4 | Home, Daily card: **hết từ trong phạm vi** | `IconBadge` trophy | Hũ chữ đầy, nắp đóng (bản nhỏ của Scene C1) | Sun | — (chính nó là trạng thái "không còn từ mới") | Còn vài từ ôn: Spot + dòng ôn bên dưới | Còn 3.200 từ chờ ôn: như trên, số lớn nằm ở dòng ôn |
| S5 | Từ của tôi: ô **Weak Words** | `IconBadge` scope, Coral | Trang vở kẻ dòng gấp góc, vết sửa Coral, bút chì đang viết, `weakcard-spot` | Coral | 0 từ cần luyện: giữ Spot, phụ đề "No words need practice", không nút | 1 từ | Không hiện số trên ô, hình không đổi |
| S6 | Từ của tôi: ô **Speaking Practice** | `IconBadge` mic, Green | Micro để bàn đủ giá và đế, viền nút xanh (bật), `mic-spot` | Green | Chưa có từ học: vẫn hiện, bấm vào ra Scene E2 | — | — |
| S7 | Home, thẻ Journey: **chưa có ngày học** | `IconBadge` đường đi | Sổ tem mở, các ô tem răng cưa còn trống, con tem đầu tiên nằm trên trang, `stampbook-spot` | Sun | Spot + "Your journey starts with one word" | 1 ngày: không Spot, `StampCard` 1 tem | Không Spot |
| S8 | Hồ sơ: thẻ Tier; dòng bảng xếp hạng | `IconBadge` SF Symbol tạm | Bộ huy hiệu Tier `tier-0-spot` … `tier-7-spot` (DESIGN_SYSTEM 4.7): sách mở khắc chìm, khung và màu theo bậc | Bảng màu Tier | "No Tier yet": khiên trống `tier-0-spot` | Huy hiệu của Tier hiện tại, 40pt trên thẻ, 24pt cạnh tên | Tier của server chưa biết: lấy theo cấp, tối đa Tier 7 |

Không đổi sang Spot: dòng "Random Practice" và dòng "Extra review" (là dòng danh sách, giữ icon theo §4.6), icon chủ đề, badge Premium (crown, Grape) và mọi icon trong Cài đặt.

## Scene

### Trống

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Không có dữ liệu | Ít | Rất nhiều |
|---|---|---|---|---|---|---|---|
| E1 | **Từ của tôi**, chưa có từ (`MyWordsView.emptyState`) | `IconBadge` book | Thùng giấy mở trống, `box` | Blue | Scene + "No words yet" + link "Manage added" | 1 từ: không Scene, thống kê + danh sách 1 dòng | 5.000 từ: không Scene |
| E2 | **Buổi luyện không có gì** (`PracticeSessionView .empty`: Weak, Review only, nguồn đã lọc, Daily) | `StatusScreen` chỉ chữ | Xấp thẻ xếp gọn trên khoen, `ringcards-neat` | Green | Scene + câu theo từng loại | — (có từ là vào buổi học) | — |
| E3 | Như E2, **Speaking chưa cho phép micro** | `StatusScreen` chỉ chữ | Micro để bàn không dây, viền nút đỏ và nút bị nhấn lún (tắt tiếng), `mic-off` | Coral | Scene + "Allow microphone access…" | — | — |
| E4 | **Từ đã thêm** (sheet "Manage added") trống | chỉ chữ | Phong bì mở, một thẻ trắng, `envelope-open` | Blue | Scene nhỏ (160pt) + "Words you add will collect here." | 1 từ: không Scene | Không Scene |
| E5 | **Learning Journey**, tài khoản chưa có gì | `IconBadge` trong card | Sổ tem mở, ô tem trống, con tem đầu tiên (bản lớn của S7), `stampbook` | Sun | Scene thay card trống | 1 ngày, 1 từ: không Scene, các khối có số nhỏ | Nhiều năm: không Scene. Một kỳ trống (vd. Tuần này) khi đã có dữ liệu: không Scene, khối giữ dáng với số 0 |
| E6 | **Xếp hạng**, chưa tham gia bảng | chữ + nút "Join the leaderboard" | Bục ba bậc còn trống, `podium` | Sun | Scene + nút tham gia | Một mình trên bảng: không Scene, hiện bảng 1 dòng | 10.000 người: không Scene |
| E7 | **Xếp hạng**, bảng chưa mở (`RANKING_ENABLED` tắt) | chữ | Bục ba bậc phủ khăn, thẻ treo Sun, `podium-covered` | Sun | Scene + "The leaderboard opens soon…" | — | — |
| E8 | **Bài kiểm tra trình độ chưa sẵn sàng** | `StatusScreen` chỉ chữ | Dùng lại E2 | Green | Scene + "Choose the level that feels closest…" | — | — |

### Xong

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Ghi chú dữ liệu |
|---|---|---|---|---|---|
| C1 | **Đã học hết từ mới ở đây** (`PracticeSessionView`, scope exhausted) | `StatusScreen` chỉ chữ | Hũ chữ đầy, nắp đóng, tia Sun | Sun | Không phụ thuộc số lượng. Tên chủ đề dài (Focus nhiều chủ đề) nằm ở chữ, không ở hình |
| C2 | **Đã dùng hết từ miễn phí** (free limit) | `StatusScreen` chỉ chữ | Dùng lại C1 (đã gom đủ), nút Premium bên dưới | Sun | Không dùng Grape trong hình; Grape chỉ ở nút Premium |

### Lỗi

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Ghi chú |
|---|---|---|---|---|---|
| X1 | **Mọi lỗi mạng/server toàn màn** dùng `StatusScreen`: không tải được tài khoản (`AppRootView`), không bắt đầu được buổi học, không tải được / không lấy được kết quả bài kiểm tra, không lưu được kế hoạch (onboarding) | chỉ chữ | Máy bay giấy (trang vở kẻ dòng) cắm đầu vào đám bụi xám, vệt bay đứt, `plane` | Coral | Một hình cho mọi lỗi; nghĩa nằm ở tiêu đề. Lời nhắn từ server có thể dài: chữ xuống dòng, hình không co |
| X2 | **Tiến độ chưa lưu được** (commit failed) | chỉ chữ | Dùng lại X1 | Coral | Xem câu hỏi mở 1 |

Không thêm illustration: lỗi nhỏ trong trang (thẻ Journey "Couldn't load", chi tiết từ "Couldn't load this word", dòng thử lại ở Từ của tôi, sheet từ của Journey), tìm kiếm không có kết quả ("No words match…": chỉ chữ, để Scene chỉ dành cho trống thật), "Couldn't check your recording" (vùng luyện tập).

### Khác

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Ghi chú |
|---|---|---|---|---|---|
| O1 | **Kiểm tra email của bạn** (đăng ký) | Syllie + icon thư | Phong bì dán sáp Sun đang bay, `envelope-fly` | Blue | Email dài: chữ xuống dòng, không đè lên hình |
| Y3 | **Năm học của bạn 11.3** (Vé hành trình) | máy bay giấy tạm vẽ trong mockup | Máy bay giấy đang bay ngang sang phải, `plane-fly` (cỡ ~40pt, không tile) | Blue | Bay theo đường chấm của vé rồi đậu ở điểm đến; cùng hình cho mọi lượng từ. Lật trái phải khi ngôn ngữ RTL |

## Tranh ghép (không thuộc bộ illustration)

12 bức tranh của Thử thách ghép tranh tạo bằng AI, có phong cách riêng, không theo §4.7. Yêu cầu, prompt và thời điểm làm: [daily-challenge.md](daily-challenge.md) mục 3.

## Giữ nguyên, không thêm illustration

- **Syllie đã là hình chính:** Chào (onboarding), Sẵn sàng, đăng nhập, màn chờ (Syllie bay), Home (`HomeSyllie`), ăn mừng cuối buổi.
- **Vùng luyện tập:** bài tập, giới thiệu từ. Tổng kết không có Spot (Đã quyết 4). Màn mở đầu phần Ôn, Từ mới, Nghĩa mới dùng lại S1, S2, S3 ở 136pt, không có Syllie (Luồng 1 trong ui-mockup.html).
- **Paywall:** không có Syllie; hình là rương thẻ từ (Đã quyết 6).
- **Challenge:** hiện không vào được từ UI, để sau.

## Tổng số hình cần vẽ

- **Spot:** 8 (S1–S8), thêm lịch bàn của bước Lịch học.
- **Scene:** 10 hình riêng (E1, E2, E3, E4, E5, E6, E7, C1, X1, O1), thêm hai Scene nhỏ: sổ kế hoạch (0b.8) và khối chữ đổ (3.7). E8, C2 và X2 dùng lại hình có sẵn.
- S4 và C1, S7 và E5 là cùng đồ vật ở hai cỡ, nhưng vẽ riêng (§4.7: Spot không thu nhỏ từ Scene).
- Hình nhỏ 48×44 của khối Hoạt động ở Hành trình: hai con tem, cúp, và dùng lại chùm thẻ S1.

## Đã quyết

1. **`StatusScreen` trong buổi học** (E2, E3, C1, C2, X1, X2) dùng Scene: là màn trạng thái, không hỏi người học trả lời gì. Ghi ở §4.7.
2. **Sheet trống hoàn toàn** (E4) được một Scene nhỏ 160–180pt. Ghi ở §4.7.
3. **Onboarding:** chỉ bước Lịch học có Spot (lịch bàn, Blue). Bước Tạo tài khoản (0b.8) có Scene nhỏ: sổ kế hoạch (Blue).
4. **Tổng kết (1.12):** không có Spot. Tổng kết nằm chung màn với Syllie ăn mừng, và illustration không đứng cạnh Syllie (§4.7).
5. **Sheet "Không phải từ" (3.7)** có Scene nhỏ: các khối chữ đổ, một khối Coral có dấu "?". Ghi ở §4.7.
6. **Premium (paywall, 6.6, 6.7a):** một vật riêng, rương thẻ từ Grape viền Sun: nắp hé ở paywall (`chest-peek`), đóng ở card Nâng cấp (`chest-spot`), mở hẳn ở màn Đã đổi mã (`chest-open`). Thay quạt thẻ `PremiumKeyVisual`.
7. **Hình chuyển động (Lottie):** chỉ ở chỗ đánh dấu một việc người học vừa làm và ít gặp. Chạy một lần khi màn vào, khung cuối là hình tĩnh, Reduce Motion giữ hình tĩnh. Có: màn mở đầu phần Ôn, Từ mới, Nghĩa mới (S1–S3 ở 136pt), C1 (hũ: khối chữ rơi vào, nắp đậy), Đã đổi mã 6.7a (rương bật nắp, thẻ bật lên), O1 (phong bì bay vào). Không: Spot ở Trang chủ và Từ của tôi, huy hiệu Tier, màn trống E1–E8, lỗi X1–X2 (gặp lại mỗi lần thử lại), C2 (cùng hũ với C1 nhưng là màn giới hạn), paywall và card Nâng cấp (gặp nhiều lần), 3.7, onboarding, máy bay ở 11.3 (trang đó tự cho bay theo đường của vé). File sinh từ SVG bằng `motion.py` của skill syll-illustration, nằm ở `design/illustrations/motion/`; xem trước ở `design/illustrations/motion.html`.

## Trong file thiết kế

Mọi hình đã chốt nằm trong các khung của [ui-mockup.html](../design/ui-design-mockup/ui-mockup.html), nạp thẳng từ `design/illustrations/*.svg`. Tiến độ vẽ: [illustrations/CHECKLIST.md](../design/illustrations/CHECKLIST.md).
