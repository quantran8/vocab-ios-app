# Challenge Map / Match Madness: ghi chú phía iOS

*Cập nhật: 10/12/2026. Thay đổi luật duy nhất từ 11/11: luật nạp ô `staggered` (05/12/2026, mục "Luật nạp ô" bên dưới).*

Client iOS bám theo **code backend** (`vocab-backend/src/modules/challenge/`) và mục 12 của `vocab-backend/docs/FRONTEND_FLOW.md`. Hai file spec `SYLL_MATCH_MADNESS_FRONTEND_SPEC.md` / `SYLL_MATCH_MADNESS_BACKEND_SPEC.md` chỉ dùng tham khảo: chỗ nào khác code backend thì theo code backend.

## Code phía iOS

| File | Vai trò |
|---|---|
| `Syll/Domain/Challenge/ChallengeMapModels.swift` | Model của `GET /v1/me/challenge-map`, tóm tắt cho thẻ Home |
| `Syll/Domain/Challenge/ChallengeRunModels.swift` | Plan (kèm `refill`), body tạo run (`boardRefills`), body commit, response commit, status, mã lỗi |
| `Syll/Domain/Challenge/MatchMadnessEngine.swift` | Lõi game (pure), phải giống hệt `Board` / `replay` của backend |
| `Syll/Domain/Challenge/ChallengeBoardOrdering.swift` | Thứ tự cột theo SHA256, dùng chung với backend |
| `Syll/Domain/Challenge/ChallengeBoardSlots.swift` | Vị trí thẻ trên màn hình (chỉ hiển thị, không ảnh hưởng commit) |
| `Syll/Features/Challenge/ChallengeRunStore.swift` | issue → start → chơi → commit, retry và khôi phục |
| `Syll/Features/Challenge/ChallengeMapStore.swift` | Tải và làm mới map |
| `Syll/Features/Challenge/ChallengeMapView.swift`, `ChallengeLevelSheet.swift`, `ChallengeHomeCard.swift` | Map, sheet của level, thẻ Home (thẻ hiện không được đặt ở đâu) |
| `Syll/Features/Challenge/MatchMadnessGameView.swift`, `ChallengeComponents.swift`, `ChallengeResultsView.swift` | Màn Start, màn chơi, thẻ nối cặp, kết quả |
| `SyllTests/MatchMadnessBackendParityTests.swift` | Fixture chép từ `vocab-backend/test/fixtures/match-madness-replay.json` (một run `together`, một run `staggered`) |

## Các chỗ đã lệch và đã sửa (10/11/2026)

Bản iOS đầu tiên viết theo spec frontend, nên lệch với backend thật ở các chỗ sau. Tất cả đã sửa phía iOS.

| Chỗ | iOS bản đầu | Backend |
|---|---|---|
| Level trong map | Có goal, thời gian, `starCriteria`, `title` | Lúc đó chỉ có `levelNo`, `state`, `bestStars`, `bestScore` (11/11 thêm goal và `starCriteria`, xem dưới) |
| Chapter trong map | `chapterId`, `earnedStars` | `id`, `starsEarned`, `maxStars`; state thêm `content_unavailable` |
| `nextChapter.state` | Không có `locked` | Có `locked` |
| Lấp thẻ lên bàn | Lấy cặp kế tiếp trong hàng đợi | Cặp đầu tiên mà nghĩa (cùng `word`) chưa ở trên bàn và chưa được nối đúng trong `minMatchesBetweenRepeats` lần gần nhất |
| `elapsedMs` của event | Cho phép bằng nhau | Tăng ngặt |
| Response commit | `unlock`, `nextAction` nằm trong `result` | Nằm ở cấp ngoài; `unlock.kind` là `level`, `chapter_ready`, `needs_vocabulary` hoặc `none`; `nextAction` là `play_next_level`, `open_map`, `learn_more` hoặc `retry` |
| Status | Trả `result`; có status `quit` | Trả `response` và `run`; status `abandoned` |
| Plan | Thiếu `minMatchesBetweenRepeats`; `starCriteria` dạng danh sách chữ | Có `minMatchesBetweenRepeats`; `starCriteria` dạng `{two, three}` (`maxElapsedMs`, `maxMistakes`) |
| Mã lỗi | Thiếu 3 mã | Có thêm `CHALLENGE_LEVEL_LOCKED`, `CHALLENGE_RUN_NOT_FOUND`, `CHALLENGE_RUN_NOT_STARTED`; `CHALLENGE_RUN_ACTIVE` kèm `details.runId` |

Cách iOS xử lý một số trường hợp:

- `CHALLENGE_RUN_ACTIVE`: nếu run cũ còn `issued` thì app tự `quit` nó rồi tạo run mới (chưa chơi gì nên không mất gì). Nếu run cũ đã `started` thì hỏi người chơi trước khi bỏ.
- `CHALLENGE_RUN_NOT_STARTED` khi commit: gọi lại start (idempotent) một lần, rồi gửi lại đúng body cũ.
- Bấm thoát khi đã hết giờ: gửi `time_up`, không gửi `quit`.
- POST tạo run, start và quit gửi body `{}`.

## Luật nạp ô: `together` và `staggered` (05/12/2026)

Contract: `vocab-backend/docs/FRONTEND_FLOW.md` §12.2–12.3, `DECISIONS.md` dòng "Board refill".

- Cột từ và cột nghĩa giữ riêng trong engine (`wordPairIDs` / `meaningPairIDs`); chỉ cặp có cả hai thẻ trên bàn (`matchablePairIDs`) mới nối được.
- **`together`** (luật cũ): sau mỗi cặp đúng, đặt cả hai thẻ của một cặp mới, nên hai thẻ vừa hiện luôn là một cặp và người chơi nối được mà không cần đọc.
- **`staggered`**: sau mỗi cặp đúng, trước hết đặt nốt thẻ còn thiếu của cặp đang hiện một nửa, rồi mỗi cột còn chỗ nhận một thẻ của một cặp mới **khác nhau**. Hai thẻ vừa hiện không bao giờ là một cặp (trừ bàn đầu và khi bàn trống, nạp như bàn đầu). Chọn thẻ chưa có cặp trên bàn vẫn được, nhưng nối nó là **sai**.
- iOS gửi `boardRefills: ["together", "staggered"]` (`ChallengeBoardRefill.supported`) khi tạo run. Server chỉ phát `staggered` cho client liệt kê nó và level có `visiblePairs >= 3`; plan thiếu `refill` là `together`. `policyVersion` hiện là `match-madness-trial-v2`.
- Practice Lab (`startSandbox`) dùng `staggered`. Puzzle Challenge (chặng nối) cũng nạp ô theo `staggered` nhưng chỉ phía client: backend của puzzle chỉ kiểm hai thẻ còn chưa nối (xem `docs/daily-challenge.md`).

## Bảng trên màn hình khác thứ tự của engine

Sau mỗi lần nối đúng, `MatchMadnessEngine` xếp lại cả hai cột theo `ChallengeBoardOrdering`, đúng như `Board` của backend; `MatchMadnessBackendParityTests` kiểm tra điều này. Màn hình **không** vẽ theo thứ tự đó, vì cả bảng xáo lại sau mỗi cặp làm người chơi mất chỗ nhìn:

- `ChallengeBoardSlots.reconcile` giữ mỗi thẻ ở một ô cố định. Thẻ mới vào ô vừa trống (ưu tiên từ trên xuống). Hết cặp để lấp thì ô để trống, các thẻ bên dưới không dịch lên. Với `staggered`, một ô có thể trống tới lần nối kế tiếp.
- Cặp vừa đúng giữ trạng thái Đúng trong `MotionTokens.matchCorrectHold` (0,3 s, không chạm được), rồi mờ đi (`matchFadeOut`). Cặp mới hiện dần (`matchFadeIn`). Trong lúc đó vẫn nối được cặp khác.
- An toàn với backend vì event commit chỉ chứa `wordTileId` / `meaningTileId`, không có vị trí. **Không** sửa engine để đổi bố cục: lệch replay là `422`.

## Kiểm tra lại khi backend đổi

1. So `src/modules/challenge/` (đặc biệt `domain/match-madness.ts`, `services/challenge-run.service.ts`, `domain/challenge-map.ts`) với các file model và `MatchMadnessEngine` phía iOS.
2. Chép lại `vocab-backend/test/fixtures/match-madness-replay.json` (sinh từ chính code server, có cả hai luật nạp ô: thứ tự cột sau mỗi cặp đúng, events, kết quả) vào fixture của `MatchMadnessBackendParityTests`.
3. Chạy `MatchMadnessEngineTests`, `MatchMadnessBackendParityTests`, `ChallengeRunStoreTests`.

## Việc chờ backend đã xong (11/11/2026)

1. **Luật điểm trong plan.** Plan gửi `score: {match, streakStep, maxStreakSteps, mistake, perSecondLeft}`. Màn chơi hiện điểm tạm thời theo luật này, gồm cả thưởng qua màn `perSecondLeft × số giây còn lại`, chỉ kẹp 0 ở tổng. Điểm chính thức vẫn là `result.score` sau commit. Plan cũ thiếu `score` thì ẩn điểm tạm thời.
2. **Mục tiêu từng level trên map.** Level trong map có `goalMatches`, `visiblePairs`, `timeLimitMs`, `starCriteria` (tùy chọn). Sheet của level hiện mục tiêu và luật sao; plan của run vẫn có tiếng nói cuối cùng.

## Dọn dẹp sau

- **Challenge Map hiện không có lối vào.** Từ commit `153bfbd` Home không còn đặt `ChallengeHomeCard`; `MainShellView` vẫn truyền `onOpenChallengeMap` và vẫn có `ShellPage.challengeMap`, nhưng `HomeView` không gọi closure đó. Muốn mở lại thì đặt thẻ vào Home; muốn bỏ hẳn thì gỡ cả closure và trang.

- `LearnerStore` vẫn tải dữ liệu Journey / checkpoint cũ (`api.checkpointChallenges()`, `api.journey(...)`). Các file trong `Syll/Features/Journey/` và `Syll/Domain/Journey/` vẫn còn nhưng không màn hình nào dẫn tới. Xoá khi backend bỏ các route đó.
- Đừng nhầm với **Learning Journey** (`Syll/Features/LearningJourney/`, `GET /me/learning-journey`): đó là màn lịch sử học mới, đang dùng thật, không liên quan tới Journey / checkpoint cũ.
