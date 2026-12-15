# Ăn mừng cột mốc

Chốt ngày 13/12/2026. Buổi học thường kết thúc bằng một bản ăn mừng ngắn chọn ngẫu nhiên (`docs/syllie-short-celebration.md`). Ba loại cột mốc có cảnh riêng, lần nào cũng như nhau: chia theo **ý nghĩa**, nên cột mốc mới sau này chỉ cần xếp vào một loại, không phải dựng hoạt ảnh mới.

| | Tích lũy (`count`) | Hoàn thành (`complete`) | Lên bậc (`unlock`) |
|---|---|---|---|
| Nói điều gì | "Bạn đã đi được chừng này" | "Bạn đã học trọn" | "Bạn sang bậc mới" |
| Dùng cho | 50, 100, 250, 500, 1.000 từ, sau đó mỗi 1.000 | Học hết Collection | Mở Tier mới |
| Vật chính | Con số | Cúp | Huy hiệu Tier |
| Chuyển động | Từ dưới bay lên | Từ ngoài gom vào | Từ một điểm bung ra |
| Artboard | `CelebrateCount` | `CelebrateComplete` | `CelebrateUnlock` |

Năm bản dài cũ (`puff`, `fireworks`, `flip`, `loop`, `bounce`) không còn trong app. Artboard `CelebrateV2` vẫn nằm trong file Rive nhưng app không phát.

## Luật

- **Trùng mốc:** chỉ phát một cảnh, ưu tiên Hoàn thành → Lên bậc → Tích lũy. Mốc còn lại thành thẻ dưới hàng tile.
- **Chờ server:** cảnh chọn theo response của commit. Bấm Continue khi commit chưa trả lời thì người học đợi ngay ở câu cuối (nút Continue quay vòng chờ, ✕ khoá), không phát bản ngắn trước rồi phát cảnh mốc sau (bản cũ làm vậy và bị ăn mừng hai lần).
- **Không vương miện:** "Buổi học hoàn hảo" chỉ có ở bản ngắn.
- **Không tính là cột mốc:** học xong một topic (quá thường xuyên), số ngày học (Tier đã tính).
- Chạm để hiện ngay phần kết quả. Reduce Motion: không có hoạt ảnh, hiện thẳng con số hoặc huy hiệu.

## Nhịp (khung hình 60 fps)

| Cảnh | Diễn biến | Cao trào | Tiêu đề | Kết quả |
|---|---|---|---|---|
| `count` | f4–f108: 14 pháo nhỏ, mỗi pháo một nấc số, dừng ở một từ trước mốc. f142, f150: hai chùm cạnh con số | f126 | 2,5s | 2,8s |
| `complete` | f0–f62: 8 ô từ bay vào, xoay quanh Syllie. f84–f110: cuộn lại trên đầu. f139: cúp chạm đầu | f110 | 2,43s | 2,9s |
| `unlock` | f44–f94: 12 đốm sáng tụ lại. f95–f102: lặng. Syllie nhún ở f117 và f138 | f103 | 2,27s | 2,7s |

App vẽ phần phụ thuộc dữ liệu, canh theo khung của artboard (390 × 844): con số 88 pt ở y 384, nằm **sau** Syllie; huy hiệu 104 × 112 ở y 54, nằm **trước**. `CelebrateUnlock` có thuộc tính màu `accent`, app đặt theo Tier (`CelebrationMilestone.accent`).

Đổi nhịp trong Rive thì sửa cùng lúc: `CelebrationVariant.titleCue`/`landing`, `MilestoneNumber.fireworks`, `MilestoneTierBadge.burst` và `design/sounds/celebration.py`.

**Nét mặt:** mắt Syllie luôn là hai viên thuốc. Khi vui, viên thuốc ngắn lại (cao 57 → 41, giữ góc bo), không đổi sang hình khác. Nét mặt nằm ở artboard `Syllie`: state machine `CountFace`, `CompleteFace`, `UnlockFace`, timeline `joy_count`, `joy_complete`, `joy_unlock`.

## Dữ liệu cho mốc số từ

Response của commit có `wordMilestone` (backend FRONTEND_FLOW §14.2, DECISIONS "Word milestones"), `null` khi không vượt mốc:

```json
"wordMilestone": { "words": 100 }
```

- Server đếm **từ khác nhau** đã học trước và sau commit; tính khi vượt (96 → 104 là mốc 100), vượt nhiều mốc thì gửi mốc cao nhất. Danh sách mốc ở `POLICY.wordMilestones`.
- Số từ chỉ tăng, nên mỗi mốc đến đúng một lần mà không cần lưu gì thêm, và người dùng đang có không bị ăn mừng bù. Retry trả đúng giá trị cũ.
- App tự suy ra số bắt đầu đếm (mốc liền trước): đổi danh sách mốc thì sửa cả `WordMilestone.countsFrom`.

## Xem thử

- Trong app: Cài đặt → Cuối buổi học, nhóm Dấu mốc (chọn được số từ và Tier).
- Trên web: `design/ui-design-mockup/celebrate-milestones.html`.
