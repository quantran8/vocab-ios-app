# Illustration: danh sách màn hình

Danh sách các chỗ dùng Spot và Scene theo [DESIGN_SYSTEM.md §4.7](DESIGN_SYSTEM.md), lấy từ code hiện tại. Mỗi dòng ghi đồ vật đề xuất, ramp chính, và hình làm gì khi không có, có ít hoặc có rất nhiều dữ liệu (§3.11).

Nguyên tắc chung cho dữ liệu:

- **Scene chỉ xuất hiện khi màn không có gì để hiện** (trống, xong, lỗi). Có dù chỉ một mục dữ liệu là Scene biến mất, nội dung thay chỗ nó.
- **Spot không đổi theo số lượng.** 1 hay 1.284 dùng cùng một hình; con số nằm dưới hình và phải chứa được 5 chữ số.
- Màn có bộ lọc kỳ (Journey Tuần/Tháng/Tất cả): một kỳ trống khi tài khoản đã có dữ liệu **không** hiện Scene, các khối giữ nguyên dáng với số 0 (§3.11). Scene chỉ dành cho tài khoản chưa có gì.

## Spot

| # | Màn / chỗ | Hiện giờ | Đồ vật đề xuất | Ramp | Không có dữ liệu | Ít | Rất nhiều |
|---|---|---|---|---|---|---|---|
| S1 | Home, Daily card: phần **Từ ôn** | chữ + số | Chùm thẻ học có khoen | Green | Phần 0 từ thì bỏ cả cột (người học mới chỉ thấy từ mới) | 1 từ: cùng hình, số "1" | 1.284: cùng hình, số 5 chữ số không xuống dòng |
| S2 | Home, Daily card: phần **Từ mới** | chữ + số | Thùng mở, một thẻ bật ra, tia Sun | Blue | Bỏ cột khi 0 (chỉ còn ôn, hoặc hết từ) | 1 từ | 40 từ |
| S3 | Home, Daily card: phần **Nghĩa mới** | chữ + số | Thẻ quen, thẻ thứ hai tách ra | Blue (nhấn Sun) | Bỏ cột khi 0 | 1 nghĩa | 15 nghĩa |
| S4 | Home, Daily card: **hết từ trong phạm vi** | `IconBadge` trophy | Hũ chữ đầy, nắp đóng (bản nhỏ của Scene C1) | Sun | — (chính nó là trạng thái "không còn từ mới") | Còn vài từ ôn: Spot + dòng ôn bên dưới | Còn 3.200 từ chờ ôn: như trên, số lớn nằm ở dòng ôn |
| S5 | Từ của tôi: ô **Weak Words** | `IconBadge` scope, Coral | Thẻ học gấp mép, vết chì Coral | Coral | 0 từ cần luyện: giữ Spot, phụ đề "No words need practice", không nút | 1 từ | Không hiện số trên ô, hình không đổi |
| S6 | Từ của tôi: ô **Speaking Practice** | `IconBadge` mic, Green | Micro cầm tay kiểu cũ | Green | Chưa có từ học: vẫn hiện, bấm vào ra Scene E2 | — | — |
| S7 | Home, thẻ Journey: **chưa có ngày học** | `IconBadge` đường đi | Sổ tem, các ô tem còn trống | Sun | Spot + "Your journey starts with one word" | 1 ngày: không Spot, `StampCard` 1 tem | Không Spot |
| S8 | Xếp hạng: thẻ Tier **chưa có Tier** | `IconBadge` trophy xám | Huy hiệu trống chưa khắc | Sun | Spot + "No Tier yet" | Có Tier: thay bằng huy hiệu Tier thật | — |

Không đổi sang Spot: dòng "Random Practice" và dòng "Extra review" (là dòng danh sách, giữ icon theo §4.6), icon chủ đề, badge Premium (crown, Grape) và mọi icon trong Cài đặt.

## Scene

### Trống

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Không có dữ liệu | Ít | Rất nhiều |
|---|---|---|---|---|---|---|---|
| E1 | **Từ của tôi**, chưa có từ (`MyWordsView.emptyState`) | `IconBadge` book | Thùng giấy mở trống, Syllie nhìn vào | Blue | Scene + "No words yet" + link "Manage added" | 1 từ: không Scene, thống kê + danh sách 1 dòng | 5.000 từ: không Scene |
| E2 | **Buổi luyện không có gì** (`PracticeSessionView .empty`: Weak, Review only, nguồn đã lọc, Daily) | `StatusScreen` chỉ chữ | Chùm thẻ nằm gọn, khoen đóng | Green | Scene + câu theo từng loại | — (có từ là vào buổi học) | — |
| E3 | Như E2, **Speaking chưa cho phép micro** | `StatusScreen` chỉ chữ | Micro cầm tay, dây cắm rời | Coral | Scene + "Allow microphone access…" | — | — |
| E4 | **Từ đã thêm** (sheet "Manage added") trống | chỉ chữ | Phong bì mở, một thẻ trắng | Blue | Scene nhỏ (160pt) + "Words you add will collect here." | 1 từ: không Scene | Không Scene |
| E5 | **Learning Journey**, tài khoản chưa có gì | `IconBadge` trong card | Sổ tem mở, trang trống (bản lớn của S7) | Sun | Scene thay card trống | 1 ngày, 1 từ: không Scene, các khối có số nhỏ | Nhiều năm: không Scene. Một kỳ trống (vd. Tuần này) khi đã có dữ liệu: không Scene, khối giữ dáng với số 0 |
| E6 | **Xếp hạng**, chưa tham gia bảng | chữ + nút "Join the leaderboard" | Bục ba bậc còn trống, Syllie đứng cạnh | Sun | Scene + nút tham gia | Một mình trên bảng: không Scene, hiện bảng 1 dòng | 10.000 người: không Scene |
| E7 | **Xếp hạng**, bảng chưa mở (`RANKING_ENABLED` tắt) | chữ | Bục ba bậc phủ khăn | Sun | Scene + "The leaderboard opens soon…" | — | — |
| E8 | **Bài kiểm tra trình độ chưa sẵn sàng** | `StatusScreen` chỉ chữ | Dùng lại E2 | Green | Scene + "Choose the level that feels closest…" | — | — |

### Xong

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Ghi chú dữ liệu |
|---|---|---|---|---|---|
| C1 | **Đã học hết từ mới ở đây** (`PracticeSessionView`, scope exhausted) | `StatusScreen` chỉ chữ | Hũ chữ đầy, nắp đóng, tia Sun | Sun | Không phụ thuộc số lượng. Tên chủ đề dài (Focus nhiều chủ đề) nằm ở chữ, không ở hình |
| C2 | **Đã dùng hết từ miễn phí** (free limit) | `StatusScreen` chỉ chữ | Dùng lại C1 (đã gom đủ), nút Premium bên dưới | Sun | Không dùng Grape trong hình; Grape chỉ ở nút Premium |

### Lỗi

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Ghi chú |
|---|---|---|---|---|---|
| X1 | **Mọi lỗi mạng/server toàn màn** dùng `StatusScreen`: không tải được tài khoản (`AppRootView`), không bắt đầu được buổi học, không tải được / không lấy được kết quả bài kiểm tra, không lưu được kế hoạch (onboarding) | chỉ chữ | Máy bay giấy cắm đầu xuống đất, vệt bay đứt | Coral | Một hình cho mọi lỗi; nghĩa nằm ở tiêu đề. Lời nhắn từ server có thể dài: chữ xuống dòng, hình không co |
| X2 | **Tiến độ chưa lưu được** (commit failed) | chỉ chữ | Dùng lại X1 | Coral | Xem câu hỏi mở 1 |

Không thêm illustration: lỗi nhỏ trong trang (thẻ Journey "Couldn't load", chi tiết từ "Couldn't load this word", dòng thử lại ở Từ của tôi, sheet từ của Journey), tìm kiếm không có kết quả ("No words match…": chỉ chữ, để Scene chỉ dành cho trống thật), "Couldn't check your recording" (vùng luyện tập).

### Khác

| # | Màn | Hiện giờ | Đồ vật đề xuất | Ramp | Ghi chú |
|---|---|---|---|---|---|
| O1 | **Kiểm tra email của bạn** (đăng ký) | Syllie + icon thư | Phong bì đang bay, Syllie bên cạnh | Blue | Email dài: chữ xuống dòng, không đè lên hình |

## Giữ nguyên, không thêm illustration

- **Syllie đã là hình chính:** Chào (onboarding), Sẵn sàng, đăng nhập, màn chờ (Syllie bay), Home (`HomeSyllie`), ăn mừng cuối buổi.
- **Vùng luyện tập:** Ôn từ bạn đã học, Đã ôn xong, bài tập, giới thiệu từ, kết quả.
- **Paywall:** giữ `PremiumKeyVisual`.
- **Challenge:** hiện không vào được từ UI, để sau.

## Tổng số hình cần vẽ

- **Spot:** 8 (S1–S8).
- **Scene:** 10 hình riêng (E1, E2, E3, E4, E5, E6, E7, C1, X1, O1). E8, C2 và X2 dùng lại hình có sẵn.
- S4 và C1, S7 và E5 là cùng đồ vật ở hai cỡ, nhưng vẽ riêng (§4.7: Spot không thu nhỏ từ Scene).

## Đã quyết

1. **`StatusScreen` trong buổi học** (E2, E3, C1, C2, X1, X2) dùng Scene: là màn trạng thái, không hỏi người học trả lời gì. Ghi ở §4.7.
2. **Sheet trống hoàn toàn** (E4) được một Scene nhỏ 160–180pt. Ghi ở §4.7.
3. **Onboarding:** chỉ bước Lịch học có Spot (lịch bàn, Blue).

## Frame mẫu

Trong [app-redesign-v1.html](app-redesign-v1.html), đặt cạnh frame gốc, chưa thay frame nào: 0.4 v2, 0b.6 v2, 1.1 v4, 1.1 v4b, 2.1 v2, 2.1b, 2.5b, 5.2, 5.3, 7.2 v2, Luồng 9 (9.1–9.3a).
