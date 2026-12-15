# Syll: Tính năng app và Core function Frontend

Client iOS của Syll: tính năng theo từng màn hình (phần A) và cách client vận hành bên trong (phần B). Concept sản phẩm ở [01_APP_CONCEPT.md](01_APP_CONCEPT.md), backend ở [03_BACKEND.md](03_BACKEND.md). Contract API đầy đủ từng field ở `vocab-backend/docs/FRONTEND_FLOW.md`. Tóm tắt kiến trúc chi tiết, cập nhật nhất: `CLAUDE.md` ở gốc repo iOS.

| | |
|---|---|
| Nền tảng | iOS 17+, SwiftUI, Swift 5 mode |
| Project | `Syll.xcodeproj`, scheme `Syll`, target app `Syll` (display name **Syll**), target test `VocabFlowTests` |
| Dependency (SPM) | `lottie-ios` (confetti), `rive-ios` / `RiveRuntime` (mascot Syllie). `GoogleMobileAds` tùy chọn (interstitial và quảng cáo thưởng của Puzzle, xem mục 14) |
| Backend | `https://api.syll.me/` (cả simulator lẫn máy thật). Dùng backend local: đặt biến môi trường `VOCABFLOW_API_URL` của scheme là `http://127.0.0.1:3000` |
| Ngôn ngữ UI | 12 ngôn ngữ, bắt buộc đủ cả 12 (mục 23) |
| Giao diện | Chỉ light mode |

---

# Phần A. Tính năng

## 1. Bản đồ màn hình

App không dùng `NavigationStack` ở cấp gốc. `AppRootView` suy ra một route từ trạng thái các store và thay cả màn hình:

```text
Splash (Syllie nhận ra người học, chờ tải, rồi bay đi)
  ├─► Onboarding (chưa đăng nhập, máy chưa từng có tài khoản) ── … ── Ready ── Account (đăng ký / đăng nhập)
  ├─► Auth / log in (chưa đăng nhập, máy đã từng có tài khoản; hoặc "Log in" từ Welcome)
  └─► Loading hồ sơ (GET /me)
        ├─► Onboarding (đã đăng nhập mà chưa có kế hoạch; bỏ bước Account)
        └─► Main shell (TabView, 4 tab)
              ├─ Home ── Learning Journey, Puzzle Challenge, Year in Review (trong mùa)
              ├─ My Words ── Random Practice
              ├─ Ranking
              └─ Profile ── Settings ── Practice Lab
                          ├─ Album tem (Year in Review)
                          └─ Bộ sưu tập tranh (Puzzle)
Practice session (toàn màn hình, đè lên shell khi đang có session)
Challenge run / Match Madness (toàn màn hình, đè lên shell khi đang có run)
```

Thứ tự ưu tiên của route: trạng thái auth (chưa đăng nhập: onboarding hoặc log in, theo `AuthStore.hasSignedInBefore` và `OnboardingStore.isSigningIn`) → hồ sơ learner → onboarding → session practice đang chạy → challenge run đang chạy → Practice Lab → shell. Đóng session thì quay lại đúng tab và trang đã mở nó.

Trang con trong shell (`ShellPage`): `settings`, `randomPractice`, `learningJourney`, `challengeMap`, `puzzle` (Puzzle Challenge, push từ Home), `yearAlbum` (Album tem, push từ Profile).

Challenge Map (`ShellPage.challengeMap`) vẫn có trong code nhưng hiện **không có lối vào từ Home** (thẻ `ChallengeHomeCard` đã bỏ khỏi Home). Match Madness chỉ chơi được trong Practice Lab.

## 2. Tài khoản

### 2.1. Đăng nhập và đăng ký (`Features/Auth/`)

- **Onboarding trước, tài khoản sau** (`docs/DECISIONS.md` của backend "Onboarding before sign-up"; không có tài khoản khách): máy mới chưa đăng nhập mở thẳng onboarding, tài khoản tạo ở bước cuối (`OnboardingAccountScreen`, mục 3). Máy đã từng có tài khoản (`AuthStore.hasSignedInBefore`, lưu trong `UserDefaults`, nên cài lại app tính là máy mới) mở màn log in (`AuthView` không có nút back); "Create account" ở đó dẫn sang onboarding sau khi đăng nhập. Từ Welcome, "Already have an account? Log in" mở `AuthView` có nút back (`OnboardingStore.isSigningIn`).
- **Email + mật khẩu:** đăng nhập, đăng ký (màn `SignUpView` push trong `NavigationStack` riêng của Auth). Nếu project Supabase bật xác nhận email, đăng ký xong hiện màn "kiểm tra email".
- **Sign in with Apple** và **Google** (không dùng Google SDK: OAuth code + PKCE trong `ASWebAuthenticationSession`, client ID lấy từ `GoogleClientID` trong Info.plist). Cả hai gửi ID token và nonce gốc cho backend.
- **Quên mật khẩu, 2 bước:** nhập email → nhận mã qua email → nhập mã + mật khẩu mới, đăng nhập luôn.
- **Quy tắc mật khẩu mới** (`PasswordPolicy`): 8–72 ký tự, có ít nhất một chữ cái và một chữ số. `PasswordRuleList` hiện từng quy tắc theo thời gian thực. Backend kiểm tra cùng quy tắc.
- **Đổi mật khẩu** trong Settings (`ChangePasswordSheet`). Sai mật khẩu hiện tại trả `403`, không đăng xuất. Đổi mật khẩu kết thúc mọi session cũ, kể cả của máy này, nên backend trả kèm `session` mới và `LiveVocabAPI.changePassword` lưu nó: máy đang dùng vẫn đăng nhập (backend cũ không trả `session` thì bỏ qua).
- **Đăng xuất, xóa tài khoản** trong Settings. Xóa tài khoản hỏi lại bằng `ConfirmSheet`; thành công thì xóa token, kế hoạch học và lịch nhắc trên máy, và đặt lại `hasSignedInBefore` (máy coi như mới, mở onboarding).

Cấu hình provider (Google Cloud, Apple Developer, Supabase, SMTP): `docs/AUTH_SETUP.md`.

### 2.2. Ngôn ngữ giao diện

Không hỏi người dùng: chưa chọn thì app dùng ngôn ngữ của máy (`AppLanguage.device`, ngôn ngữ đầu tiên trong danh sách của iOS mà app hỗ trợ, không có thì English) và không lưu lại, nên đổi ngôn ngữ máy thì app đổi theo. Chọn trong Settings (`LanguageSheet`) thì lưu và áp dụng ngay không cần khởi động lại.

## 3. Onboarding (`Features/Onboarding/`, `Features/PlacementTest/`)

**Welcome → Collection → Level (bộ theo trình độ) hoặc Topics (bộ theo chủ đề) → Routine → Ready → Account**

Onboarding chạy **trước khi có tài khoản** (FRONTEND_FLOW §3.1): chỉ đọc route public, không lưu gì lên server cho tới bước Account.

| Bước | Người dùng làm gì | Gọi API |
|---|---|---|
| Welcome | "Hi, I'm Syllie": Syllie vui vẻ và một câu giới thiệu; link "Already have an account? Log in" | |
| Collection | Chọn 1 collection; mỗi bộ ghi rõ chia theo trình độ hay theo chủ đề | `GET /public/catalog/collections` (tải khi bước này mở) |
| Level (bộ theo trình độ) | Chọn A1–C2, hoặc mở **bài test xếp level** | |
| Placement test | Tối đa 3 câu mỗi level, chỉ câu chọn nghĩa, có nút "Không biết". Client không chấm, không hiện đúng/sai; backend chấm (`start(savesLevel: false)`: level đi lên cùng kế hoạch). Không có câu hỏi thì quay về tự chọn | `GET /public/placement-test`, `POST /public/placement-test/score` |
| Topics (bộ theo chủ đề) | Chọn ≥1 topic, không chọn sẵn, chip ghi số từ, không có level. Không còn giới hạn số topic của gói free | `GET /public/catalog/collections/:id/word-count` (tổng số từ không trùng) |
| Routine | **Độ dài mỗi buổi** 5 / 10 / 15 phút (`SessionMinutesPicker`, chế độ tự động), công tắc **Speaking practice** (`DailySpeakingToggle`, mặc định tắt), ngày học trong tuần, giờ nhắc học. Nút "Create my study plan" lưu lựa chọn trên máy (`PendingOnboarding`, `LearningPlanStore.savePending`) | |
| Ready | Tóm tắt kế hoạch, nút "Start my first lesson" | |
| Account (`OnboardingAccountScreen`) | "Save your study plan": đăng ký / đăng nhập (email, Apple, Google). Xong thì gửi kế hoạch (`OnboardingStore.submitPlan`) rồi vào session daily đầu tiên | `PUT /me/levels` (chỉ bộ theo trình độ), `PUT /me/scope`, `PUT /me/settings` (`sessionMinutes`, `weeklySessionGoal` = số ngày học, `dailySpeaking` chỉ gửi khi bật), rồi `POST /sessions/plan` |

- `PendingOnboarding` sống qua lần mở lại app và qua bước xác nhận email. `PendingOnboarding.level` là nil với bộ theo chủ đề (không gửi level).
- Tài khoản đã có kế hoạch thì giữ kế hoạch đó (`LearningPlanStore.adopt` bỏ bản chờ). Đã đăng nhập mà chưa có kế hoạch thì bỏ bước Account: "Create my study plan" gửi kế hoạch ngay.
- Welcome, bài test, Ready và Account là màn riêng; các bước Collection → Routine dùng chung một khung (`SetupFlowView`): header và nút hành động cố định, chỉ nội dung bước trượt qua lại.
- Onboarding chỉ hỏi thời gian, không hỏi số từ: server tự chia buổi giữa ôn và từ mới. Chế độ "số từ cố định" chỉ chọn được sau này trong Profile (mục 15).
- Bài test cũng mở được từ Profile → sửa level (`EditLevelView`, dạng full-screen cover; lúc này backend lưu level qua `GET` / `POST /me/placement-test`).
- Thiết bị mới hoặc đăng nhập lại: nếu tài khoản đã có scope, app nhận scope và cài đặt từ server (`LearningPlanStore.adopt`); ngày học và nhắc học chỉ lưu trên máy.

### 3.1. Hai loại collection: theo trình độ hoặc theo chủ đề

Mỗi collection chia **một kiểu** (`docs/scope-and-level-proposal.md`; backend `organizedBy`, `VocabCollection.organization`; backend cũ không gửi thì coi Everyday là theo trình độ).

| | Bộ theo trình độ | Bộ theo chủ đề |
|---|---|---|
| Phạm vi | Học trọn bộ (`topicIDs` chứa mọi topic) | Các topic đã chọn |
| Topic | Chỉ là **ưu tiên** tùy chọn (`priorityTopicIDs`): xếp thứ tự, không lọc | Chọn ≥1; có thể **"Learn one by one"** (`sequentialTopics`, `topicOrder`) |
| Level | Có (Level, bài test) | Không có |
| Gửi backend (`LearningScope(plan:)`) | Chỉ `priorityTopicIds` | `topicIds` theo thứ tự học + `sequential` |

- Catalog có `levels` (topic nổi bật theo id `featuredTopicIds`, `topicCount`); `levelRange` do server gửi.
- Learn-home trả `scope.sequence` và `justCompletedTopicIds` cho thẻ Learning và dòng "Finished X" trên thẻ Daily.
- Chỉ chi tiết từ hiện level CEFR của nghĩa (`LevelPill`), ở mọi collection; thẻ Learn không bao giờ hiện (learn card của plan chưa có `cefrLevel`).
- Chưa làm: giải thích nhóm "known" trên màn kết quả.

## 4. Home (`Features/Home/`)

Từ trên xuống: Syllie + LP, Daily Lesson, Year in Review (chỉ trong mùa, mục 10), Puzzle Challenge (mục 7), Learning, Learning Journey.

- **Header:** Syllie (`LessonMascot`, artboard `HomeSyllie`) bên trái; bên phải là pill **LP trọn đời** (từ `tierSummary` của `GET /me`). Không wordmark, không lời chào. Syllie đứng idle, chơi một cảnh ngẫu nhiên (tung chữ cái, đuổi máy bay giấy), rồi ngủ gật có "z z z". Chạm thì thức dậy. Reduce Motion thì bỏ cảnh chơi, ngủ tới khi được chạm.
- **Daily Lesson** (`DailyLessonStatus`, hàm thuần của `LearnHome`):
  - Thẻ chỉ hiện số của buổi kế tiếp: "N to review · M new" (ôn = số đến hạn, tối đa `reviewLoad.dueCap`) và "About X min" (`sessionSize.estimatedMinutes`). Nút xanh "Continue"/Start.
  - Các ghi chú (scope sắp hết, đang giảm từ mới tạm thời, tự cân bằng, scope chỉ còn ít từ, số từ free còn lại, nợ ôn) nằm trong **popover ⓘ** cạnh "Today's lesson", không nằm trên thẻ.
  - **Đã học hôm nay** (`LearningJourney.hasStudied(on:)`, theo ngày local của người học, không dùng `week.today`): tiêu đề thành "Up next", nút thành "Keep learning". Hàng footer duy nhất của thẻ mời **Weak Words** (số `wordStats.needPracticeWords`, bắt đầu ngay như "Practice now" ở My Words) thay cho hàng ôn thêm, khi có từ cần luyện. Journey chưa tải thì thẻ giữ như cũ.
  - **Nợ ôn:** khi số từ chờ ôn vượt `ReviewLoad.statusThreshold`, dưới thẻ có dòng "N more words waiting" mở một daily **chỉ ôn** (Extra review).
  - Vừa học xong topic (`justCompletedTopicIds`): thẻ báo "Finished X".
  - **Hết từ mới (không còn từ tự thêm):** thẻ cúp "You've learned all …", các nút "Ôn N từ" hoặc "Luyện tập" (Random Practice), và đổi Collection/Topic (mở sheet Focus). Còn từ tự thêm thì vẫn Start bình thường.
  - **Hết từ mới của gói free** (`freeWordsUsedUp`): thẻ vương miện "You've learned your N free words", vẫn ôn và học nghĩa mới của từ đã biết, kèm nút "Get Premium".
- **Màn lựa chọn khi nợ ôn nhiều** (`ReviewLoadChoiceSheet`): mở khi `LearnerStore.shouldOfferReviewChoice` (backend trả `promptChoice`).
  - Tối đa một lần mỗi lần mở app, không bao giờ giữa session.
  - Ba lựa chọn: Học như bình thường, Ôn thêm một buổi, Giảm từ mới tạm thời (chọn số từ và thời hạn: đến hết Chủ Nhật, hoặc đến khi còn ≤ 10 từ chờ ôn).
  - Đóng sheet bằng bất kỳ cách nào cũng gửi `POST /me/review-load/ack`.
- **Year in Review** (`YearReviewHomeCard`): chỉ khi có `seasonEntry` (1/12–31/1), mục 10.
- **Puzzle Challenge** (`PuzzleEntryCard`): ẩn tới khi xong buổi học đầu tiên và khi tải lỗi; push màn trò chơi (`ShellPage.puzzle`), mục 7.
- **Learning:** collection đang học, mỗi topic có thanh tiến độ `learned / total` (từ `GET /catalog/collections`); link "Change" mở sheet Focus. "Đã học xong" tính động (`Topic.isFinished`), nên nội dung mới mở lại topic.
  - Bộ theo trình độ (khi backend đã gửi `CatalogLevel.topics`): `LevelLearningSection`, các hàng level; chạm một level mở các topic của nó, có sheet xem tất cả. Thiếu dữ liệu level thì dùng thẻ topic cũ.
  - Bộ theo chủ đề: thẻ topic, hiện 3 topic tới khi mở rộng; học lần lượt thì theo `scope.sequence`.
- **Learning Journey** (`LearningJourneyCard`, mục 9).
- Kéo để làm mới (learner, Challenge Map, Journey).

## 5. Practice session (`Features/Practice/`)

Mọi lượt học thật đều là một **session backend**: plan → làm từng step → commit.

### 5.1. Các mode

| Mode | Mở từ | Nội dung |
|---|---|---|
| `daily` | Home, Ready của onboarding | Ôn từ đến hạn (**mọi từ đã học**) rồi học mới: từ mới, sau đó tối đa 3 **nghĩa mới của từ đã biết** (mở rộng). Gửi `knownCheck: true` |
| `daily` + `reviewOnly` | Home: Extra review, "Ôn N từ", màn lựa chọn | Chỉ ôn đến hạn, không từ mới, không bao giờ nối sang từ mới |
| `random_practice` | My Words → Random Practice | Từ đã học; nguồn: tất cả, một Collection (toàn bộ hoặc một số Topic), hoặc từ tự thêm |
| `weak_words_practice` | My Words → Weak Words; Home sau khi đã học hôm nay | Các nghĩa bị sai gần đây (tính cả lần trả lời mới nhất) |
| `speaking_practice` | My Words → Speaking Practice | Mỗi từ đã học một task recording, từ phát âm yếu trước. Không đổi lịch ôn |
| `checkpoint_challenge` | (không còn lối vào từ UI) | Engine cũ, chờ gỡ |

### 5.2. Luồng một session (`PracticeSessionStore.Stage`)

```text
planning ──► empty (không có gì để học/ôn)
   │
   ├─► opening        (daily) màn mở đầu mỗi phần: ôn, từ mới, nghĩa mới (PartOpeningView)
   │
   ├─► running        từng step theo đúng thứ tự backend trả về
   │      ├─ learn     thẻ giới thiệu từ
   │      └─ practice  một task (1 trong 7 template)
   │
   │   hết một phần → opening của phần kế; câu cuối có đáp án → commit ngầm (vẫn ở running)
   │
   ├─► celebrating    bấm Continue khi commit chưa trả lời: Syllie ăn mừng ngay, tile là skeleton, chưa có nút
   ├─► committing     màn "Đang lưu": chỉ khi phần ôn có thể đi tiếp sang từ mới, hoặc khi thử lưu lại
   │
   └─► finished       một màn: Syllie ăn mừng rồi kết quả hiện bên dưới (mục 5.8)
       failed         planning / commit (retry được) / sessionLost (phải plan lại)
```

- Plan daily chỉ có phần ôn: app commit phần ôn rồi **plan tiếp một daily** để vào thẳng từ mới. **Chỉ khi `newWords.withheldReason == nil`**; có lý do bất kỳ thì session kết thúc luôn để tránh vòng lặp.
- Plan rỗng vì hết từ (`scope_exhausted`) hiện "Bạn đã học hết từ mới ở đây" kèm "Chọn Topic" và "Luyện tập". Plan rỗng vì `free_limit` đóng session và mở paywall.
- Màn session không mở được sheet của shell. Nó gọi `close(followUp:)` (`.chooseTopics`, `.randomPractice`, `.upgrade`), `MainShellView` đọc bằng `consumeFollowUp()` khi hiện lại. Không có follow-up thì shell có thể hiện quảng cáo (mục 14).
- **Các phần của buổi:** `SessionPart.split(steps)` cắt plan thành review, newWords, newMeanings (`practice` cho các mode khác), mỗi phần có thanh tiến độ riêng (`SessionPartProgress`). Trước step đầu của mỗi phần daily, store ở `.opening(PartOpening)`, hiện `PartOpeningView`: cùng một khung cho cả ba (dòng "đã xong" của phần trước, tiêu đề "Review words" / "Learn new words" / "Learn new meanings", một câu, Spot của phần, tile các từ **không kèm nghĩa**, một nút "Start"; DESIGN_SYSTEM 6.1). Sau một phần khác, màn này đếm các từ của phần vừa xong trước (`FinishedPart`, `FinishedPartCountView`, cờ `isCountingFinishedPart`): ô từ bay vào "9 words reviewed", rồi dòng đó thu nhỏ thành dòng "đã xong"; không có nút, chạm để bỏ qua, Reduce Motion và VoiceOver bỏ bước đếm. Phần ôn lấy từ `reviewWords` của plan (kèm nhãn topic), thiếu thì dùng `ReviewWord.due` của thư viện.
- Nghĩa mới chỉ thành phần riêng khi backend xếp chúng thành lô riêng (FRONTEND_FLOW §5.2); lô trộn vẫn là một phần, màn mở đầu liệt kê cả hai nhóm ("N new words · M new meanings").
- Thoát giữa chừng thì không gửi gì; backend không ghi nhận gì. Đã trả lời hết thì ✕ không cảnh báo: đã lưu thì đóng, chưa thì đi tiếp như Continue. Commit ngầm bị lỗi thì gửi lại (cùng body) khi bấm Continue.

### 5.3. Thẻ Learn (`LearnCardStep`)

Từ, loại từ, IPA, nghĩa, định nghĩa tiếng Anh, ví dụ kèm bản dịch, nút phát âm (audio thật nếu có, nếu không thì giọng đọc thiết bị). Phần giới thiệu dùng các motion recipe trong `Features/Learn/MotionTemplates/`. Nhãn loại thẻ: "New word" hoặc "New meaning of a word you know" (`newItemKind = expansion`). Hàng "See details" chứa link "Other meanings" kèm số nghĩa (sheet tham khảo `OtherMeaningsSheet`, gọi `GET /words/{wordId}`) và cờ báo lỗi nội dung. Thẻ Learn không hiện level CEFR.

### 5.4. Thứ tự học từ mới (backend quyết định)

Từ mới chia nhóm tối đa 3 nghĩa. Mỗi nhóm: các thẻ Learn liên tiếp, rồi 5 vòng xen kẽ giữa các nghĩa trong nhóm: Select nghĩa → Select từ → Recall (gõ hoặc xếp chữ, **bắt buộc** submit ít nhất một lần) → Recording (chỉ khi bật Daily speaking) → Select nghĩa lần nữa. Từ tự thêm luôn học trước từ của topic; từ mới trước, mở rộng sau.

**"Tôi biết nghĩa này"** (luôn bật, không có cài đặt):
- Plan daily gửi `knownCheck: true`; trước mỗi thẻ Learn có một task `known_check`. App **không bao giờ hiện task đó**: bước check hiện thẻ Learn của từ (`knownCheckOffer`), dưới nút Continue có nút "I know this meaning" (một nhãn cho cả từ mới và nghĩa mở rộng).
- **Continue** (`declineKnownCheck`): bỏ task check, tính thẻ là đã học.
- **I know this meaning** (`markKnown`): người học chỉ đánh dấu nghĩa trên thẻ, không phải cả từ. Bỏ check, thẻ và các task trong `skippableTaskIds`; gửi id learn step trong `knownLearnSteps`. Không có LP cho từ này.
- Task bị bỏ và learn step "đã biết" không có trong commit body (lệch là `422`). Task nối cặp có từ khác vẫn phải làm.

### 5.5. Bảy template bài tập (`Features/Practice/Tasks/`)

Mọi task dùng chung `TaskScaffold`: câu hỏi → prompt (text hoặc audio) → vùng bài tập → feedback → nút hành động ghim dưới đáy (Check / Try again / Continue). Syllie đứng cạnh nút hành động. Cờ báo lỗi nội dung ở cuối dòng đầu của câu hỏi.

| Template | View | Người dùng làm | Ghi chú |
|---|---|---|---|
| `select` | `ChoiceTaskView` | Chọn 1 trong 2–4 đáp án | Biến thể: gloss, reverse gloss, meaning clash, phonetic choice, stress choice; prompt có thể là audio |
| `cloze_select` | `ClozeTaskView` | Chọn từ điền vào chỗ trống | Câu ghép từ `sentenceParts.before` + ô trống + `after` |
| `typing` | `TypingTaskView` | Gõ từ | Meaning recall hoặc transcription. So khớp: NFC, trim, gộp khoảng trắng, không phân biệt hoa thường; giữ dấu |
| `fly_reorder` | `ReorderTaskView` | Chạm tile chữ để xếp thành từ, chạm để bỏ, kéo để đổi chỗ | Mỗi tile là một grapheme. Mọi thao tác được ghi để backend phát lại |
| `match` | `MatchTaskView` | Nối cặp trái–phải | Gửi từng cặp; chỉ có ở Random/Weak |
| `surgery` | `SurgeryTaskView` | Sửa/xóa chữ sai trong từ | Đúng khi từ sau khi sửa khớp đáp án |
| `recording` | `RecordingTaskView` | Đọc to | Xem 5.7 |

Template hoặc variant lạ làm hỏng cả plan, có chủ ý: commit cần kết quả của mọi task.

### 5.6. Phản hồi, gợi ý, thử lại

- **Chấm ngay trên máy** bằng khối `evaluation` của task. Backend chấm lại toàn bộ từ events khi commit; client không bao giờ gửi "đúng/sai".
- **Feedback không lộ đáp án** cho tới khi task kết thúc (đúng, hết lượt, hoặc xem đáp án).
- **Số lần thử** = 1 + `maxRetries` của task. Hết lượt thì task tính là sai.
- **Gợi ý** (`HintControl`) và **Show answer** được ghi thành event `hint` / `reveal`.
- **Syllie khi làm bài:** một vòng "suy nghĩ" ngẫu nhiên (`thinking` hoặc `deepThought`) khi đang trả lời; đúng thì một biến thể vui, sai thì một biến thể "oops", chỉ sau animation của câu trả lời (`MotionTokens.answerFeedbackSettle`), rồi tự về idle.
- Haptic và âm thanh nhẹ cho đúng/sai, theo cài đặt Haptics và Sound effects (hai công tắc riêng; âm thanh đi qua `SoundEffectsPlaying`, bọc bởi `SettingsAwareSoundEffects`). Tắt Sound effects không tắt phát âm của từ.

### 5.7. Recording và Speaking

Recording xuất hiện ở Daily khi bật **Daily speaking** (`settings.dailySpeaking`, mặc định tắt) và ở Speaking Practice. Đọc to **không bao giờ đổi tiến trình học**, và copy phải luôn nói vậy. `ipa` của task (ví dụ bass /bæs/ hay /beɪs/) hiện dưới từ.

Cách chấm (`RecordingScoring`) theo gói, đọc lại mỗi khi bắt đầu session (`scoringForSession`):

| Cách | Khi nào | Luồng | Commit |
|---|---|---|---|
| `backend` | Premium, hoặc không có giới hạn free | Upload audio (WAV, tối đa 20 s) lên `recording-assess`, nhận receipt có `accuracyScore`, `band`, `syllables`; đạt khi ≥ 80 | Event `assessed` với receipt cuối |
| `onDeviceOnly` | Gói free | Speech-to-text trên máy, so với `acceptedResponses`. Chỉ đúng/sai, không điểm; không bao giờ upload. Dưới lượt đọc có gợi ý Premium | Event `transcribed` |
| `quotaUsedUp(resetsAt:)` | Premium hết phút chấm (`speechAllowance` của `/me` về 0, hoặc `429 SPEECH_QUOTA_EXCEEDED`) | Như `onDeviceOnly` nhưng không có gợi ý Premium; dưới lượt đọc báo hết phút chấm đến `resetsAt` | Event `transcribed` |
| `onDevice` | Practice Lab | Như trên, rơi về backend khi không nhận dạng được | |
| Không ghi âm được | Không có quyền mic, lỗi thiết bị, không có nhận dạng trên máy (free) | Trạng thái blocked | Event `unavailable` kèm lý do; không bị tính là sai |

`403 PREMIUM_REQUIRED` giữa session thì chuyển sang chấm trên máy. `429 SPEECH_QUOTA_EXCEEDED` cũng vậy (`quotaUsedUp`), và `LearnerStore.markSpeechQuotaUsedUp` ghi lại để session sau chấm trên máy ngay, không gọi server nữa cho tới `resetsAt`. Người học xem số phút còn lại trong sheet "Your plan" (`SpeechAllowanceCard`), sheet đọc lại `/me` khi mở.

**Đọc to có điểm (T7b):** lượt đọc được backend chấm hiện **vòng điểm** (`PronunciationScoreRing`) và tên band thay chỗ nút mic, **tô màu từng âm tiết** của từ (`PronunciationColoring`), và chi tiết âm tiết trong panel (`PronunciationDetail`, không có với từ một âm tiết). Thiếu `band` thì client suy ra từ điểm (`PronunciationBand.fallback`). Khi đang upload, từ được quét sáng và trạng thái là "Scoring…".

Nút ghi âm "thở" khi nghỉ; halo và sóng âm chỉ hiện khi mic nghe thấy giọng.

### 5.8. Kết thúc session: ăn mừng và Summary

**Một màn** (`SessionFinishView` → `PracticeResultsView`, đặt trong `SessionCelebrationView`):

- **Ăn mừng:** cột mốc có cảnh riêng (`CelebrationMilestone`, `docs/celebration-milestones.md`): số từ đã học (`CelebrateCount`, trường `wordMilestone` của commit), học hết Collection (`CelebrateComplete`), mở Tier mới (`CelebrateUnlock`); trùng nhau thì phát mốc hiếm nhất, mốc còn lại thành card. Buổi khác dùng ngẫu nhiên một biến thể ngắn trên artboard `CelebrateShort` (rise, closeup, swoop, dropSoft, swoopWind, nút hiện ở ~1,6 giây), không trùng lần trước, cờ `perfect`. Khi Syllie đáp xuống (`CelebrationVariant.landing`) thì tiêu đề, **pill LP** ("+N LP", dòng giải thích khi được 0 LP), các tile và nút hiện ra bên dưới; màn ngắn thì cuộn. Có âm thanh theo biến thể.
- **Tile kết quả** (`ResultTiles` → `ResultTileView`): mỗi phần có gì để báo một tile (số, chú thích, dòng nêu nhóm yếu, icon SF Symbol có màu ở tiêu đề); phần không có gì thì bỏ. LP không phải tile. Mọi tile mở cùng một sheet chi tiết (`SessionResultDetailSheet`), cuộn tới khối của nó; một link "See session details ›" dưới hàng tile.
- Sheet chi tiết: mỗi khối một thanh tỷ lệ, các nhóm do **server** chọn (client không tự nhóm lại), mỗi nhóm một dòng giải thích, mỗi từ yếu kèm `cause`. Khối Speaking liệt kê từng từ đã chấm (chưa đạt trước, kèm điểm + band).
- **Tier vừa mở**: thẻ riêng dưới các tile (`TierUnlockedCard`). Không có rank trên màn kết quả.
- Hoàn thành cả Collection (`scopeEvents.collectionCompleted`): nút "Choose another collection" và "Later"; còn lại là "Done".
- Random, Weak, Speaking có nút **"Practice again"** (phát lại đúng request cũ).
- Daily hai lần commit (ôn rồi từ mới) được gộp thành một kết quả (`pendingReviewSummary`).
- Commit của backend cũ (không có nhóm) hiện `LegacyResultGrid`.

Spec: `Spec: Session Result Statistics v1.md`; contract FRONTEND_FLOW §15.

## 6. Challenge Map và Match Madness (`Features/Challenge/`)

Tách hẳn khỏi Daily: không đụng SRS, không dùng `PracticeSessionStore`. **Hiện không có lối vào từ UI người dùng** (xem mục 1); code map và run vẫn đầy đủ, Practice Lab chạy Match Madness ở chế độ sandbox. Chi tiết phía iOS và các chỗ phải khớp backend: [04_CHALLENGE_IOS_NOTES.md](04_CHALLENGE_IOS_NOTES.md).

### 6.1. Challenge Map (`ChallengeMapView`)

- Các chương xếp từ trên xuống, mỗi chương 3 level Match Madness rồi một cúp, trên một con đường lượn sóng (`ChallengeMapWave`). Banner chương có trạng thái, số sao và điều kiện mở khoá.
- Chạm level mở `ChallengeLevelSheet`: mục tiêu và luật sao lấy từ map; plan của run có tiếng nói cuối cùng.
- Mọi trạng thái do server quyết định. `ChallengeMapStore` làm mới sau mỗi run đã chốt và khi shell hiện ra.

### 6.2. Một lượt chơi (`MatchMadnessGameView`, `ChallengeRunStore`)

```text
issuing ─► ready ─► starting ─► playing ─► committing ─► results
                                                └─► commitFailed (thử lại; mở app lần sau tự gửi)
```

- Đồng hồ chỉ chạy sau khi `POST …/start` trả lời, không bao giờ tạm dừng; quay lại foreground mà hết giờ thì run kết thúc `time_up`.
- Cặp đúng: hai thẻ xanh rồi mờ dần, cặp mới hiện **đúng vào chỗ cũ** (`ChallengeBoardSlots`). Commit chỉ gửi tile ID, không gửi vị trí.
- Kết quả (`ChallengeResultsView`): sao, điểm, mở khoá do server tính; Syllie ăn mừng (artboard `Celebrate`) và confetti Lottie.

## 7. Puzzle Challenge (`Features/DailyChallenge/`, `Domain/DailyChallenge/`)

Tên code cũ: Daily Challenge. Luật, âm thanh, phần thưởng và 7 đề mẫu: `docs/daily-challenge.md`; màn hình: luồng 10 của `design/ui-design-mockup/ui-mockup.html`; contract FRONTEND_FLOW §19 và `docs/daily-challenge.md` §7 của backend. **Không đụng SRS, LP hay ngày học.**

- **Một lượt:** ba chặng (nối từ, trọng âm, chính tả), 3 mạng cho cả lượt, không có đồng hồ. Qua ba chặng thì được 1 mảnh tranh; ở lần chơi đầu có thể cược mảnh đó vào một câu cuối hai bước để được 2 (thua thì 0).
- **Khi nào có lượt:** cứ vài ngày có học thì mở một lượt (server cấu hình, app hiện đúng số ngày còn thiếu server trả); giữ tối đa 1 lượt.
- **Hết mạng ở lần chơi đầu:** một sheet ngay trên câu cuối mời chơi lại **một lần** (người free xem quảng cáo thưởng, `RewardedAdProviding`; "Later" sang màn kết quả, vẫn giữ lời mời). Chơi lại bắt đầu từ chặng hết mạng với 3 mạng mới, chặng đã qua giữ nguyên, cùng một luật ở mọi lối vào (`replaySegment` của `GET /me/puzzle`, `startSegment` của plan replay; thiếu cả hai thì chơi lại cả lượt).
- **Câu chính tả:** luôn 4 chữ rồi "Remove" (backend soạn trong `fixLetters`), trên một hàng 5 ô bằng nhau: 4 chữ dưới "Replace with", rồi phím ⌫ dưới "Or" (chỉ icon, ô phím chức năng xám `WordTile(isFunctionKey:)`, VoiceOver đọc "Remove").
- **Câu cược:** một từ dài có lỗi chính tả, không bao giờ cho biết mấy chữ sai. Chạm chữ nào, kể cả chữ đúng, cũng mở cùng bàn phím `LetterKeyboard` (a–z và "Remove"); bàn phím ở lại trên màn khi đang sửa, "This word is right" luôn bấm được. Chữ bị xóa rời khỏi từ; "Undo" (`undoWagerEdit`) lùi từng thay đổi, mới nhất trước. Kết quả được giữ lại một nhịp (`DailyChallengeStore.isHoldingWager`: một khoảng lặng rồi một lần quét sáng, không có đồng hồ); từ thua được trải ra trên các vị trí của từ như đã hiện (`Wager.slots`: cố định, sai, thiếu, thừa).
- **Ghép tranh:** mảnh úp mặt, đặt theo hình dáng (`PuzzleCut`: bức 5, 8, 10, 15 mảnh; server chỉ biết số thứ tự). Mảnh đã đặt nằm trong `Saved.unsentPlacements` tới khi `POST /puzzle/placements` trả lời và được phủ lên mọi snapshot mới, nên mất mạng không làm mất; chỉ khi bị từ chối mảnh mới về khay, kèm gợi ý `notSaved`.
- **Màn hình:** `DailyChallengeView(isPushed:)` (màn chính giữ navigation bar và vuốt back; khi đang chơi thì ẩn cả hai, có ✕ riêng; Profile và Lab mở full screen). Bộ sưu tập (`PuzzleCollectionView`): mỗi lần một bộ theo chip năm (`collectionYear`); "See all" ở màn chính mở full screen có ✕, Profile mở như một màn có back. Bức đã xong mở `PuzzleGalleryView`: tường tranh ivory, mỗi lần một bức có khung (`GalleryFrame`, `GalleryLabel`), vuốt qua lại; lưu ảnh là tranh trơn, chia sẻ là tranh có khung và nhãn. Profile hiện `PuzzleShelf` khi đã đặt ít nhất một mảnh.
- **Store và nguồn:** một `DailyChallengeStore` cho mọi màn, nhận `PuzzleSource`: `LivePuzzleSource` (API, inject toàn app) hoặc `LabPuzzleSource` (bản thử trên máy trong Practice Lab, `\.labPuzzle`: đề trong `Resources/daily_challenge.json` và tranh trong `puzzle_set.json`, không cần ngày học, quảng cáo mẫu, menu bình thí nghiệm cho các trạng thái hiếm). Mở màn chính thì lấy lượt sẵn sàng (`POST /puzzle/turns` chốt đề); mở bộ sưu tập thì không.
- **Luật thuần:** `DailyChallengeRun` (`Codable`) ghi `PuzzleEvent`; commit body (`PuzzleCommitBody`) encode một lần và giữ tới khi server trả lời. Phải chấm đúng như `replayEvents` của backend: `PuzzleBackendParityTests` nhúng `test/fixtures/puzzle-replay.json` của backend, chép lại mỗi khi luật đổi. Bảng nối từ nạp thêm như Match Madness `staggered` (chỉ phía client).
- Âm thanh `Resources/Sounds/challenge_*.wav` do `tools/daily_challenge_sounds.py` sinh: sửa script, không sửa file.

## 8. My Words (`Features/Words/`)

- **Thống kê thư viện** (`GET /me/words/stats`): số từ đã học, số cần luyện, số đọc trôi chảy.
- **Practice:** ô **Weak Words** ("Words you keep missing"), ô **Speaking Practice** ("Say your words out loud"), hàng **Random Practice** (push sang `RandomPracticeView`).
- **Random Practice:** chỉ chọn **nguồn từ** (không còn chọn kỹ năng): tất cả từ đã học, một Collection (chọn tất cả hoặc một số Topic trong đó), hoặc từ tự thêm. Chưa plan gì cho tới khi bấm Start.
- **Danh sách từ đã học**, mới nhất trước, phân trang khi cuộn gần cuối, tìm theo từ hoặc nghĩa (không phân biệt dấu). Mỗi dòng có chấm nghĩa "x / y nghĩa đã học". Nút "Add word" và link "Manage added" mở hai sheet từ tự thêm (mục 12).
- **Chi tiết từ** (`WordDetailSheet`): mọi nghĩa nhóm theo loại từ, định nghĩa, ví dụ, phát âm, level CEFR của nghĩa (`LevelPill`, ở mọi collection; đây là chỗ duy nhất hiện level của nghĩa). Mỗi nghĩa có:
  - **Một pill trạng thái** (`MeaningStatusPill`): Not learned / Learned / Needs practice (lần trả lời gần nhất sai, cùng định nghĩa với Weak Words) / Next session (vừa chọn học).
  - Nghĩa đã học: ngày học, khả năng còn nhớ (%) và ngày ôn kế tiếp, **trạng thái nói** (Not tried yet / Practicing / Said fluently, kèm điểm gần nhất và tốt nhất).
  - Nghĩa chưa học: nút **"Learn this meaning"** (đưa vào buổi Daily kế tiếp như một nghĩa mở rộng).
  - Link **"Report a problem"** ngay sau ví dụ (ẩn với nghĩa người dùng đã tự sửa).

## 9. Learning Journey (`Features/LearningJourney/`)

Chỉ là lịch sử, không bắt đầu gì. Contract FRONTEND_FLOW §17.

- **Thẻ trên Home** (`LearningJourneyCard`): số từ mới tuần này kèm các từ mới nhất, và ngày học dạng **thẻ đóng dấu** (`StampCard`: số ô = mục tiêu ngày học, mỗi ngày học một dấu; đếm ngày, không đếm buổi). Chạm mở trang Journey.
- **Trang Journey** (`LearningJourneyView`): segmented Week / Month / All, "Tracking since …". Ba khối giữ nguyên hình dạng ở mọi kỳ: thẻ từ vựng (tổng số từ + biểu đồ cột từ mới theo ngày/tuần/khoảng, `JourneyBar`), các từ mới nhất dạng tile ("+N", "See all N words"), và các điểm nổi bật hoạt động (ngày học, ngày học nhiều nhất, số từ đã ôn); dòng không có gì để nói thì bỏ.
- **Sheet danh sách từ** (`JourneyWordsSheet`): chip lọc theo Topic, nhóm theo ngày/tuần/tháng với nhãn ghim gập được, phân trang.
- Shell luôn làm mới tóm tắt khi hiện lại; mỗi commit gọi `invalidate()` (`PracticeSessionStore.onCommitted`) nên các kỳ đã cache (5 phút) cũng tải lại. Tải lỗi thì giữ dữ liệu cũ, không hiện số 0.

Thư mục `Features/Journey/` (bản đồ chặng/checkpoint cũ) không còn màn nào dẫn tới.

## 10. Year in Review (`Features/YearInReview/`)

Nội dung, luật và các đợt phát hành: `docs/year-in-review.md`; màn hình: luồng 11 của `design/ui-design-mockup/ui-mockup.html`; contract FRONTEND_FLOW §20 (`GET /me/year-review`). Chỉ là lịch sử: không đổi tiến trình, SRS hay LP.

- **Kỳ** (`YearPeriod`): bộ năm Y đếm từ 1/12 năm Y−1 đến hết 30/11 năm Y, như nhau với mọi người và chốt trước khi mùa mở, nên số liệu không bao giờ đổi. Bìa, ảnh chia sẻ và mỗi dòng của album in kỳ dưới năm (`YearDay.period`); `monthlyWords` chạy từ tháng 12 đến tháng 11. Server gửi `review.period`, thiếu thì app tự suy theo cùng luật.
- **Lối vào:** `YearReviewHomeCard` trên Home, dưới thẻ Daily, khi có `seasonEntry` (1/12–31/1). Nền là ảnh của đợt phát hành (`Assets.xcassets/YearReview/home-<issue>`, do `tools/year_review_backgrounds.py` sinh: sửa script, không sửa file); năm, số và sticker vẽ bằng code trên lưới 342 × 320. Settings → Year in Review mở năm thật từ server hoặc các năm mẫu (`YearReview.Sample`).
- **Luồng trang** (`YearReviewView`): các trang tự chạy theo `YearReviewPage.playDuration`; giữ để dừng; chạm hai phần ba bên phải: trang sau, một phần ba bên trái: trang trước. Không tự chạy khi có VoiceOver, khi app ở nền hay ở trang chia sẻ. `YearReview.pages` là luật duy nhất "không có dữ liệu thì không có trang".
- **Ảnh chia sẻ:** bộ tem của năm (`YearStampSetCard`), render 3× bằng `ImageRenderer`.
- **Đợt phát hành** (`YearEdition`): màu nhấn (chỉ bìa, thẻ Home, bộ tem), họa tiết bìa, hình tem, biểu đồ tháng, dấu bưu điện, giấy album. Màu dữ liệu không đổi theo đợt. Key lạ thì hiện như đợt đầu.
- **Album tem** (`YearStampAlbum.swift`, 11.A1–11.A3): `YearAlbumShelf` trên Profile dưới kệ tranh khi `years` không rỗng (ba tem lớn mới nhất, rồi "+N"); `YearAlbumView` (`ShellPage.yearAlbum`, mỗi năm một dòng, "New" ở năm của mùa); `YearAlbumYearView` (full screen: bộ tem, "Look back at …" chạy lại năm đó theo đợt của nó, Share / Save image). Album tải review của các năm đang hiện (`loadMissing`): skeleton khi tải, tem từ số liệu của entry (`YearReview(stampOf:)`) khi tải lỗi.
- **Store:** `YearReviewStore` (mùa, `years` của album, một `YearReview` mỗi năm; `MainShellView` làm mới, đăng xuất thì xóa). `YearReview(wire:)` map `YearReviewWire`. Ngày là ngày local của server lúc 0 giờ UTC, viết bằng `YearDay` như `JourneyDate`.

## 11. Ranking (`Features/Ranking/`)

Tab thứ ba (`MainTab.ranking`, giữa My Words và Profile). LP và Tier ghi nhận công sức, không đo trình độ. Contract FRONTEND_FLOW §14.

- **LP** kiếm từ học từ mới, ôn đúng hạn và luyện thêm; đúng hay sai như nhau, mỗi từ chỉ được LP giới hạn số lần mỗi ngày. LP tuần reset mỗi thứ Hai.
- **Tier** trọn đời (7 bậc: First Steps → Lasting Mark), mở theo LP trọn đời và số ngày học. Profile có `ProfileTierCard`; màn kết quả báo Tier vừa mở.
- **Huy hiệu Tier** (`Illustration.tierBadge(level:key:)`, bộ `tier-0…7-spot`, bảng màu riêng, DESIGN_SYSTEM 4.7): 40 pt trên thẻ Tier của Profile, 24 pt sau tên ở mỗi hàng bảng xếp hạng (`TierBadgeIcon`; bậc 0 không có).
- **Màn Weekly ranking:** khoảng tuần và giờ reset, thẻ LP tuần + hạng (hoặc "About top x%" khi ước lượng), bảng xếp hạng "All" / "Around me". Hàng của người khác có nút ⋯ để **báo cáo** (lý do lấy từ server).
- **Opt-in:** mặc định không hiện tên trên bảng. Lần đầu mở tab có `RankingIntroSheet` (Join / Edit name and avatar / Not now); chỉ "Join" hoặc công tắc trong Settings mới bật `leaderboardVisible`. Tên và avatar sửa ở `EditPublicProfileSheet` (đổi tên có thời gian chờ).
- Backend tắt ranking (`rankingEnabled = false`): hiện "The leaderboard opens soon", LP và Tier vẫn tính.
- Không gây áp lực: không có đồng hồ trên Home, không có rank trên màn kết quả.

## 12. Tự thêm từ (`Features/CustomWords/`)

Mở từ My Words. Hai sheet: **Add word** và **danh sách từ tự thêm**.

1. Gõ từ (1–64 ký tự, chỉ chữ cái, dấu cách, `-`, `'`, bắt đầu bằng chữ cái; kiểm tra ngay trên máy).
2. Backend tra kho chung, có thể mất vài chục giây khi phải gọi AI (timeout client ≥ 65 s).
3. Kết quả: **existing** (các nghĩa đã có: thêm được / đang dịch / không khả dụng; "Không có nghĩa tôi cần" tra lại kèm mô tả ngữ cảnh), **draft / new_meaning_draft** (tối đa 3 nghĩa AI tạo, xem trước, chọn, sửa), **invalid**. Gõ dạng biến thể có thể trả về lemma.
4. Thêm vào lộ trình. Từ tự thêm được học trước từ của topic, qua session daily.

Danh sách: xem, sửa nội dung riêng (nghĩa, định nghĩa, 1–3 ví dụ, đoạn highlight), khôi phục bản gốc, xóa (hỏi bằng `ConfirmSheet`). **Bản sửa chỉ áp dụng cho chính người dùng đó.**

## 13. Báo lỗi nội dung (`Features/ContentReport/`)

`ContentReportSheet` (qua `.contentReportSheet($target)`): chọn lý do (nghĩa sai, định nghĩa sai, ví dụ sai, đáp án nên được chấp nhận, câu hỏi sai, lỗi audio, khác) và ghi chú. Mở từ cờ trong session (câu hỏi của task, hàng "See details" của thẻ Learn; tắt trong Lab và khi mic đang bận) và từ "Report a problem" trong chi tiết từ. Báo cáo không đụng tới attempt, session hay commit. Gửi lại báo cáo chưa có trả lời dùng cùng `clientReportId`. Contract FRONTEND_FLOW §18.

## 14. Premium, gói free và quảng cáo

Server quyết định ai là Premium (`GET /me` → `plan`); app không bao giờ tự cấp. `plan.limits == nil` nghĩa là không giới hạn (Premium, backend tắt `FREEMIUM_ENABLED`, hoặc backend cũ). Setup: `docs/PREMIUM_SETUP.md`; contract FRONTEND_FLOW §16.

| Giới hạn free | Ở app |
|---|---|
| Collection | Giữ collection đã lưu (backend `FREE_COLLECTION_LOCKED`); trong `EditFocusView` collection khác mờ (`LearnerStore.lockedCollectionID`), chạm mở `PaywallView(reason: .collection)` |
| Số từ mới (`maxNewWords`) | Home đổi thẻ Daily (mục 4); plan rỗng vì `free_limit` đóng session với `FollowUp.upgrade`, shell mở paywall. Ôn và nghĩa mở rộng vẫn chạy |
| Chấm phát âm | Chỉ chấm trên máy, không điểm (mục 5.7) |

Gói free **không còn giới hạn số Topic** (`maxTopics`, `PaywallReason.topics`, xử lý `FREE_TOPIC_LIMIT` đã bỏ).

- **Paywall** (`PaywallView(reason:)`: general, collection, words, speaking): màn duy nhất nhiều màu. Bước 1 bảng Free vs Premium, bước 2 các thẻ gói (`PaywallPlanList`; pill tiết kiệm chỉ khi gói năm thật sự rẻ hơn, `yearlySavingPercent`), gói trọn đời tách riêng dưới "Or pay once", nút hành động màu Sun.
- **Gói nào hiện, theo thứ tự nào** do server chọn (`features.appStorePaywall`, `LearnerStore.paywallProductIDs`); backend cũ: năm + tháng.
- **Ưu đãi khi chạm giới hạn** (FRONTEND_FLOW §16.1): `GET /me` `limitOffer` (`LearnerStore.openLimitOffer()`) mở khi hết từ free, trong 48 giờ, cho người chưa từng có Premium. Lúc đó `PaywallView(reason: .words)` mở ở `PaywallOfferStep` thay cho bảng so sánh, và sản phẩm của ưu đãi (`yearlyWelcome`) thế chỗ gói năm ở bước chọn gói. Cần giá giới thiệu trả trước (`PremiumOffer.introPrice`, chỉ khi StoreKit báo Apple ID đủ điều kiện); không có thì paywall như thường. `MainShellView` tự mở một lần mỗi ưu đãi (`limitOfferShownUntil`), không đè lên quảng cáo hay follow-up.
- **StoreKit** (`Features/Premium/`): `StoreKitClient` (`LiveStoreKit`, `NoStoreKit` cho preview), `PurchaseStore` nghe `Transaction.updates` từ lúc mở app, đồng bộ `currentEntitlements` khi hồ sơ đã tải, gửi mỗi transaction đã xác minh lên `POST /me/subscriptions/appstore` và chỉ `finish` sau khi server trả lời (hoặc khi `APPSTORE_TRANSACTION_OWNED/INVALID`). Product id: `PremiumProduct` = backend `APPSTORE_PRODUCT_IDS` = `Syll.storekit`: `monthly`, `halfYear` (sáu tháng), `yearly`, `yearlyWelcome` (ưu đãi giới hạn), `lifetime` (non-consumable; `plan.lifetime`, không có ngày hết hạn, không có nút quản lý). Giá và chiến lược: `docs/PREMIUM_SETUP.md`.
- **Phút chấm phát âm** của Premium (`speechAllowance` của `/me`): xem mục 5.7; `PremiumPlanSheet` hiện phút còn lại (`SpeechAllowanceCard`).
- **Redeem code** (`RedeemCodeSheet`, khi `features.redeemEnabled`).
- **Profile:** `ProfileUpgradeCard` (free, rương Premium đóng) hoặc `ProfilePremiumCard` → `PremiumPlanSheet` ("Your plan": quản lý, khôi phục, redeem). Settings không có mục Premium.
- **Quảng cáo** (`Features/Ads/`, setup `docs/ADS_SETUP.md`): `AdStore` đếm số session đã xong (không tính Lab) trong `UserDefaults`, hiện interstitial sau mỗi `features.adEverySessions` session cho người có `plan.limits`, từ `MainShellView` khi màn session đóng không kèm follow-up; không bao giờ lúc mở app. Quảng cáo thưởng (`RewardedAdProviding`, `AdMobRewardedAds`) chỉ dùng cho lần chơi lại của Puzzle (mục 7). Phần AdMob (`AdMobInterstitials`: UMP consent → ATT → SDK; `AdMobRewardedAds`) chỉ biên dịch khi có package `GoogleMobileAds`; hiện project chưa thêm nên dùng `NoInterstitialAds` / `NoRewardedAds`.

## 15. Profile và Settings

**Profile** (`Features/Profile/`), từ trên xuống:

- **Danh tính:** avatar + tên công khai, link "Edit name and avatar". Chưa có tên thì hiện "Learner".
- **Thẻ gói** (Premium hoặc Upgrade, mục 14) và **thẻ Tier** (LP trọn đời, Tier kế tiếp, huy hiệu Tier 40 pt).
- **Kệ tranh** (`PuzzleShelf`, khi đã đặt ít nhất một mảnh, mục 7) và **Album tem** (`YearAlbumShelf`, khi có năm, mục 10).
- **Your level** (chỉ với bộ theo trình độ; sheet Level `EditLevelView`, kèm bài test).
- **Your focus** (sheet Focus `EditFocusView`): collection kèm dòng thông tin của bộ (`factsLine`); bộ theo trình độ có hàng level → trang chọn level (`LevelChoiceSection`, dùng chung với `EditLevelView`) và "Prioritise topics" (tùy chọn); bộ theo chủ đề có chip topic và "Learning order" ("Mix topics" / "One topic at a time", trang xếp thứ tự kéo thả). Mỗi Topic hiện tiến độ "45/120", topic học xong có nhãn và xếp cuối. Bỏ một Topic đã học thì footer giải thích các từ đó vẫn được ôn.
- Các sheet kế hoạch (Level, Focus, Routine) lưu bằng `PlanSaveButton`: lưu lỗi thì sheet vẫn mở, lỗi hiện ngay trên nút (không dùng toast).
- **Your routine:** độ dài mỗi buổi ("About 10 min" hoặc "10 new words"), số từ ôn/buổi (chỉ chế độ số từ), ngày học, nhắc học, và các công tắc lưu ngay:
  - **Speaking practice** (`LearnerStore.setDailySpeaking`).
  - **Learn more meanings** (`expandKnownWords`, mặc định bật): mỗi buổi thêm tối đa 3 nghĩa mới của từ đã nhớ chắc.
  - **Balance reviews and new words** (chỉ chế độ số từ). Khi đang giảm từ mới tạm thời: "Lowered to N new words" kèm nút **Cancel**.
- **Review:** các Collection đã học ít nhất 1 từ, mỗi cái một công tắc ôn. Collection đang học luôn được ôn. Tạm dừng thì từ chỉ thuộc Collection đó không vào daily, nợ ôn, Weak hay Random "Tất cả"; lịch ôn giữ nguyên.

Sheet **Routine** (`EditRoutineView`): `SessionSizeEditor` với segmented **By time** (5/10/15 phút, server tự chia) / **By words** (1–30 từ mới cố định, kèm `ReviewsPerSessionPicker`: theo số từ mới hoặc một số cụ thể), ngày học, nhắc học. Hai công tắc speaking và nghĩa mở rộng không nằm trong sheet. Đóng sheet không lưu thì bỏ bản nháp.

**Settings** (`Features/Settings/AppSettingsView.swift`):

| Nhóm | Mục | Tác dụng |
|---|---|---|
| Interaction | Sound effects | Bật/tắt tiếng bấm, đúng/sai và nhạc mừng cuối phiên (`SettingsAwareSoundEffects`, mặc định bật); không ảnh hưởng phát âm của từ |
| | Haptics | Bật/tắt rung (`SettingsAwareFeedback`) |
| | Reduce motion | Giảm chuyển động trong app, cộng với cài đặt hệ thống |
| Leaderboard | Show me on the leaderboard | Bật/tắt hiện tên, avatar, Tier và LP tuần (khi hồ sơ có trường này) |
| App | Language | Ngôn ngữ giao diện, áp dụng ngay |
| | Practice Lab | Thử template bài tập, không ảnh hưởng tiến trình |
| | Year in Review | Mở năm thật từ server hoặc các năm mẫu (`YearReview.Sample`), mục 10 |
| | Syllie animations | Xem trước các animation Rive của Syllie |
| | Cuối buổi học | Phát thử màn cuối buổi học với kết quả mẫu, chọn được từng biến thể |
| | About Syll | Phiên bản app |
| Account | Change password | Mục 2 |
| | Log out, Delete account | Mục 2 |

## 16. Nhắc học

`NotificationReminderScheduler` đặt một notification lặp lại cho mỗi ngày học, vào giờ người dùng chọn. Quyền notification chỉ được xin khi bật nhắc học. Mỗi lần lưu kế hoạch thì lịch nhắc được đặt lại; xóa tài khoản thì hủy hết.

## 17. Practice Lab (sandbox)

Từ Settings. Ba phần:

- **7 template**, mỗi template có các task mẫu trong `Resources/practice_lab.json` (đúng định dạng plan của backend). Chạy bằng chính các task view của session thật, qua một `PracticeSessionStore` riêng ở chế độ sandbox: chấm trên máy, không plan, không assess, không commit.
- **Challenge games:** Puzzle Challenge bản thử (`LabPuzzleSource`, chạy trên máy, mục 7) và Match Madness có giờ và không giờ (`ChallengeRunStore.startSandbox`, plan tĩnh, không gọi API).
- **Results screens:** các fixture trong `Resources/results_lab.json` hiện trên màn kết quả thật.

---

# Phần B. Core function

## 18. Cấu trúc mã nguồn

```text
Syll/
├─ App/              VocabFlowApp (dựng mọi store, inject bằng .environment), AppRootView (route)
├─ Networking/       APIClient, APIConfiguration, APIError, TokenStore, VocabAPI
├─ Domain/
│  ├─ Practice/      PracticeTask, TaskAttempt, TaskEvent, SessionPart, RecordingScoring, PronunciationScore, ResultSummaryModels
│  ├─ Challenge/     model map/run, MatchMadnessEngine, ChallengeBoardOrdering, ChallengeBoardSlots
│  ├─ DailyChallenge/ Puzzle Challenge: DailyChallengeRun, DailyChallengeSet, PuzzleCut, PuzzleModels, PuzzleSet
│  ├─ YearReview/    model wire của Year in Review
│  ├─ Ranking/       LP, Tier, leaderboard, hồ sơ công khai
│  ├─ Premium/       PremiumPlan, AppFeatures, FreeAllowance, PremiumProduct
│  ├─ Models/        LearningPreferences, LearningJourney, ContentReport, VocabularyItem, ...
│  ├─ CustomWords/   CustomWord và các kiểu lookup
│  ├─ Journey/       Journey cũ (chờ gỡ)
│  ├─ Content/       DemoContentRepository, ContentValidator, TopicCatalog, DemoSeed
│  └─ Learning/      SessionReducer (engine demo cũ)
├─ Features/         Auth, Launch, Onboarding, PlacementTest, Main (shell, LearnerStore), Home, Practice (+ Tasks, Results,
│                    PartOpeningView), Words, CustomWords, LearningJourney, YearInReview, DailyChallenge (Puzzle), Ranking,
│                    Premium, Ads, ContentReport, Profile, Plan, Settings, PracticeLab, Challenge, Learn;
│                    Journey/Build/Recall/Results/Templates là phần cũ
├─ DesignSystem/     Tokens, Motion, Components (Controls, ConfirmSheet, Toast, Skeleton, Illustration, các view Syllie, ...)
└─ Resources/        Localizable.xcstrings, InfoPlist.xcstrings, practice_lab.json, results_lab.json, demo_words.json,
                     daily_challenge.json + puzzle_set.json (Puzzle bản thử), Animations/ (syllie.riv, Motion/motion-*.json: illustration motions and confetti from the illustration skill),
                     Sounds/ (celebrate_*, challenge_*, đúng/sai, click), Assets.xcassets (Illustrations, YearReview, ...)
SyllTests/           XCTest (target VocabFlowTests)
```

Project dùng file-system synchronized groups (`objectVersion = 77`): file mới trong `Syll/` hoặc `SyllTests/` tự được thêm, không sửa `project.pbxproj`.

## 19. Kiến trúc state

- Store là class `@Observable @MainActor`, dựng **một lần** trong `VocabFlowApp` và inject bằng `.environment(...)`. View đọc qua `@Environment(StoreType.self)`.
- Không có `NavigationStack` ở gốc: đổi màn hình là đổi state của store. `AppRootView` tính một `RouteID` rồi đổi view bằng `.id(route)` + transition. Session có `sessionToken` mới mỗi lần.
- Trong shell, mỗi tab có `NavigationStack` riêng cho trang con (`ShellPage`: settings, randomPractice, learningJourney, challengeMap, puzzle, yearAlbum). Sheet sửa kế hoạch treo trên stack của Profile.

| Store | Trách nhiệm |
|---|---|
| `AuthStore` | Pha auth, đăng nhập/đăng ký/social, quên/đổi mật khẩu, đăng xuất, xóa tài khoản, `hasSignedInBefore` |
| `AppSettingsStore` | Sound effects, haptics, reduce motion, ngôn ngữ giao diện |
| `LearnerStore` | `GET /me` (quyết định onboarding), learn-home, catalog, thư viện từ và thống kê, gói và giới hạn free, ưu đãi giới hạn (`openLimitOffer`), gói hiện trên paywall, phút chấm phát âm, cài đặt lưu ngay (speaking, nghĩa mở rộng, cân bằng, giảm tạm thời, tạm dừng ôn), "Learn this meaning", màn lựa chọn nợ ôn. Vẫn tải checkpoint/Journey cũ |
| `OnboardingStore` | Các bước onboarding (route public), bản nháp kế hoạch, `isSigningIn`, gửi kế hoạch sau khi có tài khoản (`submitPlan`) |
| `PlacementTestStore` | Bài test xếp level |
| `LearningPlanStore` | Kế hoạch học lưu trên máy, `PendingOnboarding` chờ tài khoản, lên lịch nhắc |
| `PracticeSessionStore` | Session thật: plan → steps → commit, follow-up, known check, recording; chế độ sandbox |
| `LearningJourneyStore` | Tóm tắt Journey theo kỳ và phân trang danh sách từ |
| `DailyChallengeStore` | Puzzle Challenge: mọi màn, chạy lượt, cược, chơi lại, ghép mảnh; nguồn `LivePuzzleSource` hoặc `LabPuzzleSource` |
| `YearReviewStore` | Mùa Year in Review, các năm của album, một `YearReview` mỗi năm |
| `RankingStore` | Meta, LP/Tier, bảng xếp hạng, opt-in, hồ sơ công khai, báo cáo |
| `PurchaseStore` | StoreKit: offers, mua, khôi phục, gửi transaction lên server |
| `AdStore` | Đếm session và hiện interstitial |
| `ContentReportStore` | Gửi báo lỗi nội dung, gửi lại cùng id |
| `CustomWordStore` | Tra, thêm, sửa, xóa từ tự thêm |
| `ChallengeMapStore`, `ChallengeRunStore` | Challenge Map và một run Match Madness (retry, khôi phục run bị kill, sandbox) |
| `TemplateSandboxStore` | Điều hướng Practice Lab, giữ `PracticeSessionStore` sandbox riêng |
| `ProgressStore`, `SessionStore` | Engine demo cũ |

Preview phải inject đủ bộ store bằng test double (`NoOpFeedback`, `SilentSpeech`, `InMemoryPreferencesStore`, `NoReminders`, `OfflineVocabAPI`, `SilentAudioClips`, `NoVoiceRecorder`, `NoStoreKit`, `NoInterstitialAds`, `defaults: nil`); xem `#Preview` trong `AppRootView.swift`.

## 20. Networking

- **`APIClient`** (actor): gắn bearer token, gặp `401` thì refresh **một lần** rồi retry request gốc một lần; refresh cũng `401` thì đăng xuất. Retry có backoff cho lỗi `retryable`.
- **`TokenStore`**: access và refresh token trong Keychain (`KeychainTokenStore`).
- **`VocabAPI`**: protocol liệt kê mọi call; `LiveVocabAPI` gọi backend, `OfflineVocabAPI` trả dữ liệu mẫu cho preview.
- **`APIError`**: map `{code, message, retryable, requestId}` của backend, có `userMessage` đã localize.
- Mọi trường mới đều tùy chọn khi giải mã, enum lạ thành `.unknown` (`LenientEnum`), nên backend cũ vẫn chạy.

| Nhóm | Call |
|---|---|
| Auth | signUp, logIn (email / Google / Apple), requestPasswordReset, resetPassword, changePassword (lưu `session` mới trả về), signOut, deleteAccount |
| Public (chưa đăng nhập) | publicCatalog, publicWordCount, publicPlacementTest, scorePlacementTest |
| Hồ sơ và kế hoạch | profile, updateLevels, placementTest, submitPlacementTest, updateSettings, updateScope, catalog |
| Home và nợ ôn | learnHome, acknowledgeReviewLoad, setNewWordOverride, clearNewWordOverride, setReviewPaused |
| Session | planSession, assessRecording, commitSession, commitStatus |
| Thư viện | words, wordStats, wordDetail |
| Custom word | lookupCustomWord, addCustomWord (cả "Learn this meaning"), customWords, removeCustomWord, overrideCustomWord, clearCustomWordOverride |
| Journey | learningJourney, learningJourneyWords |
| Year in Review | yearReview |
| Puzzle | puzzleOverview, puzzleCollection, openPuzzleTurn, replayPuzzleTurn, commitPuzzleAttempt, placePuzzlePiece |
| Ranking | rankingMeta, myRanking, tierDetail, leaderboard, markRankingIntroSeen, updatePublicProfile, reportLearner, rankingHistory (chưa dùng) |
| Premium | syncAppStoreTransaction, redeem |
| Báo lỗi | submitContentReport |
| Challenge | challengeMap, issueChallengeRun, startChallengeRun, commitChallengeRun, challengeRunStatus, quitChallengeRun |
| Cũ, chờ gỡ | checkpointChallenges, journey |

`updateSettings` gửi **một trong hai** `sessionMinutes` (chế độ tự động) hoặc `dailyNewWordGoal` (chế độ số từ); gửi cả hai là `400`.

## 21. Session engine

### 21.1. Decode plan (`PracticeTask`)

`SessionPlan` gồm `sessionId`, `mode`, `expiresAt` và `steps` có thứ tự: `learn(id, card)` hoặc `practice(phase, task)`. **Template hoặc variant lạ làm hỏng cả plan, có chủ ý.** Plan rỗng (`sessionId: null`) → stage `empty`.

Plan daily có thêm `newWords {requested, issued, expansions, withheldReason}` và `reviewWords`. `steps` được giải mã hai lần: một lần thành `[PlanStep]`, một lần để lấy trường phụ (`sourceTopics` theo task id, `knownChecks` theo task check), nên `PlanStep` giữ nguyên hình dạng. Mỗi thẻ Learn có `newItemKind` (`new_word` hoặc `expansion`).

`PlanRequest`: `mode`, `capabilities` (`audioPlayback` theo `PracticeAudio.canPlay`, `microphone` theo `VoiceRecorder.canRecord`), `reviewOnly`, `knownCheck`, `filter` (Random: `collectionId`, `topicIds` hoặc `customOnly`).

### 21.2. `TaskAttempt`: state thuần của từng task

Mỗi task có một `TaskAttempt` (struct, không phụ thuộc UI) giữ status, số lần thử, số gợi ý, tile đang đặt, và danh sách `TaskEvent`. Nó thực thi trước những luật mà nếu vi phạm thì backend từ chối **cả commit** với `422`:

- `seq` tăng ngặt trong mỗi task; không có event nào sau một submit đúng; không submit vượt 1 + `maxRetries`.
- Fly Reorder: `submit.tileIds` đúng bằng dãy hiện tại sau khi phát lại tap/remove/move.
- Match: không gửi lại cặp đã đúng; task chỉ kết thúc khi mọi cặp đúng hoặc có `reveal`.
- Task recall đầu tiên trong vòng học mới phải có ít nhất một submit.
- Tối đa 200 event mỗi task.
- `deliveryMode` cho prompt audio: `audio` chỉ khi đã phát được thật.

`PracticeSessionStore` là lớp mỏng: hàm intent (`submitOption`, `submitText`, `tapTile`, `useHint`, `reveal`, `tryAgain`, `markKnown`, ...) gọi vào attempt, rồi gắn side effect (haptic, âm thanh, mood của Syllie).

### 21.3. Commit

- Body (`learnStepsCompleted`, `knownLearnSteps`, `taskResults`) được **encode một lần** và giữ lại, nên mọi lần retry gửi đúng từng byte; backend coi commit lặp cùng body là idempotent.
- Body không chứa task known check đã bỏ, task được bỏ nhờ "I know this meaning", và learn step của từ đã biết.
- Lỗi `retryable` → `failed(.commit)`, retry gửi lại cùng body. `409 SESSION_PAYLOAD_CONFLICT` → gọi `commit-status`.
- `SESSION_STALE`, `SESSION_EXPIRED`, `SESSION_NOT_OWNED`, `TASK_DATA_INVALID` → `failed(.sessionLost)`.
- Commit response mang `summary` (nhóm kết quả, `speaking`), `lp`, `tier`, `scopeEvents`. Màn kết quả cộng LP của cả hai commit daily (`SessionEffort`).
- Khi màn session đóng, shell hiện lại và làm mới learner, Challenge Map và Journey.

### 21.4. Audio và giọng nói

`PracticeAudio` phát prompt audio, clip phát âm và âm thanh ngắn (`Resources/Sounds/`, nạp trước); `SpeechProviding` đọc từ bằng giọng thiết bị khi không có audio; `VoiceRecorder` ghi âm (tối đa 20 s) và báo mức âm lượng; `OnDeviceSpeechTranscriber` nhận dạng giọng trên máy. Prompt audio "mù" không bao giờ hiện text để khỏi lộ đáp án.

## 22. Design system và motion

Quy tắc đầy đủ: `design/DESIGN_SYSTEM.md`; màn hình theo flow: `design/ui-design-mockup/ui-mockup.html`. App, hai tài liệu này phải đồng bộ: sửa UI thì sửa tài liệu trong cùng thay đổi; khi lệch thì app đúng.

- **Token** trong `DesignSystem/Tokens/` (năm dải màu Ink, Blue, Green, Coral, Sun; dải Grape chỉ cho Premium). Dùng token, không dùng giá trị literal.
- **Thiết kế là thảo luận:** ý tưởng thiết kế là đề xuất để bàn, không phải lệnh; trước khi làm phải nêu nhận định (đồng ý / đồng ý kèm lưu ý / không đồng ý kèm phương án khác) và so với quy ước sẵn có.
- **Rõ ràng cho người học trước tiên** (DESIGN_SYSTEM §3.12): nói thẳng ngay chỗ người học đang nhìn, gọi tên cả hai loại thay vì một, một luật không có ngưỡng ẩn.
- **Thiết kế cho dữ liệu thật** (§3.11): mỗi màn dữ liệu phải ổn khi không có, ít, và rất nhiều dữ liệu, ở mọi kỳ của bộ lọc; trên trang chỉ xem trước có giới hạn, đầy đủ nằm trong sheet.
- **Lưới và khoảng cách** (4.3): 4 cột, lề 24 pt trên mọi màn và sheet (`Spacing.screenGutter`), trừ 16 pt trên các màn có thanh tiến độ practice và thanh đáy của chúng (`Spacing.practiceGutter`, `PinnedActionBar(gutter:)`; sheet, ăn mừng và kết quả vẫn 24); khoảng giữa cột 16 pt (`Spacing.gridGutter`: cặp nút, thẻ hai cột; `MascotActionRow` là 1 + 3). Khoảng cách và padding chỉ dùng 4 · 8 · 12 · 16 · 24 · 32 (`xxs…xl`), không tính toán trên token trừ căn chỉnh quang học, cạnh nổi và vùng chạm.
- **Card:** viền `Borders.card` (2 pt, Ink 200, bo 20, không bóng), chọn hay không chỉ đổi màu; hàng trong card ngăn bằng `CardDivider`.
- **Nút:** capsule 50 pt. `PrimaryButton` Ink 800 ở mọi nơi; Blue `.practice` chỉ cho nút bắt đầu luyện tập; Green/Coral chỉ trong panel feedback; `.premium` (Sun) chỉ cho lối vào Premium. **Thứ tự** (5.1): nút phụ luôn dưới nút chính (Continue, rồi "I know this meaning"); trợ giúp cho task (Show answer, gợi ý) là một hàng 44 pt phía trên, "Show answer" ở cạnh trailing.
- **Điều khiển:** dùng `DesignSystem/Components/Controls.swift` (`SelectChip`, `StatusPill`, `IconButton`, `SegmentedControl`, ...). Toggle, tab bar, nút back/đóng giữ kiểu hệ thống. **Xác nhận dùng `ConfirmSheet`** (sheet ngắn có Cancel và Confirm), không dùng `.alert`; swipe action và context menu thay bằng nút ⋯ mở action sheet.
- **Loading** (5.7): nội dung đã biết hình dạng thì hiện skeleton (`Skeleton.swift`: `SkeletonLine`, `SkeletonBlock`, `.skeletonSweep()`), không dùng `ProgressView`; `ProgressView` chỉ cho một hành động đang chạy (đăng nhập, lưu, mua).
- **Toast** (5.8, `Toast.swift`): gửi `ToastMessage.success/info/error` qua `@Environment(\.showToast)`; `AppRootView` có `toastHost()` nên toast sống qua lần đổi route, `.contentReportSheet` có host riêng. Ở đầu màn, mỗi lần một toast, không có ✕. Lưu lỗi trong sheet không phải toast: các sheet kế hoạch dùng `PlanSaveButton`.
- **Minh họa** (DESIGN_SYSTEM §4.7; màn nào dùng hình nào: `docs/illustration-inventory.md`): `Illustration` + `SpotTile` / `IllustrationScene` trong `DesignSystem/Components/Illustration.swift`, hình trong `Assets.xcassets/Illustrations`, sinh bằng `.claude/skills/syll-illustration/gen.py` (không sửa SVG tay). Chỉ để trang trí, ẩn với VoiceOver; `StatusScreen(art:)` hiện một Scene. Scene chỉ có đồ vật, không có Syllie: Syllie chỉ xuất hiện khi chào, phản ứng với người học hoặc chờ.
- **Mọi animation đi qua `MotionCoordinator`** (`@Environment(\.motion)`), tôn trọng cả Reduce Motion của hệ thống lẫn của app. Không gọi `withAnimation` trực tiếp.
- **Haptic** qua `FeedbackProviding` (bọc bởi `SettingsAwareFeedback`); **âm thanh** qua `SoundEffectsPlaying` (bọc bởi `SettingsAwareSoundEffects`, công tắc Sound effects); phát âm của từ đi riêng và luôn phát.

### Syllie (Rive, `Resources/Animations/syllie.riv`)

| Artboard / state machine | Dùng ở | View |
|---|---|---|
| `Syllie` / `Syllie` (+ layer `Snore`) | Trong task, Puzzle Challenge | `SyllieView`, `SyllieReactionView` |
| `Launch` (view model `Launch`, boolean `ready`) | Splash | `SplashView` |
| `Loading` (nested `Syllie` / `LoadingFly`) | Màn chờ | `SyllieLoadingView` |
| `CelebrateCount`, `CelebrateComplete`, `CelebrateUnlock` | Ăn mừng cột mốc: số từ, học hết Collection, Tier mới | `SessionCelebrationView` |
| `CelebrateV2` | Bản dài cũ, app không còn phát | (không) |
| `CelebrateShort` | Ăn mừng cuối các buổi khác (biến thể ngắn) | `SessionCelebrationView` |
| `Celebrate` | Kết quả Challenge | `SyllieCelebrationView` |
| `HomeSyllie` | Home | `HomeSyllieView` / `HomeSyllieScene` |

Mood (`SyllieMood`): `idle`, `happy` và các biến thể, `oops` và các biến thể, `thinking`, `deepThought` → `deepThoughtHold`, `sleepy`; màn Sẵn sàng của onboarding phát `reviewWatch` (đọc card kế hoạch, một vòng) rồi `reviewReady` (gật đầu "sẵn sàng"); `reviewToLearn` còn trong file nhưng app không phát nữa (màn mở đầu các phần không có Syllie). Danh sách đầy đủ, timeline và quy tắc sửa file Rive (artboard mới phải là Component, key tư thế nghỉ ở frame đầu/cuối, giữ nguyên tên; file cloud tên "inky") ở `CLAUDE.md`.

## 23. Localization

- Chuỗi giao diện dùng `LocalizedStringKey`, nằm trong `Resources/Localizable.xcstrings`; chuỗi quyền truy cập ở `Resources/InfoPlist.xcstrings`.
- **Mọi chữ hiển thị không đến từ dữ liệu đều phải localize**: nhãn, nút, tiêu đề, lỗi, accessibility label/hint/value, thông báo VoiceOver, nội dung notification.
- Tham số view nhận `LocalizedStringKey`. Nơi cần `String` dùng `String(localized: "…", bundle: .appLanguage)`.
- `Text(verbatim:)` chỉ cho dữ liệu, số, tên thương hiệu.
- **12 ngôn ngữ bắt buộc** (`AppLanguage.allCases`, thị trường ở `docs/LOCALIZATION_MARKETS.md`): `vi`, `en`, `hi`, `es`, `ja`, `pt-BR`, `ko`, `zh-Hans`, `zh-Hant`, `th`, `ar`, `id`. Mỗi key mới phải có bản dịch (state `translated`) ở **cả 12** trong cùng thay đổi. Chuỗi nhiều tham số dùng specifier có vị trí; chuỗi số nhiều có đủ các nhóm CLDR (tiếng Ả Rập: zero/one/two/few/many/other).
- Tiếng Ả Rập viết từ phải sang trái: `AppRootView` đặt `\.layoutDirection`, layout dùng leading/trailing, không dùng left/right.
- Ngôn ngữ áp dụng ngay: `AppRootView` đặt `\.locale` và dựng lại màn hình; formatter ngoài `Text` dùng `AppLanguage.active.locale`.
- Nội dung học (nghĩa, ví dụ, câu hỏi) đến từ backend theo `explanationLocale`, không qua string catalog.

## 24. Lưu trữ cục bộ

| Dữ liệu | Nơi lưu |
|---|---|
| Access/refresh token | Keychain (`KeychainTokenStore`) |
| Cài đặt app (sound effects, haptics, motion, ngôn ngữ) | `UserDefaults` qua `AppSettingsStore` |
| Máy đã từng đăng nhập (`hasSignedInBefore`) | `UserDefaults` qua `AuthStore` (xóa tài khoản thì đặt lại) |
| Kế hoạch học (bản sao scope, ưu tiên/thứ tự topic, độ dài buổi, ngày học, nhắc học), cờ đã onboarding, `PendingOnboarding` chờ tài khoản | `UserDefaults` qua `LearningPlanStore` (`PreferencesStoring`) |
| Puzzle: lượt đang chơi, kết quả chờ gửi, mảnh chưa gửi (`unsentPlacements`); bản Lab tách key riêng | `UserDefaults` qua `DailyChallengeStore` (`puzzleChallenge.live` / `.trial`) và `LabPuzzleSource` |
| Ưu đãi giới hạn đã tự mở tới khi nào | `UserDefaults` (`@AppStorage("limitOfferShownUntil")` trong `MainShellView`) |
| Số session từ lần quảng cáo trước | `UserDefaults` qua `AdStore` |
| Biến thể ăn mừng lần trước | `UserDefaults` (`CelebrationVariant`) |
| Run Match Madness chưa chốt (`PendingRun`), cờ đã xem hướng dẫn | `UserDefaults` qua `ChallengeRunStore` |
| Lịch sử engine demo | `UserDefaults` qua `ProgressStore` |

Mọi store nhận `UserDefaults` có thể inject hoặc `nil` (in-memory) cho test và preview. Tiến trình học, gói Premium, LP và Tier chỉ nằm ở backend.

## 25. Accessibility

- Reduce Motion (hệ thống + app) tắt hoặc rút ngắn animation, kể cả cảnh chơi của Syllie.
- Mọi thao tác kéo đều có thao tác chạm thay thế (Fly Reorder: chạm để đặt/bỏ tile).
- Không chỉ dựa vào màu: banner đúng/sai có icon và câu feedback; vòng điểm phát âm có tên band.
- Màn ẩn navigation bar vẫn đặt `navigationTitle` để nút back có tên cho VoiceOver.
- Xác nhận dùng `ConfirmSheet` có cả nút hủy và nút xác nhận.
- Minh họa là trang trí, ẩn với VoiceOver; skeleton có `.skeletonAccessibility()`.
- Puzzle với VoiceOver: chọn một mảnh là app tự đặt vào đúng ô; Year in Review không tự chạy trang khi có VoiceOver.
- Layout hỗ trợ RTL (tiếng Ả Rập).

## 26. Engine demo cũ

Còn trong code, **không truy cập được từ UI**:

- **Scored session Learn → Build → Recall → Results:** `Domain/Learning/SessionReducer.swift` là reducer thuần, chứa mọi luật chấm điểm và là đối tượng của test. `SessionStore` bọc reducer, `SessionFlowView` giữ một khung cố định (vẫn dùng `.alert` khi thoát).
- **Nội dung:** `Resources/demo_words.json`. `DemoContentRepository` decode → validate → xáo đáp án theo `seed`. Nội dung không hợp lệ là `fatalError` lúc khởi động, nên mọi sửa JSON phải giữ validator pass.
- Journey/checkpoint cũ (`Domain/Journey/`, `Features/Journey/`) chờ backend migrate rồi gỡ.

## 27. Build và test

```sh
# Build
xcodebuild -project Syll.xcodeproj -scheme Syll \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# Toàn bộ test (XCTest)
xcodebuild -project Syll.xcodeproj -scheme Syll \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test

# Một class
xcodebuild ... test -only-testing:VocabFlowTests/SessionReducerTests
```

Test (`SyllTests/`) tập trung vào logic thuần và store:

- Session: `TaskAttemptTests` (luật event), `PlanDecodingTests`, `PracticeSessionStoreTests`, `ScopeReviewLoadTests`, `TodayStatusTests` (Daily Lesson), `TranscriptMatcherTests`, `PronunciationScoreTests`, `ResultTileTests`, `AnswerEvaluatorTests`, `HighlightedSentenceTests`, `IntroductionPresentationTests`.
- Tài khoản và kế hoạch: `APIClientTests` (refresh/retry), `AccountDeletionTests`, `OnboardingStoreTests`, `PlacementTestStoreTests`, `AppLanguageTests`, `CatalogAppearanceTests`, `ScopeAndLevelWireTests` (bộ theo trình độ / chủ đề).
- Tính năng: `LearnerWordsTests`, `WordSourceTests`, `CustomWordTests`, `LearningJourneyTests`, `RankingTests`, `PremiumTests`, `YearReviewTests`, `SoundEffectsSettingTests`, `IllustrationAssetTests`, `JourneyTests` (Journey cũ).
- Challenge: `MatchMadnessEngineTests`, `MatchMadnessBackendParityTests` (fixture sinh từ code backend), `ChallengeRunStoreTests`, `ChallengeBoardSlotsTests`; Puzzle: `DailyChallengeTests`, `PuzzleBackendParityTests` (fixture `puzzle-replay.json` của backend).
- Nội dung và engine cũ: `ContentValidationTests` / `LabLibraryTests` (nạp đúng file JSON trong bundle), `SessionReducerTests`.

## 28. Thêm một template mới

Template là một phần của contract backend. Cần sửa đồng thời:

1. Backend: generator/curated item, evaluator, luật event.
2. `TaskTemplate` và decode trong `PracticeTask`.
3. Luật trong `TaskAttempt`.
4. View mới trong `Features/Practice/Tasks/`, đăng ký trong `PracticeTaskView`.
5. Task mẫu trong `Resources/practice_lab.json` (`LabLibrary.validate()` yêu cầu mọi template có mặt).
6. Chuỗi mới trong `Localizable.xcstrings`, dịch đủ 12 ngôn ngữ.

*Cập nhật: 10/12/2026.*
