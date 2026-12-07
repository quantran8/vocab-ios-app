# Illustration: checklist

Tiến độ vẽ các hình trong [illustration-inventory.md](../../docs/illustration-inventory.md) (màn nào dùng hình nào, dữ liệu
ít/nhiều). Quy tắc vẽ: [DESIGN_SYSTEM.md §4.7](../DESIGN_SYSTEM.md). Hình sinh từ
`.claude/skills/syll-illustration/gen.py`; xem trong [index.html](index.html).

Một mục chỉ đánh dấu xong khi hình đã được chốt và gắn vào khung trong [ui-mockup.html](../ui-design-mockup/ui-mockup.html).

## Spot

- [x] **S2** Daily card, Từ mới: thùng mở, thẻ bật ra (Blue) · `box-card-spot`
- [x] **S3** Daily card, Nghĩa mới: thẻ quen, thẻ nghĩa mới rút ra từ phía sau, tia Sun (Blue) · `newmeaning-spot`
- [x] **S4** Daily card, hết từ trong phạm vi: hũ chữ đầy (Sun) · `jar-spot`
- [x] **S1** Daily card, Từ ôn: chùm thẻ trắng xòe quanh khoen, mép xanh (Green) · `ringcards-spot`
- [x] **S5** Từ của tôi, Từ còn yếu: trang vở gấp góc có vết sửa, bút chì đang viết (Coral) · `weakcard-spot`
- [x] **S6** Từ của tôi, Luyện nói: micro để bàn, viền nút xanh (Green) · `mic-spot`
- [x] **S7** Home, thẻ Journey chưa có ngày học: sổ tem mở, ô tem răng cưa còn trống, con tem đầu tiên (Sun) · `stampbook-spot`
- [x] **S8** Tier: bộ huy hiệu 8 hình (chưa có Tier + Tier 1–7), sách mở khắc chìm, khung và màu theo bậc (bảng màu Tier) · `tier-0-spot` … `tier-7-spot`
- [x] **Lịch học** Onboarding, bước Lịch học: lịch để bàn, gáy lò xo, hôm nay màu Sun (Blue) · `calendar-spot`

## Scene

- [x] **C1** Đã học hết từ mới (C2 dùng lại): hũ chữ đầy, nắp đóng (Sun) · `jar`
- [x] **E1** Từ của tôi chưa có từ: thùng giấy mở trống (Blue) · `box`
- [x] **X1** Mọi lỗi toàn màn (X2 dùng lại): máy bay giấy cắm đầu vào đám bụi xám, vệt bay đứt (Coral) · `plane`
- [x] **E2** Buổi luyện không có gì (E8 dùng lại): xấp thẻ xếp gọn trên khoen (Green) · `ringcards-neat`
- [x] **E4** Từ đã thêm trống, Scene nhỏ trong sheet: phong bì mở, một thẻ trắng (Blue) · `envelope-open`
- [x] **O1** Kiểm tra email: phong bì dán sáp Sun đang bay (Blue) · `envelope-fly`
- [x] **E5** Learning Journey chưa có gì: sổ tem mở, ô tem trống, con tem đầu tiên (Sun) · `stampbook`
- [x] **E6** Xếp hạng, chưa tham gia: bục ba bậc trống, tia Sun (Sun) · `podium`
- [x] **E7** Xếp hạng, bảng chưa mở: bục phủ khăn, thẻ treo Sun (Sun) · `podium-covered`
- [x] **E3** Luyện nói chưa cho phép micro: micro để bàn, nút tắt tiếng nhấn lún, viền đỏ (Coral) · `mic-off`

## Hình thêm khi duyệt đề xuất

- [x] **0b.8** Tạo tài khoản (onboarding), Scene nhỏ 200pt: sổ kế hoạch có dây chun, dải đánh dấu Sun (Blue) · `planner`
- [x] **3.7** Không phải từ (sheet), Scene nhỏ 200pt: các khối chữ đổ lộn xộn, một khối Coral có dấu "?" · `tumble`

## Hình nhỏ ngoài inventory

Trang trí khối Hoạt động của Learning Journey (khung 7.1 v2, 48×44, VoiceOver bỏ qua).

- [x] Ngày học: hai con tem răng cưa (Blue) · `stamps-small`
- [x] Ngày học nhiều nhất: cúp có quai (Sun) · `trophy-small`
- [x] Từ đã ôn: dùng lại `ringcards-spot`

## Premium

- [x] Paywall: rương thẻ từ nắp hé, thẻ nhô ra (Grape, viền Sun) · `chest-peek`
- [x] 6.6 Card Nâng cấp ở Hồ sơ: rương đóng, ổ khóa Sun · `chest-spot`
- [x] 6.7a Đã đổi mã: rương mở hẳn, thẻ dựng lên, tia Sun · `chest-open`

## Đưa vào app

- [x] Nhập SVG vào `Syll/Resources/Assets.xcassets/Illustrations` (gen.py tự chép, Preserve Vector Data); CoreSVG vẽ
      đúng clipPath, fill-opacity, cung tròn và nét chấm (so bằng `IllustrationAssetTests`).
- [x] Thay icon/chữ hiện tại ở từng màn theo inventory; ẩn hình khỏi VoiceOver.
- [x] Premium: rương thẻ từ thay quạt thẻ ở paywall (`chest-peek`), card Nâng cấp (`chest-spot`), Đã đổi mã (`chest-open`).

## Dọn dẹp

- [x] Xóa các bản micro cũ (`mic`…`mic6` trong gen.py, `mic*.svg` v1–v6).
