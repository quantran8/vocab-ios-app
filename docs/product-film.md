# Phim giới thiệu sản phẩm

Cập nhật: 2026-12-13. Phim 68,5 giây, 1920×1080, 60 khung/giây, chữ tiếng Anh. File xuất ở `~/Movies/syll-marketing`:

- `Syll-product-film.mp4`: bản cho **mạng xã hội**, có đoạn mở đầu kể chuyện quên từ.
- `Syll-product-film-landing.mp4`: bản cho **landing syll.me**, 59 giây, bắt đầu ngay từ "Meet Syll." (giây 9,5) vì người xem đã đọc hero. Chữ khác một chỗ: "You still know it." thay cho "This time, you know it.". Xuất bằng `film.py landing` sau khi `render`. Trong repo landing, chạy `sh scripts/film.sh <file này>` rồi `npm run build`.

Mọi giây ghi dưới đây là giây của bản mạng xã hội; bản landing trừ đi 9,5.

Tài liệu này để **sửa lại phim khi app thay đổi**: cảnh nào dùng màn nào, quay lại thế nào, cắt và xuất ra sao.

## 1. Nguyên tắc nội dung

- **Dùng từ của landing syll.me** (`vocab-landing-page/index.html`), đó là bộ từ chuẩn cho marketing: "bite-sized", "a few minutes a day", "one meaning at a time", "practice until it sticks", "know right away", "missed it? you'll see it again sooner", "take the challenge", "win the painting", "small steps". Landing đổi câu thì phim đổi theo. Landing chưa có câu cho phần 12 ngôn ngữ và thêm từ riêng.
- **Micro lesson, không phải "10 phút mỗi ngày".** Không gắn phim với một thời lượng cố định: người học tự chọn.
- **Không khoe.** Tương tác nhỏ và thành quả nhỏ là chi tiết tạo nên app, không phải đột phá: cho thấy chúng trong lúc học, không làm khung chữ riêng ("Micro wins.", "Never boring." đã thử và bỏ).
- Chỉ dùng màn hình thật từ app, dữ liệu từ server. Được tua nhanh phần gõ và chờ, không được dựng kết quả giả.
- Chữ ngắn, nói việc người học làm hoặc nhận được. Không nhắc Premium.
- Một file hoàn chỉnh. Nhạc tự tạo (`music.py`) nên không vướng bản quyền; đã được duyệt, giữ nguyên phong cách.

## 2. Công cụ

| File (`tools/product_film/`) | Việc |
| --- | --- |
| `sim.py` | Điều khiển app trên simulator và quay màn hình |
| `shots.json` | Mốc cắt: mỗi đoạn lấy từ clip nào, giây nào, dài bao lâu |
| `film.html` | Toàn bộ hình: chữ, điện thoại 3D, chuyển cảnh. Hàm `render(t)` vẽ khung hình ở giây `t` |
| `music.py` | Nhạc nền 120 BPM và hiệu ứng âm thanh của app |
| `film.py` | Cắt khung, xem thử, xuất phim |
| `shoot.js` | Chụp từng khung bằng Chrome, `film.py` gọi |

Cần có: Xcode và simulator, Google Chrome, Node, Python có `numpy`, `brew install ffmpeg cameroncooke/axe/axe`.

Clip gốc **không nằm trong git** (hơn 500 MB): `~/Movies/syll-marketing/clips` trên máy đã quay. Nên sao lưu thư mục này; mất clip thì phải quay lại. Đổi chỗ bằng biến `SYLL_FILM_DIR`.

```sh
python3 tools/product_film/film.py all                 # dựng lại từ đầu, khoảng 5 phút
python3 tools/product_film/film.py still 9.5,24.6,61   # xem thử vài thời điểm (build/stills.png)
python3 tools/product_film/film.py render 42 47.5      # chỉ xuất lại một đoạn, rồi chạy encode
```

## 3. Các cảnh

"Giây" là giây trong phim. "Đoạn" là tên trong `shots.json`.

| Giây | Chữ | Màn trong app | Đoạn (clip) | Quay lại khi đổi |
| --- | --- | --- | --- | --- |
| 0–4 | conference: You look it up. You forget it. You look it up again. | (chỉ chữ) | | Từ này phải là từ trên trang Comeback word ở cảnh sau |
| 4–9,5 | What if it kept coming back until you remembered it? | Year in Review, trang Comeback word; chữ "conference" bay vào thẻ | `come` (D3) | Trang này, hoặc hết mùa. Đổi từ thì sửa `word` và đo lại `mark` trong `film.html` |
| 9,5–13,5 | Meet Syll. | `syllie.png` | | Hình Syllie |
| 13,5–17,3 | Bite-sized lessons. A few minutes a day. | Home | `home` (home) | Home, thẻ Daily, thẻ Year in Review |
| 17,3–23,3 | Review before you forget. This time, you know it. | Màn "Review words" (5 từ), rồi gõ "conference", Correct! | `rev` (learn), `conf` (session) | Màn mở đầu phần ôn, bài gõ từ. Phải là đúng từ ở đầu phim; mốc gõ chữ nằm ở `REV` trong `film.html`. Hai đoạn từ hai buổi học khác nhau |
| 23,3–28 | One meaning at a time. | Thẻ từ mới "qualify" | `qual` (learn) | Thẻ từ mới |
| 28–32,2 | In your language. 12 languages + tên cả 12 | Thẻ "qualify" ở vi, es, ja | `clips/lang/*.png` | Thẻ từ mới, bản dịch, thêm ngôn ngữ |
| 32,2–36,5 | Practice until it sticks. | Xếp chữ, ghép cặp, sửa chữ | `flight` (session), `match`, `fix` (puzzle2) | Các bài tập này |
| 36,5–46,5 | Say it. Know right away. With confidence. | Đọc to "expert": 77, rồi 98 | `mic1` `voice1` `sc1` `det` `voice2` `sc2` (learn) | Màn đọc to, vòng điểm |
| 46,5–51,5 | Add your own words. Meaning, sound, example. | Thêm từ "compromise" | `type` `look` (addword3) | Màn thêm từ |
| 51,5–55 | Take the challenge. Win a piece. | Puzzle: ghép cặp, đặt mảnh cuối | `match` (puzzle2), `place` (place2) | Puzzle |
| 55–58 | Win the painting. | Gallery, tranh phóng toàn màn hình | `gal` (gallery3), `whale.jpg` | Gallery, đổi tranh |
| 58–63 | Small steps add up. | Home cuộn, Journey, màn kết thúc | `scroll` (home), `jall` (journey2), `end` (session) | Các màn này |
| 63–68,5 | Syll. Learn words that stick. syll.me | `AppIcon-1024.png` | | Icon |

Hai con số "ex 100" và "pert 47" bay ra ở cảnh đọc to là **chữ viết trong `film.html`** (`c1`, `c2`), chép từ màn hình. Quay lại cảnh này thì sửa theo điểm mới.

## 4. Quay lại một cảnh

Chuẩn bị: bấm Run từ Xcode một lần lên simulator, đăng nhập **tài khoản marketing** (người phụ trách giữ mật khẩu, không ghi vào repo), app để tiếng Anh. Tài khoản này là Premium nên có chấm điểm phát âm.

```sh
sim() { python3 tools/product_film/sim.py "$@"; }
sim launch                                  # mở lại app với server thật, giờ 9:41, pin đầy
sim rec home                                # bắt đầu quay clips/home.mp4
sim do S:5 D:385,700,385,330 S:1            # thao tác; cuối cùng in ra mọi thứ đang có trên màn hình
sim stop
```

`do` nhận các bước như chạm theo nhãn (`"L:Keep learning"`), chạm theo điểm (`P:200,400`), gõ (`T:word`), xếp chữ (`W:flight`), đọc to (`R:expert`); xem đầy đủ bằng cách chạy `sim.py` không tham số. Chạy `do S:0` để xem màn hình đang có gì trước khi chạm.

Cách quay từng clip:

- **learn**: Home → Keep learning. Trả lời phần ôn, bài đọc to để máy đọc. Muốn có âm tiết sai thì cho đọc lệch (`"R:ex pot"` ra 77 điểm cho "expert"), mở Details, Try again, rồi `R:expert`. Đi tới thẻ từ mới. Thoát bằng **Leave without saving**: không ghi gì vào tài khoản.
- **lang**: `sim lang "Español"`, vào bài học, rồi `sim skipto qualify es`; lặp lại với Tiếng Việt, 日本語, 한국어, हिन्दी, xong `sim lang English`. "qualify" phải đang là từ mới của hôm nay; nếu không, chọn từ khác và quay lại cả `qual`.
- **puzzle2**: cần một lượt chơi đang mở. Lượt chơi được ghi thật vào tài khoản.
- **place2** (đặt mảnh cuối): quay trong Practice Lab, không đụng tài khoản. Settings → Practice Lab → Puzzle Challenge → nút bình cầu → Start over, rồi Skip to this picture's last piece → Place it → `sim do S:1.5 F:206,690,288,312 S:5`. `F` kéo theo vòng cung nhưng tốc độ đều, nhìn như robot; hàm `reach()` trong `film.html` phát lại theo nhịp tay người (vút nhanh, chậm dần khi ngắm, thả đúng phách). Quay lại thì sửa các mốc trong `reach()`.
- **gallery3**: Puzzle → See the collection → chạm tranh đã hoàn thành.
- **addword3**: My Words → Add word → gõ từng chữ → Look up. Dừng trước nút Add word.
- **journey2**: Home → See details → All time.
- **D3**: chạm thẻ Year in Review trên Home (chỉ có từ 1/12 đến 31/1), để tự chạy 75 giây.
- **session**: học trọn một buổi tới màn kết thúc. Buổi này ghi thật vào tài khoản (LP, lịch ôn).

Sau khi quay:

1. `film.py sheet learn 94 21` in ra dải 14 hình để tìm mốc mới. Luôn lấy mốc bằng lệnh này: clip của simulator có tốc độ khung thay đổi, mốc xem trong QuickTime sẽ lệch.
2. Sửa mốc trong `shots.json`, chạy `film.py frames <đoạn>`.
3. `film.py still …` ở các giây của cảnh đó, rồi `render TỪ ĐẾN` và `encode`.

## 5. Sửa hình và nhạc

- **Ngôn ngữ:** app thêm ngôn ngữ (`AppLanguage`) thì sửa danh sách `ALL` và dòng "12 languages" trong `film.html`; `LG` là các thẻ được chiếu.
- **Chữ:** các dòng `T('…', bắt đầu, kết thúc, …)` trong `film.html`.
- **Đồng hồ:** `render(T0)` nhận giây trong phim, rồi đổi sang giờ của bản dựng đầu (`tt`) mà các cảnh đang dùng, theo bảng `CUTS` trong `film.html`: mỗi dòng là [giây trong phim, `tt`]; muốn cảnh nhanh, chậm hay dời chỗ thì sửa bảng này. Các cảnh sau `tt` 16,7 chạy theo đồng hồ riêng `t`, đứng yên trong cảnh ngôn ngữ và "Practice until it sticks"; từ `tt` 28, `t` = `tt` − 10. Chữ có `abs: 1` tính theo `tt`, `film: 1` tính theo giây trong phim. `music.py` dùng giây trong phim.
- **Điện thoại:** `play(...)` chọn đoạn và tốc độ, `K(t, [...])` là vị trí và góc xoay theo thời gian.
- **Đổi độ dài phim:** sửa cả `LENGTH` trong `film.py` và `L` trong `music.py`. Cắt cảnh nên rơi vào bội số 0,5 giây (một phách).

## 6. Lưu ý đã biết

- Không chiếu thẻ tiếng Ả Rập (tên vẫn nằm trong danh sách 12 ngôn ngữ): ngày 2026-12-13, thẻ từ mới viết ngược từ tiếng Anh ("yfilauq") khi app ở chế độ phải sang trái. Đã sửa và xem lại trên app cùng ngày, nên có thể quay thẻ này nếu cần.
- Cảnh thêm từ quay với "compromise". Cùng ngày, "serendipity" và "curious" báo lỗi trên server.
- Số liệu Year in Review (178 từ) khác Journey (322 từ) vì tài khoản được nạp thêm dữ liệu. Khung hình Home đang cắt phía trên con số 178.
- Puzzle trên server mới có một tranh, nên phim chỉ cho thấy tranh cá voi.
