# Ảnh nền card Trang chủ · năm 2027

Prompt để dán vào công cụ gen ảnh. Brief và vùng an toàn: [year-in-review.md](../year-in-review.md) §6 "Ảnh card Trang chủ mỗi năm"; khung kiểm tra: `design/ui-design-mockup/ui-mockup.html` 11.0s. Màu của đợt 2027: Blue 500 `#3E68DB` nền, Coral 400 `#FF7559`, Sun 300 `#FFD84A`, Ink 950 `#131217`.

## Cách dùng

- Tỉ lệ 342:320 (Midjourney: `--ar 171:160`, hoặc gen 16:15 rồi để script cắt). Gen 4–8 ảnh, chọn ảnh có dải trên tối và yên nhất.
- Lưu ảnh gốc thành `docs/year-review/2027-source.png`, rồi chạy `python3 tools/year_review_backgrounds.py import 2027 docs/year-review/2027-source.png`.
- Đặt thử vào khung 11.0 của mockup trước khi build.

## Prompt

```
A bold, graphic poster background for a year-in-review card of a vocabulary app, flat risograph print style with
visible paper grain and slight ink misregistration. Large clashing geometric shapes cropped by the edges: a deep
cobalt blue (#3E68DB) ground; a huge coral (#FF7559) circle bleeding off the top-right corner, filled with thin
concentric rings like a postal cancellation mark; at the bottom, two big half-circle shapes meeting at the centre, warm
sunny yellow (#FFD84A) on the left and near-black ink (#131217) on the right. Optional small accents only in the
bottom half: a perforated postage-stamp edge, torn paper scraps, a few loose sprig leaves.
Composition rules: the top 45% of the image is calm, dark and simple (cobalt blue with at most large soft shapes), no
small details there; no white areas in the bottom-right corner. Confident, joyful, modern editorial look.
EXCLUDE: any letters, words, numbers, logos, typography, people, faces, photorealism, 3D render, gradients of purple or
violet, glossy plastic, Spotify branding.
```

## Negative chung

```
text, letters, numbers, watermark, signature, logo, purple, violet, photo, 3d, glossy, busy top area, white top band
```
