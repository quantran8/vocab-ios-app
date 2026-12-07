# Thử thách ghép tranh: luật chơi và 7 đề mẫu

**Trạng thái:** luật dưới đây là cơ chế mới, duyệt ngày 2026-12-05, app và backend đã làm xong; bật bằng `PUZZLE_CHALLENGE_ENABLED` và một bộ tranh đã ra mắt. Bản thử trong Practice Lab chạy cùng các màn, trên máy và không cần backend (mục 6). Mockup và thiết kế backend (`backend/docs/daily-challenge.md`) đã theo luật mới. Mọi con số là mức khởi điểm để thử. Điểm còn mở nằm ở mục 8.

Tên cũ là "Thử thách mỗi ngày" (Daily Challenge). Code và tên file còn dùng tên cũ.

**Màn hình:** Luồng 10 trong [ui-mockup.html](../design/ui-design-mockup/ui-mockup.html#flow-challenge).

Cứ 2 ngày có học thì mở một lượt chơi. Mỗi lượt khoảng 2 phút, trộn ba kiểu: nối từ, trọng âm, chính tả. Vượt qua cả ba thì được ghép một mảnh tranh, hoặc cược mảnh đó để lấy hai. Mỗi người có đề riêng, ghép từ các từ họ đã học.

## 1. Luật chơi

### Một lượt

| Chặng | Số câu | Cách chơi |
|---|---|---|
| Nối từ | 6 cặp | Chạm từ tiếng Anh và nghĩa của nó. Bảng hiện 4 cặp. Nối xong một cặp thì hai chỗ trống nhận hai thẻ **không cùng cặp**: trước hết là nửa còn thiếu của cặp đang có một thẻ trên bảng, rồi mỗi cột một thẻ của một cặp mới khác nhau. Nên không thể đoán cặp nhờ thẻ nào vừa hiện; thẻ chưa có cặp trên bảng mà đem nối thì là nối sai |
| Trọng âm | 4 | Nghe từ, rồi chạm âm tiết được nhấn. Không hiện chữ của từ. Từ loại và nghĩa đang hỏi chỉ hiện khi các nghĩa của từ nhấn khác nhau (luật 3) |
| Chính tả | 3 | Từ hiện ra có một lỗi, kèm nghĩa gợi ý. Chạm chữ sai, rồi chọn 1 trong 5 cách sửa (4 chữ hoặc Xóa) |
| Câu cược | 0 hoặc 1 | Xem mục "Câu cược" |

Số câu trong bảng là đề đủ. Ở bản thật, đề có thể ít câu trọng âm hoặc chính tả hơn (mục 4, luật 9).

Thứ tự ba chặng đổi theo lượt, trừ khi đề phải dùng lại từ (mục 4, luật 8). Câu cược luôn ở cuối.

### Kết quả của một lượt

| Chuyện xảy ra | Được ghép |
|---|---|
| Qua ba chặng, dừng lại (hoặc lượt đó không có câu cược) | 1 mảnh |
| Qua ba chặng, cược thắng | 2 mảnh |
| Qua ba chặng, cược thua | 0 |
| Hết mạng, chơi lại chặng đang dở và qua nốt các chặng | 1 mảnh |
| Hết mạng, không chơi lại hoặc chơi lại vẫn hết mạng | 0 |

Không có điểm và kỷ lục. Mạng và mảnh tranh là hai thứ duy nhất người chơi phải theo dõi.

### Mạng và câu sai

- Có 3 mạng cho cả lượt. Mỗi lần sai mất 1 mạng, không hồi lại.
- **Hết mạng là hết lượt và không có mảnh tranh.** Qua ba chặng nghĩa là trả lời hết câu khi còn ít nhất 1 mạng.
- Nối sai: mất mạng, hai thẻ vẫn ở trên bảng để nối lại.
- Trọng âm và chính tả: mỗi câu trả lời một lần. Sai thì hiện đáp án đúng và đọc từ; rồi tự sang câu sau. Không có nút Tiếp tục.
- Ở chính tả, chạm nhầm chữ hay chọn nhầm cách sửa đều là sai và kết thúc câu đó. Nếu lỗi là thừa một chữ trong cặp chữ đôi, chạm chữ nào trong cặp cũng được.
- Câu nào cũng có 4 chữ rồi "Xóa", kể cả khi phải thay chữ. Nếu chỉ lỗi thừa chữ mới có "Xóa" thì thấy nó là biết đáp án; "Xóa" lại hiếm khi đúng nên riêng phần chữ phải giữ đoán mò ở 1/4. Dữ liệu có chữ đúng và 2 chữ nhiễu; chữ còn thiếu là chữ trông gần giống chữ sai do server sinh, luôn sai.
- Các cách sửa là thẻ đáp án, không phải phím bàn phím. Một hàng 5 thẻ cùng rộng: 4 thẻ chữ dưới "Thay bằng", rồi phím ⌫ dưới "Hoặc". Phím xóa chỉ có icon (VoiceOver đọc "Xóa"), màu phím chức năng (nền Ink 100, cạnh Ink 300) để không đọc thành một chữ để thay vào.
- Không có đồng hồ. Mạng là áp lực duy nhất, để người chơi kịp nghĩ và kịp nghe.

### Câu cược

Qua ba chặng ở **lần chơi đầu của lượt**, và đề có câu cược (mục 4, luật 10), thì được chọn:

- **Dừng:** nhận 1 mảnh.
- **Chơi tiếp:** thêm một câu khó. Đúng thì nhận 2 mảnh, sai thì không có mảnh nào.

**Câu cược có hai bước, cùng một từ dài đã học:**

1. **Sửa hết lỗi chính tả:** từ hiện ra có **1 đến 3 chữ sai**, không có nghĩa gợi ý. Cũng không có câu ví dụ: chính tả không phụ thuộc nghĩa, và gợi nghĩa là gợi từ. **Không bao giờ cho biết có mấy chữ sai,** người chơi phải tự nhận ra.
   - **Âm tiết đầu không bao giờ có lỗi**, nhưng màn hình không đánh dấu gì: người chơi tự nhận ra từ. Người đọc nhận ra từ chủ yếu nhờ phần đầu từ; làm méo nó (*cummunety*) thì câu cược thành đoán từ. Sửa một chữ ở đó thì chấm như sửa chữ đúng bất kỳ.
   - Chạm chữ nào cũng mở **cùng một bàn phím** "Thay bằng" của bài sửa chính tả trong buổi học (a–z và Xóa), **kể cả chữ đúng**. Không có bộ lựa chọn riêng cho từng chữ, nên không gì lộ chữ nào sai và đoán mò gần như không trúng. Bàn phím hợp với câu cược vì chưa chấm gì cho tới khi bấm "Từ này đúng rồi"; chặng chính tả thường vẫn là thẻ chạm một lần.
   - Bàn phím **luôn hiện** trong lúc sửa (câu cược thường phải sửa nhiều chỗ), phím mờ cho tới khi chọn một chữ; nút "Từ này đúng rồi" luôn hiện và bấm được, kể cả khi đang chọn chữ. Bấm nút thì cả hai **mờ dần tại chỗ và giữ nguyên khoảng trống**: không gì trên màn hình xê dịch đúng lúc người chơi đang nhìn vào từ.
   - Xóa là chữ biến mất, từ khép lại: hàng ô luôn là đúng từ đang có. **"↺ Hoàn tác"** (góc phải hàng "Thay bằng") gỡ từng lần sửa, mới nhất trước, xóa hay thay đều được; chữ quay về đúng chỗ và sáng lên một nhịp. Xóa nhầm vì thế không phải thua chắc, và không cần nhớ chữ cũ.
   - **Thay xong không báo đúng hay sai.** Chữ đã thay chỉ được tô để biết mình đã đổi chỗ nào. Chạm lại chữ đó thì chữ gốc nằm trong 3 lựa chọn, để đổi ý.
   - Nút **"Từ này đúng rồi"** có ngay từ đầu. Bấm thì mới chấm: từ đúng chính tả thì sang bước 2, còn sai chỗ nào là thua.
   - **Chốt rồi chờ kết quả.** Bấm nút là chốt, không sửa được nữa. Tiêu đề thành "Cùng xem nào…", từ chuyển Ink 300 như chữ đang được chấm ở bài đọc to, mảnh đang cược đập như nhịp tim. Lặng 0,5 giây, rồi **một vệt sáng quét qua cả từ** (0,8 giây, chậm dần về cuối từ). Sau đó kết quả hiện trên cả từ cùng lúc. Server chấm ngay; chỉ việc hiện kết quả là chờ.
   - **Thua thì nói rõ từng chỗ.** Kết quả xếp theo các ô của từ lúc hiện ra, không so từng chữ của từ đã gõ (xóa một chữ làm từ khép lại, so theo chữ thì mọi chữ sau nó lệch đi): chữ **đã sửa đúng** chuyển xanh; **mọi chỗ còn sai** chuyển đỏ và lắc, giữ đúng chữ người chơi đã để; **chữ đúng bị xóa nhầm** hiện lại thành ô trống viền đỏ nét đứt; chữ thừa đã xóa đúng không có ô nào. 1,3 giây sau, chỗ sai hiện chữ đúng (vẫn đỏ), chữ thừa còn sót bị gạch ngang.
2. **Trọng âm:** từ đã sửa đúng tách thành âm tiết. Chạm âm tiết được nhấn. Chạm là chốt, cùng nhịp với bước 1: ô đã chọn nhấc lên viền Blue, các ô khác mờ, lặng 0,4 giây, vệt sáng quét qua ô đó (0,6 giây), rồi mới có kết quả. Đây là câu trọng âm duy nhất hiện chữ mà không cho nghe trước. Nếu các nghĩa của từ nhấn khác nhau (*attribute*: danh từ AT·trib·ute, động từ at·TRIB·ute), một câu ví dụ của đúng nghĩa được hỏi hiện ở đây, từ được tô, để người chơi tự đoán nghĩa (và từ loại); từ đã viết đúng nên không cần che. Từ nhấn một cách thì không có câu.

Sai ở bất kỳ đâu là thua ngay. Ví dụ: *preskribtion* → sửa k thành c, b thành p → *prescription* → pre · **SCRIP** · tion.

Luật đi kèm:

- Trước khi chọn, màn hình nói rõ phải làm gì và độ khó (ví dụ "Một từ dài 12 chữ cái: sửa hết lỗi chính tả, rồi tìm trọng âm"), cùng phần được và mất. Không nói số chữ sai. Bản dịch cũng không được lộ qua số ít hay số nhiều. Từ chỉ hiện sau khi đã chọn.
- **Chỉ cược mảnh vừa kiếm được, chưa đặt vào tranh.** Mảnh đã ghép không bao giờ mất.
- Số mạng còn lại không có tác dụng ở câu cược.
- Thua cược thì hết lượt, không được chơi lại.
- **Không có đồng hồ đếm ngược.** Kịch tính của câu cược nằm ở lúc chốt và lúc chờ kết quả, không ở việc ép giờ: ép giờ làm câu cược giống bài thi, phạt người đọc chậm và người có cuộc gọi đến. Mở từ điển tra cũng không chặn được bằng đồng hồ, và chỉ thiệt cho chính người chơi: không có bảng xếp hạng, không đụng LP hay SRS. Nếu nhật ký cho thấy câu cược hay bị kẹt rất lâu mà thắng nhiều bất thường thì chỉnh độ khó, không thêm đồng hồ.
- Cả bộ sưu tập chỉ còn thiếu 1 mảnh thì không mời cược, vì không có chỗ cho mảnh thứ hai.

**Độ khó:** nhắm tỷ lệ thắng khoảng 50–60%. Thắng trên 50% là đáng cược, nên dễ hơn mức này thì ai cũng cược, khó hơn thì ai cũng dừng. Ước tính, nếu mỗi chữ sửa đúng 85%, dừng đúng lúc 90% và trọng âm đúng 78%: 1 chữ sai khoảng 60%, 2 chữ khoảng 51%, 3 chữ khoảng 43%. Vì vậy phần lớn lượt có 1 hoặc 2 chữ sai, 3 chữ thì hiếm; chơi thử rồi chỉnh tỷ lệ.

### Chơi lại khi hết mạng

Hết mạng ở lần chơi đầu thì được chơi lại **một lần**, từ đầu chặng đang dở:

1. Câu cuối hiện xong đáp án đúng, rồi một sheet mở ngay trên màn chơi (frame 10.8a): Syllie `oopsSquish`, "Tiếc quá, hết mạng rồi", "Chơi lại chặng “Trọng âm” với 3 mạng mới. Chặng đã qua được giữ nguyên.", hai nút **"Xem quảng cáo để chơi lại"** (Premium: "Chơi lại") và **"Để sau"**. Không đếm ngược, không ép.
2. "Để sau", hoặc vuốt sheet xuống, sang màn kết quả (10.14a): các từ đã sai kèm đáp án và nút nghe, luôn miễn phí, và cùng lời mời đó.
3. Chơi lại **từ câu đầu của chặng hết mạng**, với 3 mạng mới. Các chặng đã qua được giữ, thanh tiến độ bắt đầu sau chúng. Vẫn những từ đó, nhưng đổi thứ tự câu và vị trí các đáp án.
4. Qua nốt các chặng thì nhận 1 mảnh. Không có câu cược. Màn kết quả chỉ hiện từ sai của lần chơi lại: từ sai lần đầu đã có đáp án lúc chơi.

Luật đi kèm:

- **Một luật cho mọi lối vào.** Xem ở sheet, ở màn kết quả, hay ở màn chính sau khi thoát ra rồi vào lại đều chơi lại đúng chặng đó. Không có chuyện "xem ngay mới được lợi hơn".
- **Không hồi mạng để chơi tiếp câu đang dở.** Mạng vẫn có nghĩa: muốn có mảnh phải qua trọn một chặng với 3 mạng.
- **Quảng cáo đổi lấy một lần chơi lại chặng đang dở, không đổi lấy mạng giữa chừng, mảnh tranh hay lượt mới.** Người chơi vẫn phải tự vượt qua. Không bán mạng, không bán mảnh.
- **Premium chơi lại không cần quảng cáo,** nút ghi "Chơi lại". Người dùng không bị giới hạn gói free cũng vậy.
- **Không tải được quảng cáo thì cho chơi lại luôn.** Tự đóng quảng cáo giữa chừng thì chưa được chơi lại, vẫn ở sheet (hoặc màn kết quả) và mở quảng cáo lại được.
- **Sheet chỉ hiện ở lần chơi đầu.** Chơi lại vẫn hết mạng, hoặc thua cược, thì sang thẳng màn kết quả.
- **Chọn "Để sau" thì vẫn chơi lại được cho đến khi lượt mới mở.** Đã bắt đầu chơi lại thì chơi đến khi xong, lượt mới chờ sau đó.
- Không chèn quảng cáo nào khác trong trò này hay ngay sau nó.

**Hợp đồng với backend** (FRONTEND_FLOW §19, backend `docs/daily-challenge.md` §7): `GET /me/puzzle` gửi `replaySegment` (`match` / `stress` / `spelling`: chặng hết mạng) khi `state = replay`; kế hoạch của `POST …/replay` gửi `startSegment` (cùng giá trị), và `replayEvents` chấm lần chơi lại bắt đầu từ chặng đó, các chặng trước tính là đã qua. Server lấy chặng đó từ `lostStage` trong kết quả commit của lần chơi đầu. Cả hai trường đều tuỳ chọn: lần chơi đầu commit trước khi có luật này thì không có chúng, app chơi lại cả lượt từ đầu và lời mời dùng câu cũ ("Vẫn những từ này, 3 mạng mới…"). `PuzzleBackendParityTests` chạy cả phần `replay` của fixture.

**Giữ độ khó công bằng:** nhắm khoảng 15–20% lần chơi đầu hết mạng, và chỉnh độ khó theo mức này, không theo doanh thu quảng cáo. App có tiền khi người chơi thua, nên cần một mốc cố định để không làm đề khó dần lên.

### Khi nào có lượt chơi

**Lượt chơi phải học mới có: cứ 2 ngày có học thì mở 1 lượt.** Trò chơi kéo người ta về buổi học, và mỗi lượt đủ hiếm để đáng cân nhắc khi cược.

- **Ngày có học** là ngày hoàn thành ít nhất một buổi học, kiểu nào cũng được. Cùng cách tính với số ngày học trong Hành trình, theo giờ của người học. Học nhiều buổi trong một ngày vẫn tính là một.
- Các ngày không cần liền nhau. Nghỉ không mất tiến độ. Không có chuỗi ngày, không có thông báo nhắc.
- **Lượt đầu tiên mở ngay** khi đủ 6 từ (xem "Lối vào ở Trang chủ"), không phải chờ đủ ngày.
- **Giữ tối đa 1 lượt.** Lượt đã mở không hết hạn. Khi còn lượt chưa chơi hoặc đang chơi dở thì ngày học không được cộng thêm, để không dồn lượt chơi một loạt.
- Bắt đầu đếm cho lượt sau khi lần chơi đầu kết thúc, kể cả khi còn được chơi lại. Một ngày học chỉ tính cho một lượt: ngày đã dùng để mở lượt này thì không tính tiếp cho lượt sau. Ngoài trường hợp đó, ngày chơi xong mà có học thì được tính, học trước hay sau khi chơi đều như nhau.
- Không bán lượt chơi. Premium và gói free mở lượt như nhau.

**Số ngày học cần có là cấu hình ở server** (`PUZZLE_STUDY_DAYS_PER_TURN`, số nguyên từ 1, mặc định 2), đổi được mà không cần cập nhật app:

- App không ghi cứng số 2. Server trả số ngày còn thiếu và app hiện đúng số đó.
- Số mới áp dụng từ lần đếm kế tiếp. Người đang đếm dở giữ số cũ, để không ai thấy "còn 1 ngày" bỗng thành "còn 2 ngày".

**Trong một lượt**

- Thoát giữa chừng thì quay lại đúng chỗ đang dở, kể cả màn chọn cược và câu cược. Câu đã trả lời không làm lại được.
- Qua 0 giờ không ảnh hưởng gì đến lượt đang dở.
- Đề được tạo khi mở màn chính lần đầu của lượt đó, rồi giữ nguyên đến hết lượt. Từ học sau lúc đó có thể vào lượt sau.
- **Mảnh đã kiếm được mà chưa ghép thì giữ mãi.** Lần mở sau được ghép trước rồi mới chơi.

### Lối vào ở Trang chủ

Một card ngay dưới "Bài học hôm nay" (frame 10.0 và 10.0a), chỉ làm khi có bản thật.

- **Ẩn đến khi xong buổi học đầu tiên,** để ngày đầu chỉ có một việc là học. Sau đó card luôn ở đó.
- **Mở khi có 6 từ đã học với nghĩa không trùng nhau.** Chưa đủ thì card ghi "Học thêm N từ để mở" và không bấm được. Đã đủ từ thì học hay chơi không bao giờ làm nó khoá lại như vậy nữa.

Sau khi đã mở, card hiện dòng đầu tiên đúng trong bảng, và luôn bấm được để xem tranh:

| Khi nào | Card ghi |
|---|---|
| Đã sưu tập đủ bộ | "Bạn đã sưu tập đủ bộ tranh năm 2027" |
| Có mảnh chưa ghép | "Có mảnh tranh chờ ghép" |
| Đang chơi dở | "Đang chơi dở" |
| Có lượt mới | "Có lượt chơi mới" |
| Hết mạng, chưa chơi lại | "Còn 1 lần chơi lại" (màn chính ghi rõ chặng: "Còn 1 lần chơi lại chặng “Trọng âm”, với 3 mạng mới") |
| Còn thiếu 1 ngày, hôm nay chưa được tính | "Học hôm nay để chơi tiếp" |
| Còn lại | "Học thêm N ngày để chơi tiếp" |

### Màn chính của trò chơi

Frame 10.1 và 10.1a–f. Mở từ card ở Trang chủ, gồm hai phần:

1. **Lượt chơi:** bức đang ghép, tình trạng lượt và luật chơi. Nút hành động ghim ở đáy màn.
2. **Bộ sưu tập:** xem trước 4 ô quanh bức đang ghép, số bức đã xong, và "Xem tất cả" mở màn Bộ sưu tập (mục 3).

| Khi nào | Nút |
|---|---|
| Có mảnh chưa ghép | "Ghép mảnh" |
| Có lượt mới / đang dở | "Bắt đầu" / "Chơi tiếp" |
| Còn lần chơi lại | "Xem quảng cáo để chơi lại" (Premium: "Chơi lại") |
| Còn thiếu 1 ngày, hôm nay chưa học | "Học ngay", mở thẳng bài học |
| Còn lại | "Xong" |

### Giải thích cho người chơi

Frame 10.1 và 10.1e.

**Luật hiện sẵn ở màn chính,** hai dòng: "Có 3 mạng, mỗi lần sai mất một." và "Qua ba chặng để ghép một mảnh." Câu cược và lượt chơi lại chỉ giải thích khi gặp.

Khi còn ít từ, lượt chơi có thể lặp từ hoặc ít câu hơn. Cơ chế này **không hiện sẵn trên màn hình**; ai muốn hiểu thì chạm ⓘ.

**Dòng đầu của card ở màn chính,** ngăn với luật chơi bằng một đường kẻ: "Lượt này: 6 cặp từ, 4 câu trọng âm, 3 câu chính tả, 1 câu cược", cuối dòng có ⓘ. Phần nào bằng 0 thì bỏ, không ghi "0 câu". Chưa có lượt mới thì thay bằng số ngày học còn thiếu, cùng câu chữ với card ở Trang chủ.

**Chạm ⓘ mở popover:**

| Khi nào | Câu trong popover |
|---|---|
| Luôn có | "Câu hỏi lấy từ những từ bạn đã học." |
| Có từ dùng lại trong lượt, hoặc có từ của lượt gần nhất | "Vài từ sẽ gặp lại vì bạn chưa học nhiều từ phù hợp. Học thêm từ mới để gặp nhiều từ khác hơn." |
| Dưới 4 câu trọng âm, dưới 3 câu chính tả, hoặc không có câu cược vì thiếu từ | "Lượt này ít câu hơn vì chưa đủ từ phù hợp cho mọi phần chơi." |

- ⓘ luôn có và trông như nhau, không chấm đỏ, không tự mở.
- Không ghi số từ đã học: người học nhiều từ vẫn có thể gặp lại, nếu ít từ hợp trọng âm hoặc chính tả.
- Không hứa "học thêm N từ là hết lặp", vì còn tuỳ từ đó có hợp trọng âm và chính tả không.
- Card khoá ở Trang chủ chỉ ghi "Học thêm N từ để mở".
- Chữ trên màn hình không đánh số và không dùng từ "đề", vì trông như bài kiểm tra; luôn gọi là "lượt". "Đề" chỉ dùng trong tài liệu, để chỉ bộ câu hỏi của một lượt.

### Màn hình kết quả

- **Có mảnh:** ghép tranh trước (mục 3), rồi hiện các từ đã sai kèm đáp án đúng và nút nghe, và số ngày học cần để mở lượt sau.
- **Hết mạng ở lần chơi đầu:** tới sau "Để sau" ở sheet mời chơi lại (10.8a). Syllie `oopsSquish` trên tiêu đề "Tiếc quá, hết mạng rồi", các từ đã sai, rồi cùng lời mời chơi lại chặng đang dở.
- **Thua cược, hoặc chơi lại vẫn hết mạng:** các từ đã sai và số ngày học cần để mở lượt sau. Không hiện tranh, để không nhắc lại thứ vừa hụt. Thua cược: Syllie `oopsSlip` trên tiêu đề "Tiếc ghê, suýt nữa là hai mảnh"; chơi lại vẫn hết mạng: như trên, `oopsSquish` và "Tiếc quá, hết mạng rồi".
- Syllie chạy phản ứng một lần (120pt) rồi về idle, như khi trả lời sai trong bài; giảm chuyển động thì chỉ giữ tư thế.

### Không ảnh hưởng việc học

Học thì mở lượt chơi, còn chơi thì không tác động ngược lại. Kết quả không đổi lịch ôn FSRS, không tính tiến độ phát âm, không cộng LP, không tính là ngày học và không chặn Daily Lesson.

## 2. Âm thanh và hiệu ứng

Nguyên tắc: hiệu ứng phải cho biết điều gì vừa xảy ra, và không bắt người chơi chờ. Phản hồi bắt đầu ngay khi chạm. Trừ lúc đọc từ và màn kết, không hiệu ứng nào chặn thao tác quá 0,5 giây.

| Khoảnh khắc | Hình | Âm thanh | Rung |
|---|---|---|---|
| Chạm thẻ, âm tiết, chữ | Lún xuống theo cạnh dày | Tiếng chạm (có sẵn) | Lựa chọn |
| Đúng | Ô chuyển xanh, nảy nhẹ | Tiếng đúng (có sẵn), lần nào cũng như nhau | Đúng |
| Sai | Ô lắc, một mạng vỡ ra | Tiếng sai (có sẵn) | Sai |
| Nối đúng một cặp | Hai thẻ bay vào nhau rồi tan, cặp mới hiện ra | Như "Đúng" | Đúng |
| Đáp án trọng âm | Âm tiết nhấn phồng nhẹ (1,06 lần), IPA hiện dưới đề | Trả lời đúng: không đọc lại, vì đã nghe. Sai, và câu cược: đọc từ | Không |
| Sửa xong chính tả | Chữ sai bị ném đi, chữ đúng bay từ thẻ vào ô, cả từ chuyển xanh (cùng hiệu ứng với bài Sửa lỗi chính tả) | Chỉ đọc từ khi trả lời sai | Đúng hoặc sai |
| Sang chặng mới | Tên chặng và cách chơi lướt vào, khoảng 1,4 giây để kịp đọc, chạm để bỏ qua | Tiếng chuyển chặng | Không |
| Câu cược | Nền chuyển vàng nhạt, mảnh tranh úp vừa kiếm được đứng giữa và phồng theo nhịp | Nhịp trầm lặp lại, dừng khi đã chọn | Không |
| Chốt câu cược (bước 1 và 2) | Bàn phím và nút mờ dần tại chỗ (bước 1) hoặc ô đã chọn nhấc lên, các ô khác mờ (bước 2); chữ chuyển Ink 300, mảnh cược đập như nhịp tim; lặng rồi một vệt sáng quét qua | Một nhịp trầm của câu cược | Lựa chọn |
| Xong bước 1 câu cược | Cả từ chuyển xanh, các ô nảy nhẹ tại chỗ, rồi tách thành các âm tiết | Tiếng đúng, không đọc từ | Đúng |
| Thắng cược | Một mảnh úp tách thành hai, pháo giấy | Tiếng thắng | Đúng |
| Thua cược | Mảnh úp mờ dần, không có hiệu ứng buồn. Thua ở bước 1: chữ đã sửa đúng xanh, chỗ sai đỏ và lắc, 1,3 giây sau hiện chữ đúng | Tiếng sai | Sai |
| Ghép đúng mảnh | Mảnh khớp vào ô rồi lật lên, lộ phần tranh | Tiếng khớp | Đúng |
| Ghép nhầm ô | Mảnh bật về khay, không màu đỏ | Không | Lựa chọn |
| Ghép xong tranh | Tranh sáng lên, tên tranh hiện ra, pháo giấy (không có Syllie: cậu ấy bay ngang sẽ che bức tranh) | Đoạn nhạc ngắn, khoảng 2 giây | Đúng |
| Đủ 12 bức | Sau khi ghép xong bức cuối: màn chúc mừng, 12 bức lần lượt hiện ra, pháo giấy | Như ghép xong tranh | Đúng |

- **Đọc từ và tiếng hiệu ứng không chồng nhau.** Đọc từ bắt đầu sau 0,35 giây, khi tiếng đúng hoặc sai đã nhỏ hẳn.
- **Câu nào cũng tự sang câu sau,** để nhịp chơi không đứt. Thời gian giữ lại: trọng âm đúng 0,6 giây (câu cược 1,1 giây vì còn đọc từ); chính tả đúng 0,75 giây; câu sai 1,9 giây để kịp thấy đáp án. Từ sai còn được xem lại ở màn kết quả. Câu cược chờ thêm trước khi hiện kết quả (1,3 giây ở bước 1, 1 giây ở bước 2), và thua ở bước 1 thì giữ thêm 1,3 giây cho bước hiện chữ đúng. Đây là ngoại lệ duy nhất của "không bắt người chơi chờ": câu cược tối đa một lần mỗi lượt, và lúc chờ chính là phần kịch tính.
- **Đúng liên tiếp không đổi âm thanh.** Bản đầu có nốt cao dần theo chuỗi đúng, chơi thử thấy khó chịu nên đã bỏ.
- **Không có nhạc nền,** vì nó che mất phần nghe trọng âm.
- **Tắt tiếng vẫn chơi được.** Mọi kết quả đều có hình đi kèm. Công tắc âm thanh và rung trong Cài đặt vẫn có hiệu lực.
- **Reduce Motion:** thay bay, lật, phồng, lắc và pháo giấy bằng đổi màu hoặc mờ dần. Câu cược không có vệt quét và nhịp tim, nhưng vẫn giữ khoảng chờ trước kết quả.
- **Tự đọc từ:** trò này là ngoại lệ của quy tắc "Âm thanh không tự phát" (`DESIGN_SYSTEM.md` 6.7): tự đọc ở mọi câu trọng âm, trừ câu cược, và sau khi trả lời.

Năm âm thanh riêng (chuyển chặng, nhịp câu cược, thắng cược, mảnh khớp, ghép xong tranh) là các file `challenge_*.wav`, tổng hợp bằng `python3 tools/daily_challenge_sounds.py`: muốn đổi tiếng thì sửa script rồi chạy lại. Tiếng chạm, tiếng đúng và tiếng sai dùng chung với vùng luyện tập.

## 3. Phần thưởng: ghép bộ sưu tập 12 bức tranh

**Mảnh tranh phải giành được, rồi tự tay ghép.** Đủ mảnh thì xong một bức, đủ 12 bức là xong bộ sưu tập.

### Luật

- Số mảnh mỗi lượt theo bảng "Kết quả của một lượt" (mục 1): 0, 1 hoặc 2.
- Mảnh đã kiếm được và mảnh đã ghép không bao giờ mất. Nghỉ bao lâu cũng không phải ghép lại từ đầu.
- Các bức ghép lần lượt, xong bức này mới sang bức sau. Có 2 mảnh mà bức hiện tại chỉ còn thiếu 1 thì mảnh thứ hai ghép vào bức kế tiếp.
- Người chơi thấy trước các ô trống và số mảnh ("3/5"), không thấy hình.

### Cách ghép

1. Kiếm được 1 mảnh nghĩa là được **ghép 1 mảnh**.
2. Khay hiện **3 mảnh úp mặt**: chỉ thấy hình dáng (cạnh thẳng, chỗ lồi, chỗ lõm), không thấy tranh. Còn dưới 3 mảnh thì hiện hết số còn lại.
3. Khung tranh hiện đường viền của mọi ô trống, không ô nào được gợi ý.
4. Người chơi chọn một mảnh, tìm ô khớp hình dáng rồi kéo vào. Chạm mảnh rồi chạm ô cũng được.
5. Khớp thì mảnh **lật lên và lộ phần tranh**. Sai ô thì mảnh bật về khay.
6. Mảnh không chọn ở lại khay cho lần sau, và một mảnh mới vào thay chỗ trống. Có 2 mảnh thì ghép hai lần liền nhau.

Luật đi kèm:

- **Ghép sai không mất gì, thử lại bao nhiêu lần cũng được.** Phần thử thách đã nằm ở lượt chơi. Sai 3 lần với cùng một mảnh thì ô đúng sáng nhẹ để không ai bị kẹt.
- **Chủ thể chính lộ ra sau cùng.** Mỗi bức có thứ tự đưa mảnh vào khay định sẵn: viền và cảnh nền trước, phần đắt nhất của chủ thể (ví dụ đầu con cá voi) ở cuối.
- **Mỗi mảnh chỉ khớp đúng một ô.** Ở bức 5 mảnh, các hình khác nhau rõ; càng nhiều mảnh thì hình càng gần giống nhau, phải nhìn kỹ hơn.
- **Không xoay mảnh,** vì trên màn hình nhỏ sẽ thành phiền hơn là vui.
- **Với VoiceOver,** chọn một mảnh là app tự đặt vào đúng ô, vì trò ghép dựa hoàn toàn vào nhìn.

### Số mảnh và độ chi tiết

Bốn mức, mỗi mức 3 bức. Người mới sớm có vài bức hoàn chỉnh; bức 15 mảnh là thử thách cuối bộ.

**Mức nào cũng một chủ thể trung tâm.** Mảnh được ghép úp mặt, theo hình dáng, nên chi tiết không giúp ghép; nó chỉ để xem khi mảnh lật lên. Số mảnh càng nhiều thì chủ thể càng nhiều thứ để khám phá, còn cảnh xung quanh vẫn tĩnh, để tranh không chật và mắt có chỗ nghỉ.

| Bức | Số mảnh mỗi bức | Tổng cộng dồn | Độ chi tiết |
|---|---|---|---|
| 1–3 | 5 | 15 | Một chủ thể lớn trải khắp khung, gần như không có gì khác |
| 4–6 | 8 | 39 | Chủ thể và một hai vật phụ |
| 7–9 | 10 | 69 | Chủ thể trong khung cảnh của nó, cảnh xung quanh tĩnh |
| 10–12 | 15 | 114 | Chủ thể tự nó đầy thứ để khám phá (ví dụ cả một thị trấn trên mai ốc); xung quanh tĩnh, chỉ có hoa văn và một hai vật nhỏ |

**Bao lâu thì đủ bộ,** nếu trung bình mỗi lượt được 1 mảnh:

| Số ngày học mở 1 lượt | Học mỗi ngày | Học 4 ngày/tuần | Một bức 15 mảnh, học 4 ngày/tuần |
|---|---|---|---|
| 1 | 3,7 tháng | 6,6 tháng | 4 tuần |
| **2 (mặc định)** | **7,5 tháng** | **13 tháng** | **7,5 tuần** |
| 3 | 11 tháng | 20 tháng | 11 tuần |

Bức đầu tiên cần khoảng 5 lượt: hơn một tuần nếu học mỗi ngày, hơn hai tuần nếu học 4 ngày một tuần.

Số mảnh mỗi bức không đổi được sau khi ra mắt, nên chốt sau khi biết số mảnh trung bình thật từ bản thử. Sau đó chỉ chỉnh tốc độ bằng số ngày học. Nếu bức 15 mảnh làm người chơi nản thì hạ số mảnh trước khi ra mắt, không tăng lượt chơi.

### Tranh như thế nào

Tranh là tác phẩm để sưu tầm, không phải minh hoạ giao diện. Không theo phong cách hay chủ đề minh hoạ của app.

- **Mỗi bức có một ý tưởng lạ** khiến người ta muốn nhìn lâu, ví dụ cá voi bơi qua thành phố đêm, chuyến tàu chạy dưới đáy biển. Cảnh tự do, không cần liên quan đến học từ.
- **Vẽ tay, được cách điệu:** hình khối do người vẽ thiết kế lại, bảng màu hẹp, phối cảnh phẳng; chiều sâu bằng các lớp chồng nhau, không bằng hiệu ứng ống kính. Không được trông như ảnh chụp rồi đổi phong cách; phép thử: "không ai chụp được tấm ảnh này".
- **Mỗi bức có tên.** Tên chỉ hiện khi ghép xong. Tên được dịch ra mọi ngôn ngữ của app, dài tối đa 2 dòng.
- **Một bộ, một chất liệu.** 12 bức trong bộ vẽ cùng chất liệu để nhìn ra là một bộ. Bộ 2027 là minh hoạ màu bột cách điệu kiểu sách tranh giữa thế kỷ 20 (ý tưởng, prompt và kết quả thử: [puzzle/2027.md](puzzle/2027.md)). Bộ sau đổi hẳn chất liệu, ví dụ khắc gỗ in màu, rồi cắt giấy nhiều lớp. Chất liệu chỉ chốt khi đạt ở cả một bức 5 mảnh lẫn một bức 15 mảnh.
- **Điều lạ phải có lý do.** Nó mọc ra từ một điều thật về chủ thể (một đặc tính, một tập tính hay một truyền thuyết) và kể được trong một câu: ốc sên mang nhà trên lưng, nên ngôi nhà ấy là cả một thị trấn; sếu bay về phương bắc khi xuân tới, nên mang theo ngôi nhà chúng ở cạnh suốt mùa đông. Một hình ảnh lạ mà không trả lời được "vì sao?" thì chỉ là lạ cho có, và dễ trùng với tác phẩm có sẵn (ngôi nhà bay gợi ngay phim *Up*).
- **Một điều lạ, còn lại phải hợp lý.** Điều lạ duy nhất là ý tưởng của bức (cá voi bay trên trời, thị trấn trên mai ốc); mọi thứ khác theo logic đời thường, và mỗi chi tiết phải trả lời được "vì sao nó ở đây?". Vật đặt đúng chỗ (thuyền không người thì đậu sát bến, buộc vào cọc), ánh sáng có nguồn (vệt vàng trên nước phải từ một cửa sổ hay ngọn đèn có thật), bóng phản chiếu khớp với vật, con vật làm việc hợp với nó. Không thêm vật chỉ để lấp chỗ trống. Khi soát, hỏi câu đó cho từng vật; vật nào không trả lời được thì sửa hoặc bỏ.
- **Một bức, một vùng văn hoá.** Nhà cửa, cây cối, con vật, đồ vật và phong cảnh trong một bức đều thuộc cùng một nơi: sếu đầu đỏ đi với nhà nông thôn mái tranh vùng núi Nhật, không đi với nhà gỗ cửa chớp kiểu châu Âu. Chỉ trộn khi chính việc trộn là ý tưởng của bức. Mỗi vật phải có thật ở đúng nơi và mùa đó (loài vật, loài cây, kiểu nhà): kiểm tra trước khi viết prompt, không chọn theo cảm giác "trông giống nước đó". Vẽ một vùng như người ở đó nhìn thấy đời thường, không dựa vào biểu tượng sáo mòn (núi Phú Sĩ, hoa anh đào sai mùa) hay biểu tượng tôn giáo (đền, chùa, cổng torii). Cả bộ trải qua nhiều vùng, vì người chơi ở nhiều nước.
- **Không mảnh nào trống.** Mảnh nào lật lên cũng có thứ để xem, kể cả ở vùng trời và nước.
- Không chữ, số, logo, chữ ký (AI hay viết sai), không người (dễ hỏng mặt và tay), không Syllie.

### Cách làm

Ảnh tạo bằng AI. AI vẽ một ảnh vuông nguyên; app cắt bằng bốn khuôn (5, 8, 10, 15 mảnh) dùng chung cho mọi bức.

1. Gen cùng một cảnh bằng vài chất liệu, chọn một cho cả bộ.
2. Làm một bức 15 mảnh trước, vì khó nhất. Duyệt xong thì dùng nó làm ảnh mẫu cho các bức còn lại.
3. Gen khoảng 20 ảnh, chọn 12 bức đẹp và khác nhau nhất về cảnh và màu.
4. Đặt khuôn cắt lên từng ảnh. Có mảnh trống thì sửa vùng đó hoặc gen lại. Rồi định thứ tự đưa mảnh vào khay.
5. Kiểm tra chữ méo, vật biến dạng, và xem ở cả bốn cỡ: 342pt (ghép và xem lớn), 190pt (màn chính), 163pt (bộ sưu tập), 64pt (Trang chủ). Ảnh ít nhất 2048 × 2048 px để lưu và chia sẻ vẫn nét.

Không ghi tên hoạ sĩ vào prompt. Công cụ phải cho phép dùng ảnh trong app thương mại và cho người dùng chia sẻ lại.

Mỗi bộ có một file riêng (`docs/puzzle/<năm>.md`) giữ đoạn Style chung, prompt từng bức và kết quả thử.

**Prompt đi theo khối, đoạn Style luôn đứng đầu** và giống hệt nhau ở cả 12 bức; mô tả bức tranh đến sau: `STYLE` → `SCENE` → `SUBJECT` → `AROUND IT` → `COLOUR` → `COMPOSITION` → `EXCLUDE`. Khi có ảnh mẫu phong cách thì dùng nó cho mọi bức sau. Đoạn Style phải tả sự cách điệu (hình khối thiết kế lại, bảng màu hẹp, phối cảnh phẳng, không hiệu ứng ống kính), không chỉ tên chất liệu: chỉ đổi tên chất liệu thì AI vẫn dựng cảnh như ảnh chụp rồi phủ chất liệu lên.

Dòng `COMPOSITION` đổi theo số mảnh:

- 5 mảnh: `Simple and bold, one large subject that fills most of the frame, readable at a very small size. Only [liệt kê các thứ được có]; nothing else.`
- 8 mảnh: `One large central subject with one or two secondary elements; calm surroundings.`
- 10 mảnh: `One central subject in its setting; the setting is calm and simple so the subject stands out.`
- 15 mảnh: `A clear hierarchy: one central subject that is itself full of small things to discover; calm surroundings with pattern and one or two small elements, room for the eye to rest. Every area still has pattern or texture to look at, no blank regions.`

### Bộ sưu tập

- **Mở được từ hai chỗ** (frame 10.16) bằng cùng một khối xem trước: từ màn chính của trò chơi ("Xem tất cả") là **sheet toàn màn**, ✕ đóng là về màn chính; từ **Hồ sơ** là màn riêng có nút quay lại, như trước.
- Ở Hồ sơ (frame 10.19), khối này nằm ngay dưới card Tier, vì đều là thứ người học đã giành được. Chỉ hiện khi đã ghép ít nhất một mảnh, và chỉ để ngắm, không có nút chơi.
- Luôn hiện đủ 12 ô, kể cả khi chưa có mảnh nào.
- Bức đã ghép: hiện hình, dưới hình là **tên bức tranh** (tối đa 2 dòng), chạm để xem lớn. Bức đang ghép: các mảnh đã có và "3/8 mảnh". Bức chưa tới: ô trống, chỉ ghi số mảnh, không lộ tên.
- **Chạm một bức đã ghép mở phòng tranh** (frame 10.17–10.17c): tường màu ngà, mỗi lúc một bức trong khung đen mờ có mat, dưới mép phải là biển tên kiểu bảo tàng, hai dòng: tên tranh in nghiêng, rồi "Bức 3/12 · 5 mảnh" (không năm, không ngày). Vuốt dọc bức tường qua cả 12 bức, kể cả bức đang ghép (các mảnh đã có, "Bức 5/12 · đã ghép 5/8") và bức chưa tới (khung trống, không lộ hình hay tên). Không vẽ phòng, không có đèn. Chạm tranh để xem toàn màn và phóng to. Từ iOS 18, phòng tranh phóng ra từ ô tranh trong lưới và thu về ô của bức đang xem khi đóng; iOS 17 trượt lên như sheet toàn màn.
- **Bức đã ghép xong có thể lưu vào máy hoặc chia sẻ,** từ phòng tranh. Lưu là tranh trơn, để dùng làm hình nền; chia sẻ là tranh treo trong khung kèm biển tên. Bức chưa xong thì không.

### Bộ tranh theo năm

Bộ tranh mang tên theo năm, ví dụ "bộ tranh năm 2027". **Năm là tên của bộ, không phải hạn chót:**

- Sang năm mới vẫn ghép tiếp bộ đang dở, xong mới sang bộ mới. Không mất mảnh nào.
- Người mới bắt đầu bằng bộ mới nhất. Xong bộ đó mà còn bộ cũ chưa có thì ghép tiếp bộ cũ.
- Có từ hai bộ thì màn Bộ sưu tập có hàng chip năm, mới nhất trước và được chọn khi mở. Mỗi lúc hiện một bộ, không có "Tất cả", để màn luôn dài 12 bức dù chơi bao nhiêu năm.
- Đặt tên theo năm nghĩa là người chơi sẽ chờ bộ của năm sau: mỗi năm cần thêm 12 bức, cùng một chất liệu mới.
- Tranh tải từ server, nên ra bộ mới không cần cập nhật app.

### Khi đã đủ bộ

- **Lúc vừa đủ** (frame 10.14e): sau khi ghép mảnh cuối là màn "Chúc mừng bạn! Bạn đã sưu tập đủ bộ tranh năm 2027.", liệt kê cả 12 bức. Chỉ xảy ra một lần. Sau đó mới tới các từ đã sai của lượt đó.
- **Màn chính từ đó về sau** (frame 10.1f) là một màn khác hẳn: 12 bức ghép thành một tấm poster có khung, kèm câu "Bạn đã sưu tập đủ bộ tranh năm 2027". Không còn tranh đang ghép, dòng mạng hay luật chơi. Nút chính "Xem bộ sưu tập", nút phụ "Chơi một lượt" chỉ hiện khi có lượt.
- **Card ở Trang chủ** ghi cùng câu đó, thay cho dòng trạng thái và số mảnh.
- Các lượt sau chỉ để luyện từ: không có mảnh mới, câu cược hay lần chơi lại, và không ghép lại tranh cũ. Màn kết quả (10.14f) chỉ có các từ nên xem lại; không sai câu nào thì có lời khen.

**Cái giá:** không có điểm và kỷ lục, nên sau khi đủ bộ trò chơi chỉ còn là bài luyện ngắn. Một số người sẽ nghỉ chơi lúc đó, với đa số là sau khoảng một năm; bộ của năm mới là lý do để quay lại.

### Thời điểm làm tranh

1. **Ra mắt:** có đủ 12 bức.
2. **Mỗi năm một bộ 12 bức,** với chất liệu khác. Không ra dày hơn: nhiều tranh quá thì mỗi bức mất giá. Số mảnh mỗi bức của bộ sau quyết định lúc đó.

Tranh cho bản thử: xem mục 8.

### Các cách đã cân nhắc và không chọn

**Cách nhận và ghép mảnh**

| Cách | Lý do |
|---|---|
| Chơi xong là có mảnh, kể cả hết mạng | Trả lời bừa cũng nhận được, nên mảnh tranh không còn đáng cố |
| Hết mạng vẫn chơi tiếp, chỉ mất quyền cược | Mất độ căng và ý nghĩa của mạng |
| Xem quảng cáo để hồi mạng và chơi tiếp câu đang dở | Thành bán mạng lấy quảng cáo: thua là xem quảng cáo rồi gần như chắc có mảnh; và nếu chỉ áp dụng ở popup thì cùng một quảng cáo đổi được hai thứ khác nhau (luật ẩn). Chọn chơi lại từ đầu chặng đang dở |
| Chơi lại cả lượt từ câu đầu | Phải làm lại cả những chặng đã qua, chán và không thêm gì cho việc học |
| Cược bằng từ chưa học | Phần lớn là đoán mò, không tự lượng sức được |
| Câu cược cực khó | Thắng dưới 50% thì cược không đáng, ai cũng dừng |
| Cược điểm, cộng hoặc trừ nửa | Điểm chỉ để so kỷ lục, nên đang dưới kỷ lục thì cược không mất gì |
| Tổng điểm tuần | Thêm một con số phải theo dõi, trong khi mảnh tranh đã đủ làm phần được mất |
| Mảnh tự bay vào tranh, hoặc cho sẵn cả mảnh lẫn ô | Người chơi không thật sự ghép gì |
| Khay hiện mảnh ngửa | Lộ trước bức tranh |

**Nhịp chơi**

| Cách | Lý do |
|---|---|
| Mỗi ngày một lượt | Đủ bộ quá nhanh, và chơi được mà không cần học |
| Mỗi tuần một lượt | Bức đầu mất khoảng 5 tuần, người mới dễ bỏ trước khi ghép xong |
| Mở vào ngày cố định trong tuần | Bận đúng hôm đó là lỡ lượt |
| Giữ nhịp nhanh, vẽ thêm tranh | Nhiều tranh thì mỗi bức mất giá |

**Kiểu phần thưởng**

| Kiểu | Lý do |
|---|---|
| Tranh mới không giới hạn, mỗi bức 5 mảnh | Phải làm khoảng 73 bức một năm, không bao giờ xong |
| Ghép lại 12 bức từ đầu | Người chơi sẽ hỏi vì sao phải ghép lại bức đã có |
| Sưu tầm thẻ từ | Giống hệt Từ của tôi |
| Điểm cộng dồn theo mốc | Chỉ là con số, không có cảm giác sưu tầm |
| Sự kiện ghép tranh có hạn, có mảnh trùng (kiểu Duolingo) | Tạo áp lực sợ lỡ, có may rủi, và vẫn phải làm tranh theo từng đợt |
| Xu để mua đồ | Phải làm thêm cửa hàng và đồ để mua; dễ thành chơi vì xu |
| LP hoặc thứ hạng | LP đo công sức học; cộng ở đây thì trò chơi ảnh hưởng xếp hạng |
| Chuỗi ngày | Nghỉ một ngày là mất, tạo áp lực cạnh Daily |
| Rương mở ngẫu nhiên | Giống cờ bạc; rương trong app cũng đã là hình của Premium |
| Tem | Tem trong app đã có nghĩa là một ngày học |

## 4. Luật chọn từ

Các luật 1–5 áp dụng cho cả 7 đề mẫu và bản thật. Khi người học còn ít từ, bản thật được nới luật 1 và phần tỷ lệ của luật 3.

1. Một từ chỉ xuất hiện một lần trong một đề. Muốn gặp lại thì cách ít nhất 2 lượt (đề 1 rồi sớm nhất là đề 3) và ở kiểu khác.
2. **Nối từ:** không có hai nghĩa trùng nhau trong một đề (ví dụ *client* và *customer* đều là "khách hàng").
3. **Trọng âm:** chỉ dùng từ ít nhất hai âm tiết. Trọng âm thuộc về cách đọc của từng nghĩa, không phải của từ (*record*: danh từ REC·ord, động từ re·CORD), nên mỗi câu hỏi một nghĩa đã học. Khi các nghĩa của từ nhấn khác nhau (tính mọi nghĩa của từ, kể cả nghĩa chưa học, vì người học có thể biết nghĩa kia), câu hỏi nói rõ nghĩa nào: câu thường hiện từ loại và nghĩa, câu cược gợi bằng câu ví dụ. Mọi nghĩa nhấn cùng một chỗ thì không hiện gì: nêu nghĩa không giúp trả lời. *Có nhiều nghĩa* không phải là điều kiện: *bank* nhiều nghĩa nhưng nhấn một cách. Chỗ từ điển cho hai cách nhấn (*address*, *detail*), dùng cách mà IPA của nghĩa đó ghi. Tối đa 3 trong 4 câu nhấn cùng vị trí, và tỷ lệ đổi theo lượt để không đoán được câu cuối.
4. **Chính tả:** lỗi phải là lỗi người học hay mắc (chữ đôi, nguyên âm không nhấn, chữ thừa). Mỗi lỗi sửa bằng cách thay một chữ bằng đúng một chữ khác, hoặc xoá một chữ; không có lỗi thiếu chữ (*aford*), vì khi đó không có chữ nào sai để chạm. Từ viết sai không được là một từ có thật, và chỉ một cách sửa cho ra từ đúng. Không dùng biến thể Anh–Mỹ (*advertize*).
5. Mỗi chặng xếp từ dễ đến khó.

Bản thật có thêm các luật:

6. **Chỉ lấy từ người học đã học.** Từ nhiều nghĩa chỉ tính là một từ, và chỉ dùng nghĩa đã học.
7. **Thứ tự ưu tiên khi chọn từ cho một chặng.** Đây là ưu tiên, không phải điều kiện chặn, nên thiếu từ vẫn ra được đề:
   1. chưa dùng trong đề này;
   2. không có trong đề gần nhất;
   3. từng sai trong trò này và chưa trả lời đúng lại, mỗi chặng tối đa một từ;
   4. lâu chưa gặp nhất ở kiểu chơi đó. Từ chưa gặp bao giờ đứng trước, từ mới học đứng đầu.

   Trong một chặng không bao giờ lặp từ. Chính tả gặp lại từ cũ thì đổi sang lỗi sai khác nếu có.
8. **Đề phải dùng lại từ giữa các chặng** thì thứ tự luôn là Chính tả → Trọng âm → Nối từ. Hai chặng sau đều hiện từ viết đúng, nên đứng trước chính tả là lộ đáp án.
9. **Có bao nhiêu câu hợp lệ thì hỏi bấy nhiêu:** trọng âm 0–4 câu, chính tả 0–3 câu. Chặng 0 câu thì bỏ. Nối từ luôn đủ 6 cặp.
10. **Câu cược** dùng một từ chưa có trong đề, từ 8 chữ cái và 3 âm tiết trở lên, có một nghĩa đã học có dữ liệu trọng âm (và có câu ví dụ, khi các nghĩa của từ nhấn khác nhau), và ít nhất hai lỗi chính tả ở hai chỗ khác nhau, không sát nhau. Mỗi lần chọn ngẫu nhiên 1 đến 3 lỗi của từ đó để ghép lại, nên không phải soạn thêm nội dung và số chữ sai không đoán được. Từ ghép ra cũng phải theo luật 4. Không có từ phù hợp thì lượt đó không có câu cược. Hai câu cược gần nhau không dùng từ cùng đuôi: từ đuôi *-ation* luôn nhấn ở *-a-*, biết mẹo là thắng.
11. **Chính tả không chỉ là nguyên âm:** tối đa 2 trong 3 câu là lỗi đổi nguyên âm, nếu còn từ hợp với kiểu lỗi khác. Nếu không, người chơi chỉ cần soi nguyên âm.

Một đề đủ cần 14 từ khác nhau. Từ khoảng 28 từ thì hai đề liên tiếp có thể không trùng từ nào. Cả hai đều cần đủ từ hợp trọng âm và chính tả.

## 5. Bảy đề mẫu

Bảy đề này soạn trước luật 11, nên chưa theo luật đó: phần lớn lỗi ở chặng chính tả là đổi nguyên âm.

Từ, nghĩa và IPA lấy từ `vocab-pack-2.json` của backend, trừ *certificate* và *environment* ở câu cược. Cả 7 đề dùng 80 từ khác nhau, 18 từ gặp lại ở kiểu khác. Ở 28 câu trọng âm thuộc chặng chính, 14 câu nhấn âm đầu và 14 câu nhấn âm thứ hai. Âm tiết viết HOA là đáp án; trong trò chơi mọi âm tiết hiển thị như nhau.

### Đề 1: Nối từ → Trọng âm → Chính tả

**Nối từ:** nurse = y tá · price = giá · password = mật khẩu · salary = lương · screen = màn hình · cheap = rẻ

**Trọng âm**

| Câu | Từ | Đáp án | IPA | Nghe trước |
|---|---|---|---|---|
| 1 | fever | **FE** · ver | /ˈfiːvər/ | Có |
| 2 | device | de · **VICE** | /dɪˈvaɪs/ | Có |
| 3 | hospital | **HOS** · pi · tal | /ˈhɑːspɪtl/ | Có |
| 4 | expensive | ex · **PEN** · sive | /ɪkˈspensɪv/ | Có |

**Chính tả**

| Câu | Hiện trên màn hình | Nghĩa gợi ý | Chữ sai | Cách sửa | Đáp án |
|---|---|---|---|---|---|
| 1 | affort | đủ tiền mua | t (chữ thứ 6) | k / d / p / b / Xóa | d → afford |
| 2 | medecine | thuốc | e (chữ thứ 4) | y / a / i / o / Xóa | i → medicine |
| 3 | custumer | khách hàng | u (chữ thứ 5) | o / a / e / i / Xóa | o → customer |

**Câu cược:** qualafikation → qualification (a (chữ thứ 5) → **i**, k (chữ thứ 8) → **c**); rồi qual · i · fi · **CA** · tion /ˌkwɑːlɪfɪˈkeɪʃn/

### Đề 2: Trọng âm → Chính tả → Nối từ

**Trọng âm**

| Câu | Từ | Đáp án | IPA | Nghe trước |
|---|---|---|---|---|
| 1 | resign | re · **SIGN** | /rɪˈzaɪn/ | Có |
| 2 | campaign | cam · **PAIGN** | /kæmˈpeɪn/ | Có |
| 3 | pharmacy | **PHAR** · ma · cy | /ˈfɑːrməsi/ | Có |
| 4 | promotion | pro · **MO** · tion | /prəˈmoʊʃn/ | Có |

**Chính tả**

| Câu | Hiện trên màn hình | Nghĩa gợi ý | Chữ sai | Cách sửa | Đáp án |
|---|---|---|---|---|---|
| 1 | proffit | lợi nhuận | f (chữ thứ 4) | v / b / w / h / Xóa | (xoá) → profit |
| 2 | benifit | phúc lợi | i (chữ thứ 4) | a / e / y / o / Xóa | e → benefit |
| 3 | experiance | kinh nghiệm | a (chữ thứ 7) | o / i / e / u / Xóa | e → experience |

**Nối từ:** basket = giỏ · brand = thương hiệu · doctor = bác sĩ · website = trang web · pain = cơn đau · hire = tuyển dụng

**Câu cược:** superviser → supervisor (e (chữ thứ 9) → **o**); rồi **SU** · per · vi · sor /ˈsuːpərvaɪzər/

### Đề 3: Chính tả → Nối từ → Trọng âm

**Chính tả**

| Câu | Hiện trên màn hình | Nghĩa gợi ý | Chữ sai | Cách sửa | Đáp án |
|---|---|---|---|---|---|
| 1 | supplyer | nhà cung cấp | y (chữ thứ 6) | a / e / i / o / Xóa | i → supplier |
| 2 | appointmant | lịch hẹn | a (chữ thứ 9) | o / i / e / u / Xóa | e → appointment |
| 3 | warrenty | bảo hành | e (chữ thứ 5) | a / i / o / u / Xóa | a → warranty |

**Nối từ:** shelf = kệ · fever = sốt · refund = khoản hoàn tiền · software = phần mềm · colleague = đồng nghiệp · trend = xu hướng

**Trọng âm**

| Câu | Từ | Đáp án | IPA | Nghe trước |
|---|---|---|---|---|
| 1 | cashier | cash · **IER** | /kæˈʃɪr/ | Có |
| 2 | symptom | **SYMP** · tom | /ˈsɪmptəm/ | Có |
| 3 | journalist | **JOUR** · nal · ist | /ˈdʒɜːrnəlɪst/ | Có |
| 4 | department | de · **PART** · ment | /dɪˈpɑːrtmənt/ | Có |

**Câu cược:** certefacate → certificate (e (chữ thứ 5) → **i**, a (chữ thứ 7) → **i**); rồi cer · **TIF** · i · cate /sərˈtɪfɪkət/

### Đề 4: Nối từ → Chính tả → Trọng âm

**Nối từ:** cough = cơn ho · network = mạng · size = kích cỡ · resign = từ chức · launch = ra mắt · healthy = khỏe mạnh

**Chính tả**

| Câu | Hiện trên màn hình | Nghĩa gợi ý | Chữ sai | Cách sửa | Đáp án |
|---|---|---|---|---|---|
| 1 | excercise | tập thể dục | c (chữ thứ 3) | s / k / q / x / Xóa | (xoá) → exercise |
| 2 | salery | lương | e (chữ thứ 4) | i / a / o / u / Xóa | a → salary |
| 3 | stratagy | chiến lược | a (chữ thứ 6) | i / e / o / u / Xóa | e → strategy |

**Trọng âm**

| Câu | Từ | Đáp án | IPA | Nghe trước |
|---|---|---|---|---|
| 1 | demand | de · **MAND** | /dɪˈmænd/ | Có |
| 2 | profit | **PROF** · it | /ˈprɑːfɪt/ | Có |
| 3 | digital | **DIG** · i · tal | /ˈdɪdʒɪtl/ | Có |
| 4 | delivery | de · **LIV** · er · y | /dɪˈlɪvəri/ | Có |

**Câu cược:** compitater → competitor (i (chữ thứ 5) → **e**, a (chữ thứ 7) → **i**, e (chữ thứ 9) → **o**); rồi com · **PET** · i · tor /kəmˈpetɪtər/

### Đề 5: Trọng âm → Nối từ → Chính tả

**Trọng âm**

| Câu | Từ | Đáp án | IPA | Nghe trước |
|---|---|---|---|---|
| 1 | exchange | ex · **CHANGE** | /ɪksˈtʃeɪndʒ/ | Có |
| 2 | market | **MAR** · ket | /ˈmɑːrkɪt/ | Có |
| 3 | customer | **CUS** · tom · er | /ˈkʌstəmər/ | Có |
| 4 | employer | em · **PLOY** · er | /ɪmˈplɔɪər/ | Có |

**Nối từ:** diet = chế độ ăn · bargain = món hời · headline = tiêu đề báo · training = đào tạo · sneeze = hắt hơi · device = thiết bị

**Chính tả**

| Câu | Hiện trên màn hình | Nghĩa gợi ý | Chữ sai | Cách sửa | Đáp án |
|---|---|---|---|---|---|
| 1 | allargy | dị ứng | a (chữ thứ 4) | o / i / e / u / Xóa | e → allergy |
| 2 | pharmecy | hiệu thuốc | e (chữ thứ 6) | i / a / o / u / Xóa | a → pharmacy |
| 3 | applicent | ứng viên | e (chữ thứ 7) | o / i / a / u / Xóa | a → applicant |

**Câu cược:** enviranmant → environment (a (chữ thứ 6) → **o**, a (chữ thứ 9) → **e**); rồi en · **VI** · ron · ment /ɪnˈvaɪrənmənt/

### Đề 6: Chính tả → Trọng âm → Nối từ

**Chính tả**

| Câu | Hiện trên màn hình | Nghĩa gợi ý | Chữ sai | Cách sửa | Đáp án |
|---|---|---|---|---|---|
| 1 | innavation | sự đổi mới | a (chữ thứ 4) | e / o / i / u / Xóa | o → innovation |
| 2 | hospitel | bệnh viện | e (chữ thứ 7) | i / a / o / u / Xóa | a → hospital |
| 3 | delivary | việc giao hàng | a (chữ thứ 6) | i / e / o / u / Xóa | e → delivery |

**Trọng âm**

| Câu | Từ | Đáp án | IPA | Nghe trước |
|---|---|---|---|---|
| 1 | network | **NET** · work | /ˈnetwɜːrk/ | Có |
| 2 | basket | **BAS** · ket | /ˈbæskɪt/ | Có |
| 3 | privacy | **PRI** · va · cy | /ˈpraɪvəsi/ | Có |
| 4 | supplier | sup · **PLI** · er | /səˈplaɪər/ | Có |

**Nối từ:** injury = chấn thương · coupon = phiếu giảm giá · loyal = trung thành · download = tải xuống · client = khách hàng · symptom = triệu chứng

**Câu cược:** preskribtion → prescription (k (chữ thứ 5) → **c**, b (chữ thứ 8) → **p**); rồi pre · **SCRIP** · tion /prɪˈskrɪpʃn/

### Đề 7: Nối từ → Trọng âm → Chính tả

**Nối từ:** interview = buổi phỏng vấn · purchase = mua · sample = hàng mẫu · recover = hồi phục · employer = người sử dụng lao động · vacancy = vị trí trống

**Trọng âm**

| Câu | Từ | Đáp án | IPA | Nghe trước |
|---|---|---|---|---|
| 1 | promote | pro · **MOTE** | /prəˈmoʊt/ | Có |
| 2 | wallet | **WAL** · let | /ˈwɑːlɪt/ | Có |
| 3 | benefit | **BEN** · e · fit | /ˈbenɪfɪt/ | Có |
| 4 | appointment | ap · **POINT** · ment | /əˈpɔɪntmənt/ | Có |

**Chính tả**

| Câu | Hiện trên màn hình | Nghĩa gợi ý | Chữ sai | Cách sửa | Đáp án |
|---|---|---|---|---|---|
| 1 | headeche | đau đầu | e (chữ thứ 5) | i / a / o / u / Xóa | a → headache |
| 2 | revanue | doanh thu | a (chữ thứ 4) | e / i / o / u / Xóa | e → revenue |
| 3 | departmant | phòng ban | a (chữ thứ 8) | o / i / e / u / Xóa | e → department |

**Câu cược:** experiense → experience (s (chữ thứ 9) → **c**); rồi ex · **PE** · ri · ence /ɪkˈspɪriəns/

## 6. Bản thử trong Practice Lab

Mở từ card "Thử thách ghép tranh" trong Practice Lab; đó cũng là card sẽ đặt ở Trang chủ. Chạy đủ luật ở mục 1–3, trên máy, không gọi backend và không đụng việc học thật.

| | Bản thử làm thế nào |
|---|---|
| Đề | 7 đề tĩnh ở mục 5, hết thì quay lại đề 1 |
| Ngày học | Không có: xong lượt này là có lượt sau ngay ("Lượt tiếp theo") |
| Chơi lại khi hết mạng | Như bản thật, thêm nút "Lượt tiếp theo" để bỏ qua |
| Quảng cáo | Màn "Quảng cáo mẫu", không tải quảng cáo thật |
| Tranh | 12 bức cắt từ một ảnh demo, tên chỉ có tiếng Việt và tiếng Anh |
| Giọng đọc | Của máy, vì đề tĩnh không có file audio. Bản thật phát `audioUrl` của từng từ, lỗi thì dùng giọng của máy. Lúc âm tiết phồng lên là ước lượng |
| Bộ sưu tập | Mở từ màn chính. Chưa có khối ở Hồ sơ; bản thử chỉ có một bộ nên không có chip năm |

**Công cụ Lab** (nút bình thí nghiệm ở góc phải màn chính) để tới nhanh các trạng thái phải chơi nhiều tuần mới gặp: tới mảnh cuối của bức này hoặc của cả bộ, chơi như Premium, chia sẻ kết quả chơi thử, chơi lại từ đầu.

**Nhật ký** nằm trên máy, không có thông tin tài khoản. Mỗi lần chơi ghi: ngày giờ, đề, lần đầu hay chơi lại, kết quả, số mảnh, số mạng còn lại, số chữ sai của câu cược, các từ đã sai, thời gian mỗi chặng.

**Cách thử:** Lab không tự giới hạn lượt. Muốn đo theo nhịp thật thì người thử tự chơi một lượt sau mỗi 2 ngày có học; bảy đề đủ cho khoảng 2 tuần nếu học mỗi ngày. Người thử nên ở mức B1 trở lên, vì đề tĩnh không biết họ đã học từ nào.

**Bản thử cần trả lời**

| Câu hỏi | Mức mong đợi | Nếu lệch |
|---|---|---|
| Đến lượt 6–7 còn tự mở chơi không? | Đa số chơi sớm sau khi lượt mở, không ai nhắc | Phải nhắc mới chơi: bỏ trò này, dồn sức cho Daily |
| Có ai học thêm để mở lượt không? | Một số người nói có | Không ai: lượt chơi chưa đủ hấp dẫn để kéo về học |
| Bao nhiêu lần chơi đầu hết mạng? | 15–20% | Chỉnh độ khó của câu |
| Cược có phải lựa chọn thật không? | Có người cược, có người dừng; thắng 50–60% | Chỉnh độ khó của câu cược |
| Trung bình mỗi lượt được mấy mảnh? | Khoảng 1 | Chỉnh số mảnh mỗi bức trước khi ra mắt |
| Có chặng nào gây chán không? | Không | Thay chặng đó rồi thử lại |

Nhóm thử nhỏ nên đây là tín hiệu, không phải số liệu chắc chắn.

## 7. Việc còn lại trước khi ra mắt

- Pipeline nội dung: tách chữ theo âm tiết và soạn lỗi chính tả cho từng từ (định dạng: `backend/docs/daily-challenge.md` mục 2), đủ cho phần lớn kho từ trước khi bật cờ.
- Làm đủ 12 bức tranh và tên tranh ở mọi ngôn ngữ, nạp qua `/admin/puzzle-sets` (mục 3).
- Quảng cáo có thưởng: thêm gói AdMob và khoá `AdMobRewardedUnitID` vào Info.plist (`docs/ADS_SETUP.md`). Chưa có thì lần chơi lại của gói free được cho luôn (`ad_unavailable`).
- Nghĩa gợi ý theo ngôn ngữ của người học do server gửi; tên tranh hiện theo ngôn ngữ giao diện.

## 8. Chưa chốt

- **Tranh cho bản thử.** Đề xuất làm trước 2 bức thật. Mảnh tranh giờ là phần thưởng duy nhất; thử bằng hình tạm thì kết quả kém sẽ không biết do trò chơi hay do tranh.
