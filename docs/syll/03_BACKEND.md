# Syll: Backend

Backend của Syll nằm ở repo anh em `vocab-backend` (tên cũ _Vocab Flow Backend_). Tài liệu này mô tả kiến trúc, dữ liệu, luồng nghiệp vụ và vận hành ở mức tổng quan. Contract từng endpoint và từng template dành cho client: `vocab-backend/docs/FRONTEND_FLOW.md`. Quyết định spec còn để mở và giá trị đang dùng: `vocab-backend/docs/DECISIONS.md`. Word / Meaning, mở rộng nghĩa, chế độ Tự động: `docs/word-and-meaning.md`. Luật báo lỗi nội dung: `docs/content-reports.md`.

**Trạng thái:** triển khai Spec v0.4 (`vocab-backend/spec/`), là bản Engineering Review Draft **chưa được duyệt**; nhiều phần đã bị `DECISIONS.md` thay thế (FSRS, bỏ hệ thống kỹ năng, Challenge Map). Mọi con số SRS, ngưỡng và hạn mức là **giá trị thử nghiệm**, tập trung ở `src/config/policy.ts` (`policy-trial-v0.4`).

---

## 1. Stack

| Thành phần      | Lựa chọn                                                                                                                           |
| --------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| Runtime         | Node 22.18+, pnpm                                                                                                                  |
| Framework       | NestJS 12 trên Fastify 5, `@nestjs/schedule` cho cron                                                                              |
| ORM             | Drizzle ORM 0.45.4 (ghim bản stable, không dùng 1.0 beta)                                                                          |
| Database        | Supabase Postgres (session TimeZone bắt buộc UTC, app từ chối khởi động nếu khác)                                                  |
| Auth            | Supabase Auth, backend làm proxy; JWT kiểm tra bằng `SupabaseJwtGuard` (global guard)                                              |
| Validation      | zod                                                                                                                                |
| Lịch ôn         | FSRS-6 tự viết (`memory-srs/fsrs.ts`); `ts-fsrs` chỉ dùng trong test để đối chiếu                                                  |
| AI tạo nội dung | Anthropic (`AnthropicLexicalProvider`, model mặc định `claude-opus-5-5`, đổi bằng `LEXICAL_AI_MODEL`)                              |
| Text-to-speech  | ElevenLabs (`ElevenLabsTtsProvider`, đọc theo IPA của từng Meaning), lưu file vào Cloudflare R2 (`R2AudioStorage`)                 |
| Chấm phát âm    | Azure Speech REST (`AzureRestSpeechProvider`)                                                                                      |
| Mua gói         | App Store: kiểm chữ ký JWS tại chỗ (không cần API key). Google Play: Play Developer API qua service account, RTDN qua Pub/Sub push |
| Test            | vitest, chạy trên Postgres 17 nhúng (`embedded-postgres`), không cần Docker                                                        |
| API docs        | Swagger tại `/docs`                                                                                                                |

Mỗi provider là một dòng `useClass` trong `src/app.module.ts` (`SpeechProvider`, `LexicalProvider`, `TtsProvider`, `AudioStorage`, `GooglePlayClient`, `PubSubPushVerifier`), nên thay nhà cung cấp không đụng tới service. Thiếu key của provider nào thì tính năng đó tắt và trả `503 ..._UNAVAILABLE` (`SPEECH_`, `LEXICAL_`, `TTS_PROVIDER_UNAVAILABLE`, `PLAYSTORE_UNAVAILABLE`).

## 2. Module (`src/modules/`)

| Module                  | Trách nhiệm                                                                                                                                                                      |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `auth`                  | Proxy Supabase Auth: signup, login, Google, Apple (kể cả web flow cho Android), quên mật khẩu bằng mã, refresh                                                                   |
| `identity`              | `GET/DELETE /me`, đổi mật khẩu, level, settings, scope; tự tạo user ở request đầu tiên có token hợp lệ                                                                           |
| `catalog`               | Danh sách collection/topic đã publish, localize theo `uiLocale`, kèm màu/icon và số nghĩa đã học                                                                                 |
| `placement`             | Bài test xếp level: sinh đề từ nội dung curated, chấm ở server                                                                                                                   |
| `session-planner`       | `POST /sessions/plan`: chọn Meaning, sinh task, đóng băng plan vào session                                                                                                       |
| `practice-resolver`     | Dựng payload task (prompt, options, tiles, evaluation) theo locale; chọn đáp án nhiễu                                                                                            |
| `practice-evaluator`    | Thuần logic: phát lại events, chuẩn hóa câu trả lời, chấm từng task                                                                                                              |
| `session-commit`        | `POST /sessions/{id}/commit`, `commit-status`: kiểm tra, chấm lại, ghi kết quả trong một transaction, idempotent; dựng thống kê màn kết quả                                      |
| `memory-srs`            | Thuần logic: tín hiệu nhớ, trọng số bằng chứng, FSRS-6                                                                                                                           |
| `speech`                | `POST /sessions/{id}/recording-assess`: gửi audio cho Azure, trả điểm, band, âm tiết và receipt                                                                                  |
| `speaking`              | Thuần logic + SQL: tiến độ nói theo từng cách đọc (`not_tried / practicing / fluent`)                                                                                            |
| `review-load`           | Nợ ôn, giảm từ mới tạm thời, tạm dừng ôn theo collection, chia thời lượng chế độ Tự động; `review-scope.sql.ts` và `weak-scope.sql.ts` là nguồn duy nhất cho R, C, B và "từ yếu" |
| `progress`              | learn-home, thư viện từ, thống kê, chi tiết từ (trí nhớ, phát âm, cần luyện)                                                                                                     |
| `learning-history`      | `GET /me/learning-journey` (+ `/words`): lịch sử học theo tuần / tháng / toàn bộ                                                                                                 |
| `learning-points`       | Sổ LP (ledger), tổng nỗ lực, ngày học hợp lệ, Tier                                                                                                                               |
| `ranking`               | Hồ sơ công khai (username, avatar), bảng xếp hạng tuần, lịch sử, báo cáo người dùng                                                                                              |
| `challenge`             | Challenge Map (Match Madness): map, chapter, run, chấm lại bàn chơi                                                                                                              |
| `entitlement`           | Premium / gói free: App Store, Google Play, redeem code, giới hạn free                                                                                                           |
| `content-report`        | Người học báo lỗi nội dung; hàng đợi duyệt cho admin                                                                                                                             |
| `custom-words`          | Tra từ, AI tạo nháp, thêm vào lộ trình riêng, bản sửa riêng; worker dịch và bù audio                                                                                             |
| `admin`                 | CRUD nội dung, publish/recall, duyệt nội dung AI, audio hàng loạt, phân quyền, kiểm duyệt ranking                                                                                |
| `checkpoint`, `journey` | **Legacy** (§15): Tổng ôn và Journey cũ, chỉ còn đọc / chơi nốt                                                                                                                  |
| `maintenance`           | Cron: hết hạn session/run, dọn dữ liệu, thống kê ranking, chốt tuần, nâng Tier                                                                                                   |
| `health`                | `GET /health` → `{status, version, commit}`                                                                                                                                      |

Dùng chung: `src/common/` (auth guard, HTTP filter, CORS, hằng số domain, mã lỗi), `src/config/` (env, policy), `src/db/` (schema, migrate), `src/seed/`.

Logic thuần (evaluator, reducer trí nhớ, FSRS, interleaver, session budget, bàn Match Madness, LP) **không phụ thuộc Nest hay Drizzle** để test trực tiếp.

## 3. Mô hình dữ liệu

### 3.1. Nội dung

```text
collections (color) ─┬─ collection_localizations
                     └─ topics (color, ios_icon) ─┬─ topic_localizations
                                                  └─ topic_meanings ──► meanings   (membership curated, có thứ tự)

words (language + lower(btrim(lemma)) + homograph_key là unique)
  └─ word_types (loại từ)
       └─ meanings (sense_tier, owner_user_id cho nghĩa riêng)
            ├─ pronunciations (theo Meaning: IPA, audio_asset_key = URL HTTPS phát được)
            ├─ meaning_localizations, meaning_examples ─ example_localizations
            ├─ meaning_publications (snapshot bất biến) ─ active_meaning_publications
            └─ practice_items (curated) ─ practice_item_localizations, practice_item_targets
lexical_drafts      bản nháp do AI tạo (nguồn duy nhất khi ghi vào kho chung)
```

- **Meaning là đơn vị học, Word là đơn vị đếm.** Tiến trình, FSRS và task đều theo Meaning, nên một từ thuộc nhiều Topic/Collection vẫn chỉ có một lịch ôn. Mọi con số tiến độ người học thấy (journey, free limit, kết quả session) đếm theo Word.
- **Phát âm thuộc Meaning**, không thuộc loại từ: các nghĩa cùng mặt chữ có thể đọc khác nhau (bass /bæs/, /beɪs/).
- **Publication bất biến:** khi publish, nội dung của Meaning được chụp thành `meaning_publications` (trigger chặn sửa). Sửa sau publish chỉ có hiệu lực ở lần publish kế tiếp.
- **`sense_tier`** (`core` / `common` / `peripheral`, NULL coi là `common`) quyết định nghĩa nào được dạy trước và nghĩa nào tính vào "thành thạo". Không nằm trong snapshot, sửa là có hiệu lực ngay. **`popularity` đã bị bỏ**: admin không nhận nữa, cột chờ xóa ở migration sau.

### 3.2. Người học

| Bảng                                                                                                          | Nội dung                                                                                                                                                                                                                                                                                                                 |
| ------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `app_user`, `deleted_identities`                                                                              | User (id Supabase, username, avatar, cờ ranking), danh sách identity đã xóa (chặn tạo lại bằng token cũ, giữ 7 ngày)                                                                                                                                                                                                     |
| `user_settings`                                                                                               | `explanationLocale`, `uiLocale`, `timeZone`; cỡ buổi: `sessionMinutes` (Tự động) hoặc `dailyNewWordGoal` (Tự chọn), CHECK đúng một cột có giá trị; `weeklySessionGoal`, `reviewsPerSession`, `dailySpeaking`, `expandKnownWords`, `autoBalanceNewWords`, giảm từ mới tạm thời (`newWordOverride…`), `leaderboardVisible` |
| `user_learning_scope`, `user_active_topics`                                                                   | Collection đang học và các topic đã chọn. Chỉ quyết định **nguồn từ mới**                                                                                                                                                                                                                                                |
| `user_collection_review_pauses`                                                                               | Collection người học tạm dừng ôn                                                                                                                                                                                                                                                                                         |
| `user_review_load_prompts`                                                                                    | `lastPromptedBacklog`: lần cuối hỏi màn lựa chọn nợ ôn (đồng bộ giữa thiết bị)                                                                                                                                                                                                                                           |
| `user_meaning_progress`                                                                                       | Trạng thái FSRS từng Meaning: `learnedAt`, `lastReviewedAt`, `nextReviewAt`, `stability`, `difficulty`, `lapseCount`, `schedulerVersion`, `learnedViaTopicId` (topic lúc học lần đầu)                                                                                                                                    |
| `memory_observations`                                                                                         | Tín hiệu nhớ của từng Meaning trong từng session (nguồn của "từ yếu" và lịch sử ôn)                                                                                                                                                                                                                                      |
| `user_speaking_progress`                                                                                      | Một dòng mỗi (learner, pronunciation): trạng thái nói, chuỗi đạt trên máy, EWMA điểm Azure                                                                                                                                                                                                                               |
| `learning_sessions`                                                                                           | Plan (bất biến), `scope_snapshot`, `raw_events`, `result`, `commit_response`, trạng thái `issued/committed/expired`                                                                                                                                                                                                      |
| `speech_assessment_receipts`                                                                                  | Kết quả chấm phát âm, dùng một lần, hạn 72 h; audio không được lưu                                                                                                                                                                                                                                                       |
| `challenge_chapters`, `challenge_chapter_meanings`, `challenge_level_progress`, `challenge_runs`              | Challenge Map                                                                                                                                                                                                                                                                                                            |
| `learning_point_awards`, `user_effort_totals`, `user_effort_days`, `user_tier_unlocks`                        | Sổ LP và Tier                                                                                                                                                                                                                                                                                                            |
| `weekly_lp_scores`, `weekly_rank_stats`, `weekly_rank_snapshots`, `user_reports`, `ranking_eligibility_audit` | Ranking tuần                                                                                                                                                                                                                                                                                                             |
| `user_entitlements`, `appstore_notifications`, `playstore_notifications`, `redeem_codes`, `redeem_code_uses`  | Premium                                                                                                                                                                                                                                                                                                                  |
| `content_reports`, `content_report_events`                                                                    | Báo lỗi nội dung và lịch sử xử lý                                                                                                                                                                                                                                                                                        |
| `checkpoint_challenges`, `checkpoint_challenge_meanings`                                                      | **Legacy**: Tổng ôn cũ                                                                                                                                                                                                                                                                                                   |
| `user_meaning_overrides`                                                                                      | Bản sửa riêng của người học trên nội dung                                                                                                                                                                                                                                                                                |
| `custom_word_usage`                                                                                           | Đếm lượt gọi AI mỗi ngày                                                                                                                                                                                                                                                                                                 |

`skill_evidence` đã bị xóa (migration 0024, không backfill) cùng với hệ thống 4 kỹ năng.

### 3.3. Quy ước dễ làm hỏng

- Mọi `id` là **UUID v7 sinh trong app** (`$defaultFn(newId)`), cột DB không có default. Insert bằng SQL tay phải tự truyền `id`.
- CHECK, partial index, trigger, foreign key **không có trong `src/db/schema.ts`**; chúng nằm ở migration SQL viết tay trong `drizzle/`. `test/schema.test.ts` so catalog DB với `spec/*.sql`.
- RLS bật trên mọi bảng, không có policy: role anon/authenticated không đọc được qua PostgREST. App kết nối bằng role `postgres`.
- `learning_sessions.plan`, `meaning_publications` và `weekly_rank_snapshots` bất biến (trigger); retention chỉ được đặt `plan` về NULL.
- `db.execute(sql...)` trả timestamptz dạng text, phải đổi bằng `toDate`. JS `Date` chỉ giữ millisecond.
- Drizzle bỏ `undefined` trong `and(...)` và coi `where(undefined)` là không lọc: **không bao giờ** truyền id tùy chọn vào `update`/`delete`.
- `insert().values([])` throw: chặn mảng rỗng.

### 3.4. Quy tắc truy vấn

- **Không round trip thừa, không N+1.** Không query trong vòng lặp (kể cả `Promise.all(items.map(...))`). Đọc một lần bằng `inArray`, index bằng `Map`. Ghi bằng một `insert().values([...])` nhiều dòng hoặc một `INSERT ... ON CONFLICT` / `jsonb_to_recordset`.
- Chỉ select cột cần; không đọc `plan`, `raw_events`, `result`, `snapshot` khi không dùng.
- Màn tổng hợp là một câu SQL. Số query của một request không tăng theo dữ liệu: ESLint chặn các dạng thường gặp, `test/api.test.ts` so số query ở 1 và 20 Meaning.
- Hằng số domain ở `src/common/constants/` (key `UPPER_SNAKE_CASE`, giá trị `lower_snake_case`), không hardcode trong `src`.

## 4. API

Base `/v1`, JSON camelCase, thời gian ISO 8601 UTC. Mọi route cần `Authorization: Bearer <accessToken>` trừ `/v1/auth/*`, `/health` và hai webhook mua gói. Client **không bao giờ gửi `userId`**.

| Nhóm                             | Endpoint                                                                                                                                                                 |
| -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Auth                             | `POST /auth/signup`, `/auth/login`, `/auth/google`, `/auth/apple`, `/auth/apple/callback`, `/auth/recover`, `/auth/recover/verify`, `/auth/refresh`                      |
| Hồ sơ                            | `GET /me`, `DELETE /me`, `PUT /me/password`, `PUT /me/levels`, `PUT /me/settings`, `PUT /me/scope`, `PUT /me/profile`                                                    |
| Nợ ôn và tạm dừng                | `PUT` / `DELETE /me/new-word-override`, `POST /me/review-load/ack`, `PUT` / `DELETE /me/review-pauses/{collectionId}`                                                    |
| Placement                        | `GET /me/placement-test`, `POST /me/placement-test`                                                                                                                      |
| Catalog                          | `GET /catalog/collections`                                                                                                                                               |
| Home & tiến trình                | `GET /me/learn-home`, `GET /me/words`, `GET /me/words/stats`, `GET /words/{wordId}`                                                                                      |
| Hành trình                       | `GET /me/learning-journey`, `GET /me/learning-journey/words`                                                                                                             |
| Session                          | `POST /sessions/plan`, `POST /sessions/{id}/recording-assess`, `POST /sessions/{id}/commit`, `GET /sessions/{id}/commit-status`                                          |
| Challenge Map                    | `GET /me/challenge-map`, `POST /challenge/chapters/{c}/levels/{l}/runs`, `POST /challenge/runs/{id}/start` · `/commit` · `/quit`, `GET /challenge/runs/{id}/status`      |
| LP, Tier, Ranking                | `GET /me/tier`, `GET /me/ranking`, `GET /me/ranking/history`, `POST /me/ranking/intro-seen`, `GET /ranking/meta`, `GET /ranking/leaderboard`, `POST /ranking/reports`    |
| Premium                          | `POST /me/subscriptions/appstore`, `POST /me/subscriptions/playstore`, `POST /me/redeem`; webhook public `POST /appstore/notifications`, `POST /playstore/notifications` |
| Báo lỗi nội dung                 | `POST /me/content-reports`                                                                                                                                               |
| Custom word                      | `POST /custom-words/lookup`, `POST /custom-words`, `GET /custom-words`, `PUT` / `DELETE /custom-words/{meaningId}/override`, `DELETE /custom-words/{meaningId}`          |
| Legacy                           | `GET /me/checkpoint-challenges`, `GET /me/journey` (deprecated, §15)                                                                                                     |
| Admin (`/admin`, không có `/v1`) | Xem §19                                                                                                                                                                  |

### Lỗi

Mọi lỗi có dạng `{code, message, retryable, requestId}`, một số có thêm `details`; log mang `requestId`. Bảng đầy đủ: `src/common/constants/errors.ts`; cách client xử lý: `FRONTEND_FLOW.md` §9 và các mục riêng.

| HTTP | code                                                                                                                                                                                                                                                                                                                                                                                                                  |
| ---- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 400  | `VALIDATION_FAILED`, `RESET_CODE_INVALID`                                                                                                                                                                                                                                                                                                                                                                             |
| 401  | `UNAUTHORIZED`                                                                                                                                                                                                                                                                                                                                                                                                        |
| 403  | `FORBIDDEN`, `SESSION_NOT_OWNED`, `WRONG_PASSWORD`, `CHALLENGE_LEVEL_LOCKED`, `RANKING_DISABLED`, `FREE_TOPIC_LIMIT`, `FREE_COLLECTION_LOCKED`, `PREMIUM_REQUIRED`                                                                                                                                                                                                                                                    |
| 404  | `NOT_FOUND`, `CHALLENGE_RUN_NOT_FOUND`, `REPORT_CONTEXT_UNAVAILABLE`                                                                                                                                                                                                                                                                                                                                                  |
| 409  | `EMAIL_ALREADY_REGISTERED`, `SESSION_PAYLOAD_CONFLICT`, `SESSION_STALE`, `WORD_ALREADY_EXISTS`, `DUPLICATE_CONTENT`, `CONTENT_LOCKED`, `NEW_WORD_OVERRIDE_AUTO_MODE`, `CHALLENGE_*` (run đang mở, chưa start, commit khác body, thiếu từ, nội dung không còn), `APPSTORE_TRANSACTION_OWNED`, `PLAYSTORE_PURCHASE_OWNED`, `REDEEM_ALREADY_USED`, `REDEEM_CODE_EXISTS`, `USERNAME_TAKEN`, `REPORT_IDEMPOTENCY_CONFLICT` |
| 410  | `SESSION_EXPIRED`, `CHALLENGE_RUN_EXPIRED`                                                                                                                                                                                                                                                                                                                                                                            |
| 413  | `PAYLOAD_TOO_LARGE`                                                                                                                                                                                                                                                                                                                                                                                                   |
| 422  | `INVALID_SUBMISSION`, `TASK_DATA_INVALID`, `PUBLICATION_INVALID`, `CONTENT_UNAVAILABLE`, `CUSTOM_WORD_INVALID`, `CUSTOM_WORD_UNAVAILABLE`, `CHALLENGE_INVALID_EVENTS`, `REVIEW_PAUSE_ACTIVE_COLLECTION`, `APPSTORE_TRANSACTION_INVALID`, `PLAYSTORE_PURCHASE_INVALID`, `REDEEM_INVALID/EXPIRED/EXHAUSTED`, `USERNAME_INVALID`, `USERNAME_NOT_ALLOWED`, `AVATAR_INVALID`, `REPORT_TARGET_OVERRIDDEN`                   |
| 429  | `CUSTOM_WORD_LIMIT_REACHED`, `USERNAME_CHANGE_TOO_SOON`, `REPORT_LIMIT_REACHED`                                                                                                                                                                                                                                                                                                                                       |
| 503  | `AUTH_`, `SPEECH_`, `LEXICAL_`, `TTS_PROVIDER_UNAVAILABLE`, `PLAYSTORE_UNAVAILABLE` (retryable)                                                                                                                                                                                                                                                                                                                       |
| 500  | `INTERNAL_ERROR` (retryable)                                                                                                                                                                                                                                                                                                                                                                                          |

## 5. Auth và tài khoản

- `/auth/*` proxy Supabase Auth bằng `SUPABASE_ANON_KEY`. Email được trim và lowercase.
- Mật khẩu 8–72 ký tự; mật khẩu mới (signup, recover/verify, đổi mật khẩu) cần ít nhất một chữ cái và một chữ số.
- Google/Apple: client gửi ID token và nonce gốc; Supabase phải bật provider tương ứng.
- **Apple trên Android:** web flow; Apple post form về `/auth/apple/callback`, backend chỉ chuyển `id_token`, `state` về app (`303` tới intent của `APPLE_ANDROID_PACKAGE`), app gọi tiếp `/auth/apple` như iOS.
- Quên mật khẩu: `recover` luôn trả `200`; email chứa mã (template "Reset Password" phải có `{{ .Token }}`); `recover/verify` đúng mã thì đặt mật khẩu mới và trả session, sai thì `400 RESET_CODE_INVALID`.
- Refresh token dùng một lần, mỗi lần trả cặp mới.
- **Xóa tài khoản** (`DELETE /me`) là tất cả hoặc không: xóa dữ liệu học, LP, gói Premium (nên restore trên tài khoản mới vẫn được), báo cáo nội dung, từ tự thêm, nghĩa riêng, bản sửa riêng, user Supabase. Nội dung đã thuộc kho chung (từ, phát âm, audio, nghĩa đã duyệt) được giữ và bỏ liên kết. Token cũ sau đó nhận `401` và không tạo lại user.

## 6. Session: plan → làm bài → commit

Nguyên tắc: **client chấm ngay để phản hồi, backend chấm lại toàn bộ từ events khi commit.** Kết quả học chỉ tồn tại khi commit thành công.

### 6.1. Plan (`session-planner`)

`POST /sessions/plan` với `mode`, `capabilities {audioPlayback, microphone}`, và các tham số tùy chọn: `challengeId` (checkpoint), `filter` (random), `reviewOnly` và `knownCheck` (daily; gửi với mode khác là 400). `skill`/`skills` vẫn được nhận một bản phát hành nhưng bị bỏ qua. Mỗi lần gọi tạo một session mới, TTL 72 h; plan được đóng băng (gồm cả `maxRetries` của từng task).

| Mode                   | Chọn gì                                                                                                                                                                                                                                                                                                                                             |
| ---------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `daily`                | **Ôn** tối đa `dueCap` Meaning đến hạn, retrievability thấp nhất trước, mỗi từ **đúng một bài kiểm tra nghĩa** (chọn dạng theo `POLICY.review.classPickWeight`). Lấy **mọi nghĩa đã học**, trừ nghĩa chỉ thuộc Collection đang tạm dừng; không lọc theo scope. Sau đó **học mới**: từ mới rồi mở rộng (xem dưới). `reviewOnly` thì không có học mới |
| `random_practice`      | Practice tổng hợp, tối đa 10 Meaning đã học. `filter`: `{collectionId}`, `{topicIds}` hoặc `{customOnly}`. Không có filter thì bỏ Collection tạm dừng; lọc đúng Collection đang tạm dừng vẫn lấy được từ của nó. Không còn chọn theo kỹ năng                                                                                                        |
| `weak_words_practice`  | Nghĩa đang yếu (`weak-scope.sql.ts`): trong 30 ngày có ≥ 3 lần thử ngoài session học, có lần yếu, và **lần gần nhất** vẫn yếu. Tỉ lệ yếu cao trước, rồi lâu chưa ôn. Tối đa 10 từ. Đúng một lần là ra khỏi danh sách                                                                                                                                |
| `speaking_practice`    | Một `recording` kèm `meaningCue` cho mỗi cách đọc (lemma + IPA) của các nghĩa đã học có phát âm `en-US`, tối đa 10. Thứ tự: trượt lần trước → chưa thử → đang luyện → fluent. Không đổi lịch ôn. `microphone=false` trả plan rỗng                                                                                                                   |
| `checkpoint_challenge` | **Deprecated** (§15): ôn lại một challenge cũ còn `available`, chỉ dạng tự nhớ lại                                                                                                                                                                                                                                                                  |

- **`dueCap`** = `reviewsPerSession` nếu người học đã chọn (1–50), không thì `max(dailyNewWordGoal, 5)`. Ở chế độ Tự động, thời lượng quyết định và `reviewsPerSession` chỉ là giới hạn trên.
- **Hai loại item học mới** (`newItemKind` trên learn step, card và các task của nó):
  - **Từ mới** (`new_word`): nghĩa đầu tiên của một Word chưa biết, chọn theo tier `core` → `common` → `peripheral`, rồi lộ trình riêng, độ hợp CEFR, `curated_rank`. Từ tự thêm luôn đi trước từ của scope.
  - **Mở rộng** (`expansion`): một nghĩa chưa học của Word đã biết, tối đa `maxExpansionsPerSession` (3) mỗi buổi, thêm ngoài goal. Nghĩa user chọn "Học nghĩa này" (thêm vào lộ trình riêng) luôn đi trước, kể cả khi toggle tắt. Ngoài ra, khi `expandKnownWords` bật, chỉ Word **đã chín** (mọi nghĩa đã học có stability ≥ 7 ngày) mới được mở rộng, `core` trước `common`; `peripheral` chỉ khi nằm trong topic đang học hoặc lộ trình riêng. Card mở rộng có `knownMeanings` (các nghĩa đã biết của từ đó).
  - Mỗi buổi tối đa một nghĩa mới cho một Word, tính cả hai loại. Scope hết từ mới vẫn có mở rộng.
- **Số từ mới mỗi buổi:**
  - Tự chọn: đúng `dailyNewWordGoal`, trừ khi bị giảm tạm thời (override), Tự cân bằng (nếu bật: `max(min(goal, 2), round(goal × 10 / B))` khi B > 10), hết scope hoặc free limit. App không bao giờ tự giảm từ mới nếu người học không chọn.
  - Tự động: theo ngân sách thời gian (§10.2).
  - Sau đó bị giới hạn bởi số Word chưa biết còn trong scope + trong lộ trình riêng, và bởi lượt free còn lại (§12).
- **Thứ tự học mới:** nhóm tối đa 3 Meaning (`introBatchSize`); các learn card của nhóm, rồi các vòng xen kẽ: select gloss → select reverse gloss → recall (typing hoặc fly reorder 50/50; fly reorder chỉ cho từ ≤ 8 grapheme) → **recording (chỉ khi bật `dailySpeaking` và có mic)** → select gloss. Từ mới trước, mở rộng sau.
- **`dailySpeaking`** (mặc định tắt): bật thì từ mới có vòng recording, và tối đa `dailySpeakingCap` (5) từ ôn có thêm một recording đặt sau bài nghĩa của từ đó. Tắt thì Daily không có recording.
- **`capabilities`:** `audioPlayback=false` thì không có prompt audio. `microphone=false` thì Daily không phát hành recording; Random/Weak vẫn có thể có, client gửi `unavailable`.
- **Plan rỗng:** `{sessionId: null, steps: []}`, không tạo session row.
- **Response daily** có thêm:
  - `newWords {requested, issued, expansions, withheldReason}`, kể cả khi plan rỗng. `withheldReason` là null khi đủ; giá trị khác: `review_only`, `user_override`, `auto_balanced`, `scope_limited`, `scope_exhausted`, `free_limit` (`checkpoint_gate` còn trong enum nhưng không bao giờ trả). **Client chỉ tự plan tiếp khi lý do là null.**
  - `reviewWords [{wordId, meaningId, lemma, sourceTopic}]`. Step ôn có `sourceTopic {id, name}`: topic trong scope, rồi `learnedViaTopicId`, rồi membership curated đầu tiên; từ tự thêm có nhãn "Từ của bạn".
  - Daily toàn ôn mà `withheldReason` null được đánh dấu `scope_snapshot.chainsToNewWords` để Journey gộp hai nửa thành một buổi (§16).
- **`knownCheck`** (opt-in phía backend; app iOS luôn gửi): trước mỗi learn card có một task typing `known_check`; learn step kèm `knownCheckTaskId` và `skippableTaskIds`.
- Audio thiếu URL thì ứng viên audio bị loại, dùng text. URL của task nghe "mù" không được chứa từ đích. Đáp án nhiễu không bao giờ là nghĩa khác của cùng Word hay của từ đồng tự (homograph).

### 6.2. Template: generated và curated

| Template       | Variant                                             | Nguồn                                                                    |
| -------------- | --------------------------------------------------- | ------------------------------------------------------------------------ |
| `select`       | `gloss`, `reverse_gloss`                            | Generated                                                                |
| `select`       | `meaning_clash`, `phonetic_choice`, `stress_choice` | Curated                                                                  |
| `typing`       | `meaning_recall`, `transcription`                   | Generated (có thể curated)                                               |
| `fly_reorder`  | `spelling_recall`                                   | Generated (có thể curated)                                               |
| `match`        | `meaning_pairs` (`word_pairs` nếu curated)          | Generated; chỉ ở random/weak, không bao giờ ghép hai nghĩa của cùng Word |
| `recording`    | `scripted_pronunciation`                            | Generated; có `ipa` cần đọc theo, và `meaningCue` khi là từ đã học       |
| `cloze_select` | `single_blank`, `context_meaning`                   | Curated                                                                  |
| `surgery`      | `fix_spelling`                                      | Curated                                                                  |

Schema chưa có dữ liệu âm tiết hay từ dễ nhầm, nên các template curated chỉ xuất hiện khi editor đã soạn `practice_items`. Đáp án nhiễu lấy từ pool 200 Meaning đã chia sẻ (không dùng nội dung AI chưa duyệt).

### 6.3. Chấm (`practice-evaluator`)

- Phát lại events theo `seq` (tăng ngặt). Fly reorder dựng lại dãy tile từ tap/remove/move; `submit.tileIds` phải khớp dãy đó. Event có thể kèm `elapsedMs` (không giảm, tối đa 30 phút), dùng để chấm mức Easy.
- Chuẩn hóa text: NFC, trim, gộp khoảng trắng, lowercase; giữ dấu. Surgery: áp các edit theo chỉ số grapheme rồi so như typing.
- Recording: receipt Azure (đạt khi `accuracyScore ≥ 80`) hoặc transcript on-device (`transcribed`) của lần đọc cuối, so khớp sau khi bỏ dấu, dấu câu, lowercase; transcript rỗng là `invalid`.
- Kết quả task: `correct`, `corrected_after_retry`, `revealed`, `incorrect`.
- Số lần thử: 1 + `maxRetries` (select / cloze / match: 1; typing / fly reorder / surgery / recording: 2). Match tính theo từng item bên trái; recording tính mọi lần assess, kể cả `invalid`.

### 6.4. Commit (`session-commit`)

Tất cả hoặc không, trong một transaction:

- Kiểm tra quyền sở hữu, hạn (72 h), trạng thái.
- Kiểm tra đầy đủ: mọi task có đúng một kết quả (trừ known check, vốn tùy chọn, và các task trong `skippableTaskIds` của từ đã qua known check hoặc nằm trong `knownLearnSteps`), mọi learn step có trong `learnStepsCompleted` (trừ từ đã biết), task first recall có ít nhất một submit, `deliveryMode` đúng loại prompt, giới hạn 200 event/task và 500 task/commit. Sai một chỗ là `422 INVALID_SUBMISSION` cho cả commit.
- Chấm lại mọi task.
- Ghi `memory_observations`, cập nhật `user_meaning_progress` bằng FSRS (§7), cập nhật `user_speaking_progress` (§8).
- Ghi LP vào sổ, cập nhật tổng nỗ lực, Tier và điểm tuần (§13).
- Session `checkpoint_challenge` đánh dấu challenge cũ là đã xong. Commit **không còn** đếm slot Journey hay mở challenge mới.
- Dựng `summary` cho màn kết quả (§9), lưu `raw_events`, `result`, đánh dấu committed.

- **Idempotent:** commit lại cùng body (so sau khi chuẩn hóa JSON) trả đúng response cũ, không cộng thêm LP; body khác → `409 SESSION_PAYLOAD_CONFLICT`. `commit-status` cho biết `issued | committed | expired` kèm response đã lưu.
- Một Meaning mới đã được học ở session khác → `409 SESSION_STALE`.
- **`scopeEvents {completedTopicIds, scopeExhausted, collectionCompleted}`:** tính trong cùng câu ghi commit, từ snapshot trước khi ghi, và lưu trong `commit_response`, nên retry trả đúng sự kiện cũ.
- **Sau khi ghi:** nếu B ≤ 10 thì kết thúc override `until_backlog_clear` và xóa `lastPromptedBacklog`.
- **Known check / "Tôi biết nghĩa này":** check sai thì không tạo tín hiệu nhớ. Check qua (đúng ngay, không gợi ý) hoặc learn step nằm trong `knownLearnSteps` thì từ được học với stability đầu 7 ngày (`knownInitialDays`), không được LP. Làm sai một task match có từ đó trong cùng session thì tính như học bình thường.
- Ghi `learnedViaTopicId` cho nghĩa học lần đầu.

## 7. Trí nhớ và lịch ôn (`memory-srs`)

Scheduler hiện là **FSRS-6** (`SCHEDULER_VERSION = fsrs6-weighted-v1`), thay cho công thức thử nghiệm `srs-trial-v0.5`. Kế hoạch: `vocab-backend/docs/FSRS_PLAN.md`; quyết định: DECISIONS "FSRS and weighted evidence".

### 7.1. Tín hiệu nhớ

Mỗi Meaning có tối đa một quan sát mỗi session, lấy tín hiệu nặng nhất (recall xếp trên recognition).

| Tín hiệu              | Khi nào                                                         |
| --------------------- | --------------------------------------------------------------- |
| `unaided_recall`      | Task recall đúng ngay lần đầu, không gợi ý                      |
| `assisted_recall`     | Recall đúng nhờ gợi ý, hoặc đúng ở lần thử thứ 2 không gợi ý    |
| `failed_recall`       | Mọi trường hợp recall khác                                      |
| `recognition_success` | Task nhận diện (select, cloze, match) đúng lần đầu, không gợi ý |
| `failed_recognition`  | Nhận diện có gợi ý, thử lại hoặc reveal                         |

`surgery` và `recording` không tạo tín hiệu nhớ. Recording nhắm vào phát âm, không vào Meaning (§8).

### 7.2. Trọng số bằng chứng và điểm FSRS

- Một câu đúng sạch được tính theo lớp (`POLICY.memoryEvidence`): `recall_produce` (typing) 1.0, `recall_assembled` (fly reorder) 0.7, `recognize_context` (cloze) 0.4, `recognize` (select, match) 0.3. Ít lựa chọn hơn 4 thì giảm; prompt là audio của từ đích ×1.2 nhưng không vượt lớp kế trên. Nhiều câu trong một session gộp thành 1 − Π(1 − w).
- **Điểm:** có câu sai → Again (lapse +1). Có gợi ý, thử lại, bị primed, hoặc chọn sai trước khi tự nhớ đúng → Hard. Còn lại → Good, mức tăng stability nhân theo trọng số gộp. Recall sạch và nhanh (dưới `baseMs + perUnitMs × độ dài`, cần `elapsedMs`) → Easy. Trọng số 0 (chỉ có task không thuộc lớp nào) thì lịch giữ nguyên.
- **Priming:** recall bị primed khi đáp án nằm ngay ở step trước (`POLICY.priming.windowTasks` = 1).

### 7.3. Lịch ôn

- Một `applyReview` cho **mọi mode**: ôn sớm được cộng rất ít vì retrievability còn cao, nên Random / Weak / Checkpoint không còn luật riêng. Match Madness không chạm FSRS.
- `desiredRetention` 0.9; lần ôn tới kẹp trong [12 h, 90 ngày].
- Lần học đầu: stability khởi tạo theo điểm của session học (thành công yếu nằm giữa Hard và điểm của nó). Từ qua "Tôi biết nghĩa này": stability 7 ngày.
- Trọng số FSRS là mặc định của open-spaced-repetition (`POLICY.fsrs.w`). Các số trên đều là giá trị thử nghiệm.

## 8. Nói: chấm phát âm và tiến độ nói (`speech`, `speaking`)

Hệ thống 4 kỹ năng (Reading / Writing / Listening / Speaking, trạng thái verified, issue) **đã bị bỏ** (DECISIONS "Skill system removed"). Spelling và listening không còn được đo riêng; FSRS đã chấm trí nhớ. Chỉ còn tiến độ nói.

### 8.1. `POST /sessions/{id}/recording-assess`

Multipart `taskId`, `audio` (≤ 2 MB, khuyến nghị WAV PCM 16 kHz mono), gửi cho Azure Pronunciation Assessment, trả `{assessmentReceiptId, validity, passed, accuracyScore, band, syllables}`. `band` theo `POLICY.speech.bandFloors` (≥ 90 excellent, ≥ 80 good, ≥ 60 fair, còn lại poor); `syllables` để tô màu từng âm tiết, chỉ hiển thị, không lưu. Receipt thuộc đúng task, hạn 72 h, dùng một lần. `invalid` (im lặng, nhiễu) không phải fail. Audio không được lưu. User free nhận `403 PREMIUM_REQUIRED` trước khi gọi Azure (§12). Lỗi provider → `503 SPEECH_PROVIDER_UNAVAILABLE`, client có thể gửi `unavailable`.

### 8.2. Nói không bao giờ đổi tiến độ học

Recording hiện chữ rồi bảo đọc, nên không phải bài nhớ lại: không tạo quan sát trí nhớ, không đổi FSRS, không có LP, không ảnh hưởng nhóm kết quả `review` / `newWords`. Recording của từ đã học có `meaningCue` để thử nói từ nghĩa trước (không chấm), rồi mới chấm phần đọc to.

### 8.3. Tiến độ nói (`user_speaking_progress`)

- Một dòng mỗi (learner, pronunciation); không có dòng là `not_tried`, trạng thái lưu là `practicing` / `fluent`. Mọi mode có recording đều cập nhật, ở commit.
- Mỗi session cho một kết quả mỗi **cách đọc** (lemma + IPA): recording đầu tiên theo thứ tự plan, bỏ recording của từ mới (vừa nghe mẫu trên card) và lượt `invalid` / `unavailable`. Các nghĩa cùng cách đọc dùng chung kết quả.
- **Trên máy:** đạt chỉ khi lần nói đầu đạt; `fluent` sau `deviceFluentStreak` (2) buổi đạt liên tiếp, một lần trượt là tụt.
- **Azure:** lấy receipt hợp lệ đầu tiên; EWMA (α 0.4); `fluent` khi trung bình ≥ 85 qua ít nhất 2 buổi, về `practicing` khi dưới 75.
- Số liệu ở `POLICY.speaking`, là giá trị thử nghiệm. Word detail trả `speaking {status, lastScore, bestScore, lastAssessedAt}`; `words/stats` trả `fluentWords`.

## 9. Thống kê màn kết quả

Contract: `FRONTEND_FLOW.md` §15. Mọi nhóm do server suy ra từ đúng quyết định FSRS / tiến độ nói của commit; client không chia lại. Mọi khối mới đều tùy chọn khi decode.

| Mode                            | Khối trong `summary`                                                                                                                                                              |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Daily (gồm `reviewOnly`)        | `review {total, groups: solid / shaky / relearn}`, `newWords {total, expansions, groups: smooth / retried / revealed / known}` (`known` nằm ngoài `total`; item có `newItemKind`) |
| Random, Weak                    | `practice {total, excluded, groups: clean / helped / missed}`, `needPractice {before, after}`, `countedAsReview`                                                                  |
| Mọi mode có recording được chấm | `speaking {total, passed, groups: passed / notPassed, becameFluent, slipped}`; ở `speaking_practice` chỉ có khối này                                                              |

- Item có `lemma` và `gloss` đọc lúc commit theo `explanationLocale` hiện tại (áp bản sửa riêng). Item ở nhóm yếu có `cause` (+ `struggledAt`) giải thích vì sao.
- `skillChanges` luôn null trong một bản phát hành rồi bỏ. Bốn số cũ (`newWordGoalSlots`, `knownMeanings`, `reviewedMeanings`, `practiceTasks`) giữ thêm một release.
- Checkpoint có thêm `summary.checkpoint {reviewedCount, unaidedRecalledCount, needsReviewCount}`.
- Commit còn trả `lp`, `tier`, `ranking` (§13) và `scopeEvents` (§6.4).
- `learning_sessions.result.summary` giữ vài số nguyên để so sánh sau khi `raw_events` bị xóa; chưa có API đọc.

## 10. Hết từ mới, nợ ôn và chế độ Tự động (`review-load`)

Theo spec "Scope Completion & Review Load" v1.0 và `docs/word-and-meaning.md`; contract `FRONTEND_FLOW.md` §13.

### 10.1. Scope và nợ ôn

- **Một nguồn cho R, C, B:** R (nghĩa chưa học trong scope), C (nghĩa tự thêm chưa học), B (nợ ôn) chỉ lấy từ `review-scope.sql.ts`, dùng chung cho planner, learn-home, commit, journey cũ và challenge map. File này cũng tính các số theo Word: `remainingNewWords`, `pendingCustomWords`, `remainingExpansions`.
- **`GET /me/learn-home`** ngoài `dueCount`, `learnedTotal` và các trường `checkpoint*` legacy, có:
  - `scope {status: ok|low|exhausted, remainingNewMeanings, pendingCustomMeanings, remainingNewWords, pendingCustomWords, remainingExpansions, sessionsLeftEstimate, topics[]}`;
  - `reviewLoad {backlog, dueCap, effectiveNewPerSession, newWordReason, override, autoBalance, promptChoice}`;
  - `sessionSize {mode: auto|fixed, sessionMinutes, estimatedMinutes}`;
  - `freeAllowance {used, max, remaining}` (null khi không bị giới hạn).

  `dueCount` bằng `backlog`, và cả hai chỉ đếm nghĩa thuộc diện ôn. `exhausted` khi R = 0; `low` và `sessionsLeftEstimate` tính theo `remainingNewWords`.

- **`promptChoice`:** bật khi B ≥ 20 lần đầu, hiện lại khi B ≥ 2 × lần trước. Khi B ≤ 10 thì đặt lại. Mọi lối ra khỏi màn lựa chọn gọi `POST /me/review-load/ack`.
- **Giảm tạm thời** (`PUT/DELETE /me/new-word-override`): `until_date` (mặc định hết Chủ Nhật theo `timeZone`) hoặc `until_backlog_clear`. **Tạm dừng ôn** theo collection (`PUT/DELETE /me/review-pauses/{id}`); không tạm dừng được active collection, từ tự thêm không bao giờ bị tạm dừng.
- **`GET /catalog/collections`:** `learnedMeanings` và `totalMeanings` cho mỗi Collection và Topic. "Đã học xong" được tính động, không lưu.
- Mọi ngưỡng ở `POLICY.reviewLoad` (`scope-review-trial-v1`), là giá trị thử nghiệm chờ mô phỏng.

### 10.2. Chế độ Tự động (`session-budget.ts`)

- `sessionMinutes` (5 · 10 · 15) quy ra số item bằng thời gian ước tính mỗi loại bài (`POLICY.sessionBudget.secondsPerStep`: thẻ học 20 s, select 6, cloze 9, typing 14, fly reorder 11, recording 12; còn là ước đoán chưa đo).
- Thứ tự: ôn đến hạn trước, tối đa 60% thời lượng khi còn nội dung mới; từ mới ít nhất 2; mở rộng tối đa 3 (khi toggle bật); phần còn lại cho thêm từ mới (tối đa 20). Hết nội dung mới thì ôn lấy cả buổi.
- Override, Tự cân bằng và Review Load Choice chỉ áp dụng ở Tự chọn: ở Tự động `override` luôn null, `promptChoice` luôn false, `PUT new-word-override` trả `409 NEW_WORD_OVERRIDE_AUTO_MODE`.
- User mới (và user cũ) bắt đầu ở Tự chọn với goal 5 để app cũ vẫn đọc được số; onboarding mới gửi `sessionMinutes`.

## 11. Từ, nghĩa và độ thành thạo

Chi tiết: `docs/word-and-meaning.md`. Số liệu ở `POLICY.wordProgress`, là giá trị thử nghiệm.

- **Đã biết:** Word có ít nhất một nghĩa đã học.
- **Đã chín:** mọi nghĩa đã học có stability ≥ `senseUnlockStabilityDays` (7). Chỉ từ chín mới tự động được mở rộng.
- **Thành thạo:** mọi nghĩa trong mẫu số đã học và có stability ≥ `masteryStabilityDays` (21). Mẫu số là các nghĩa `core` / `common` người học thấy được; `peripheral` không bao giờ tính, nên học thêm nghĩa hiếm không làm mất thành thạo. Thành thạo có thể mất khi quên.
- Free limit, journey và kết quả session đếm theo Word; R vẫn là định nghĩa "còn nội dung" theo Meaning.

## 12. Premium và giới hạn free (`entitlement`)

Contract: `FRONTEND_FLOW.md` §16. Server quyết định ai là Premium; client chỉ đọc `GET /me` → `plan` và `features`.

- **Cờ `FREEMIUM_ENABLED`:** tắt thì `plan.limits` null cho mọi người, không giới hạn gì, `recording-assess` mở cho tất cả. Mặc định trong code (`app-config.ts`) là **bật**; `.env.example` đặt `false`.
- **Premium** = có `user_entitlements` `active` hoặc `grace` còn hạn, từ App Store, Google Play hoặc redeem code.
- **Giới hạn free:**
  - Scope: giữ collection chọn đầu tiên (`403 FREE_COLLECTION_LOCKED`), tối đa `FREE_MAX_TOPICS` topic (`403 FREE_TOPIC_LIMIT`). Scope lưu lúc còn Premium được giữ khi hết hạn.
  - Từ mới: tối đa `FREE_MAX_NEW_WORDS` **Word** có tiến trình (gồm custom word và "Tôi biết nghĩa này"). Daily chỉ cắt phần từ mới; mở rộng (kể cả "Học nghĩa này") không tốn lượt. `withheldReason = free_limit` chỉ khi free thật sự giữ lại từ mới. Ôn tập không bị giới hạn.
  - Phát âm: `recording-assess` trả `403 PREMIUM_REQUIRED`; app chấm trên máy hoặc gửi `unavailable`.
  - Mặc định trong code: 5 topic, 90 từ.
- **App Store:** `POST /me/subscriptions/appstore {signedTransaction}`; JWS kiểm tại chỗ (chuỗi x5c tới Apple Root CA G3 theo fingerprint, chữ ký ES256). Gói thuộc tài khoản đầu tiên đồng bộ nó (`409 APPSTORE_TRANSACTION_OWNED` cho tài khoản khác). Notification V2 ở `POST /appstore/notifications`, lưu một lần theo `notificationUUID`. Sandbox được chấp nhận ở production.
- **Google Play:** `POST /me/subscriptions/playstore {purchaseToken, productId}`; server hỏi Play Developer API, không acknowledge (app acknowledge sau khi server trả 200). RTDN ở `POST /playstore/notifications`, xác thực OIDC token của Pub/Sub.
- **Redeem code:** `POST /me/redeem` khi `REDEEM_ENABLED` (tắt thì 404). Mỗi code cộng `durationDays`, một lần mỗi tài khoản, `maxUses` tổng. Admin tạo ở `/admin/redeem-codes`; `pnpm db:seed:redeem` sinh code 1 năm.
- **Quảng cáo:** `features.adEverySessions` (`AD_EVERY_SESSIONS`, 0 khi freemium tắt). App tự đếm session trên máy; server chỉ chỉnh tần suất.

## 13. LP, Tier và bảng xếp hạng (`learning-points`, `ranking`)

Theo "Syll — Ranking & Tier" v1.2; contract `FRONTEND_FLOW.md` §14. Mọi số ở `POLICY.lp`, `POLICY.tier`, `POLICY.ranking`, là giá trị thử nghiệm, **chưa có số nào được duyệt cho launch**.

- **LP** chỉ backend tính, từ commit session: `new_meaning_completed` +5 (chỉ Daily, mỗi Meaning một lần trọn đời), `due_review_completed` +4 (cách lần trước ≥ 20 h, tối đa 3 lần / 7 ngày), `extra_practice_completed` +1 (Random / Weak / Checkpoint, tối đa 10 LP/ngày). Known check, Match Madness và `speaking_practice` không có LP. Chỉ cần đã thật sự trả lời; reveal hoặc `unavailable` không tính.
- **Ngày học hợp lệ:** tổng LP trong ngày UTC ≥ 5.
- **Tier** (`tier_lifetime_lp_v2`): 7 mốc chỉ theo LP trọn đời (40 → 20 000), không bao giờ giảm; ngày học vẫn đếm nhưng không chặn. Job hằng ngày và lúc khởi động nâng Tier khi ngưỡng bị hạ.
- **Ranking:** LP trong tuần ISO, reset Thứ Hai 00:00 UTC; người học phải tự bật `leaderboardVisible`. Hạng chính xác trong top 1 000, ngoài đó ước lượng "top N%" từ histogram 5 phút, nửa dưới là `unranked`. Tuần được chốt thành snapshot bất biến.
- **Cờ `RANKING_ENABLED`** (mặc định tắt): đóng leaderboard và báo cáo (`403 RANKING_DISABLED`); LP, Tier, hồ sơ, lịch sử vẫn chạy.
- Hồ sơ: username (tự sinh, đổi lần đầu ngay, sau đó 30 ngày một lần), avatar. Báo cáo người dùng: tối đa 10 / ngày UTC.
- Reconcile hằng ngày chỉ đọc và log chênh lệch giữa tổng và sổ, không tự sửa.

## 14. Challenge Map: Match Madness (`challenge`)

Contract: `FRONTEND_FLOW.md` §12; số liệu `POLICY.challenge` (`match-madness-trial-v1`). Ghi chú phía iOS: `04_CHALLENGE_IOS_NOTES.md`.

- Màn chơi tùy chọn, tách hẳn khỏi Daily: chỉ dùng từ đã học, không chặn từ mới, **không đổi FSRS, không tính tiến độ nói, không có LP**.
- **Chapter** = 12 nghĩa core + tối đa 3 nghĩa ôn từ chapter trước, 3 level. Nội dung chapter được đóng băng khi bắt đầu run đầu tiên, theo `explanationLocale` lúc đó. Chỉ level sớm nhất chưa qua là mở; sao và điểm cao nhất chỉ tăng.
- **Run:** issue (15 phút để start) → start (đồng hồ 90 s bắt đầu sau response) → commit (15 phút, idempotent) hoặc quit. Mỗi user một run mở.
- **Server chấm lại** bằng đúng luật bàn chơi (`domain/match-madness.ts`): lấp chỗ trống, thứ tự cột SHA-256 theo `boardSeed`, điểm. Client lệch luật → `422 CHALLENGE_INVALID_EVENTS`. Sao và điểm chính thức chỉ từ server.
- Từ bị gỡ thì run sau thay bằng từ đã học còn hợp lệ (`contentVersion` tăng); không đủ thì `content_unavailable`.
- Plan và events của run bị xóa sau 90 ngày; `result` được giữ.

## 15. Journey cũ và Tổng ôn (`journey`, `checkpoint`): legacy

Challenge Map đã thay Journey / Checkpoint. Những gì còn chạy:

- **Không còn tạo challenge mới.** Commit không đếm slot Journey, không mở `checkpoint_challenges`; `weeklySessionGoal` không còn đổi độ dài challenge. Không có gì chặn từ mới (`checkpoint_gate` không bao giờ được trả).
- Challenge đã mở trước đây vẫn chơi được **một lần** bằng mode `checkpoint_challenge` (chỉ dạng tự nhớ lại, LP như practice). `GET /me/checkpoint-challenges` và `GET /me/journey` vẫn trả lời nhưng **deprecated**, chờ xóa khi client cũ hết hỗ trợ.
- Các trường `checkpoint*` của learn-home là legacy: `checkpointSessionsDone` dừng ở `checkpointSessionsRequired`.
- `weeklySessionGoal` giờ là số **ngày học** mỗi tuần người học chọn, dùng cho Hành trình học tập (§16).

## 16. Hành trình học tập (`learning-history`)

Contract: `FRONTEND_FLOW.md` §17. Không liên quan `GET /me/journey` cũ. Chỉ đọc lịch sử, không ảnh hưởng plan hay commit.

- `GET /me/learning-journey?period=week|month|all`: một câu SQL đọc `user_meaning_progress.learned_at`, session đã commit và `memory_observations`. Không có bảng ledger riêng, không backfill: lịch sử đủ từ ngày đầu.
- `week` luôn là tuần hiện tại (T2–CN theo `user_settings.timeZone`): `newWords`, `newMeanings`, `activeDays` so với `weeklySessionGoal` (mục tiêu tính theo ngày học, không theo buổi), `recentWords`, `days[]`.
- `period`: số từ đầu / cuối kỳ, `newWords` (theo Word), `newMeanings` (theo Meaning), `masteredWords` (trạng thái hiện tại, không theo kỳ, vì không lưu lịch sử stability), `reviewedWords`, `studySessions` (daily tách ôn → từ mới tính một buổi), `peakDay`, `goalWeeks`, `points` (bucket ngày / tháng / quý / năm), `newWordsByTopic` (mỗi Word thuộc topic mà nghĩa đầu tiên được học qua).
- `GET /me/learning-journey/words`: phân trang từ mới của kỳ, lọc theo `topicId` (hoặc `none`), mỗi từ kèm `meaningTexts`, `meaningsLearned` / `meaningsTotal`, `mastered`.
- Ngày journey là ngày local; ngày LP là UTC. Hai thứ không hiện cạnh nhau.

## 17. Báo lỗi nội dung (`content-report`)

Luật đầy đủ: `docs/content-reports.md`; contract `FRONTEND_FLOW.md` §18.

- `POST /me/content-reports` với `clientReportId` (giữ nguyên khi retry), `source` (`learn_card`, `practice_task`, `word_detail`), `reason`, `context`, `note`. Client không gửi nội dung, Word id, revision hay locale: server tự đọc từ plan đã lưu hoặc publication đang hiệu lực, và lưu snapshot những gì người học đã thấy.
- Báo cáo **không bao giờ** đổi chấm điểm, FSRS, LP, session hay commit.
- Nghĩa người học đã tự sửa không báo được (`422 REPORT_TARGET_OVERRIDDEN`). Custom word báo qua `word_detail`. Checkpoint, Match Madness, placement không báo được.
- Trùng (cùng người, cùng nội dung + revision, cùng lý do, còn mở) không lưu thêm, trả `duplicate: true`. Tối đa 20 báo cáo mới / 24 h.
- Admin và editor duyệt ở `/admin/content-reports`: `pending → under_review → resolved | dismissed`, mở lại được; đóng cần ghi chú; mọi chuyển trạng thái ghi vào `content_report_events`. Sửa nội dung vẫn đi qua editor và publish.

## 18. Custom word và AI (`custom-words`)

**Luật không thương lượng:** những gì người học viết **chỉ ở trong kho riêng của họ** và không bao giờ đổi nội dung chung.

### Luồng

1. `POST /custom-words/lookup {text, context?}` tìm trong toàn bộ kho trước (unique theo ngôn ngữ + lemma đã chuẩn hóa + homograph key; dạng biến thể như "ran" trả về lemma "run").
   - Có → `existing` với các nghĩa: `available`, `translation_draft` (AI dịch sang `explanationLocale` để xem trước), `unavailable`.
   - Chưa có → AI tạo `lexical_drafts` (tối đa 3 sense: loại từ, IPA en-US, CEFR, **sense tier**, nghĩa, định nghĩa, 1–3 ví dụ có vị trí highlight) → `draft`.
   - Có `context` → `new_meaning_draft`: nghĩa mới **thuộc riêng** người học (`meanings.owner_user_id`).
   - Không phải từ → `invalid`.
2. `POST /custom-words {meaningId}` hoặc `{draftId, senseIndex, edits?}`. Nội dung ghi vào kho **luôn đọc từ `lexical_drafts`**, không bao giờ từ request. AI draft được publish nguyên bản, không qua editor; ElevenLabs tạo audio khi xác nhận (lỗi thì vẫn thêm, worker bù sau). `{meaningId}` cũng là đường "Học nghĩa này" cho nghĩa chưa học của từ đã biết.
3. Từ vào lộ trình riêng: một topic cá nhân dưới collection `personal` để ở `draft`, nên catalog và `setScope` bỏ qua nó. `daily` phục vụ các từ này trước.

### Ranh giới nội dung

- Bản sửa của người học chỉ nằm ở `user_meaning_overrides` (gộp theo field, gắn với locale). Không bao giờ được gửi cho AI làm nguồn dịch, không hiện cho reviewer, không được duyệt, không báo lỗi được. Word detail đánh dấu `edited`.
- Nội dung AI chưa duyệt không vào catalog và không làm đáp án nhiễu. Mọi query liệt kê nghĩa của một từ phải lọc `owner_user_id IS NULL OR = user`.
- Nghĩa riêng chỉ chia sẻ khi admin duyệt **text AI đã lưu** (`POST /admin/ai-meanings/:id/approve`).
- `origin` (`ai_generated` / `curated`) cho biết nội dung từ đâu; `editorial_state` không còn chứng minh có người duyệt.

### Hạn mức (thử nghiệm, `POLICY.customWords`)

30 lượt gọi AI mỗi ngày (UTC; tra trúng kho hoặc nháp đã lưu không tính), 500 từ trong lộ trình, 8 nghĩa mỗi từ, 3 sense mỗi nháp, text ≤ 64 ký tự, context ≤ 200 ký tự. Vượt → `429 CUSTOM_WORD_LIMIT_REACHED`.

### Worker

| Job           | Nhịp    | Việc                                                                                                                                                                  |
| ------------- | ------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `translate`   | 10 giây | Dịch một Meaning còn thiếu `explanationLocale` của ai đó (sau khi họ đổi ngôn ngữ), publish cho mọi người. Session không bao giờ gọi AI vì text đã nằm trong snapshot |
| `repairAudio` | 1 phút  | Bù một audio TTS bị lỗi lúc thêm                                                                                                                                      |

Mỗi job không chồng tick nếu provider chậm.

## 19. Admin (`/admin`)

Cần `app_metadata.role` là `editor` hoặc `admin`. `admin` chỉ có ở tài khoản `pnpm db:seed` tạo từ `SEED_ADMIN_*`; API chỉ cấp/thu `editor` và không đổi được tài khoản `admin`. `/admin/users` và các route kiểm duyệt ranking cần role `admin`. Role mới có hiệu lực khi token của user đó refresh. Trang quản trị là repo `vocab-admin-frontend` (gọi qua `CORS_ORIGINS`).

| Nhóm                  | Route chính                                                                                                                                                                                               |
| --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Từ và nghĩa           | `GET/POST /admin/words`, `PATCH/DELETE /admin/words/:id`, word types, pronunciations (theo Meaning), meanings (nhận/trả `senseTier`, không nhận `popularity`), examples, `PUT/DELETE .../locales/:locale` |
| Vòng đời              | `POST /admin/meanings/:id/publish`, `/recall`, `GET /admin/meanings/:id/publications`                                                                                                                     |
| Practice item curated | `POST /admin/practice-items`, `PATCH/DELETE` (chỉ khi draft), `/publish`, `/retire`                                                                                                                       |
| Catalog               | `/admin/collections` (`color`), `/admin/topics` (`color`, `iosIcon`), `/admin/topics/:id/meanings` (thêm, xóa, sắp thứ tự)                                                                                |
| Audio                 | `GET /admin/audio/status`, `/missing`, `/stale-publications`; `POST /admin/audio/generate` (TTS hàng loạt, gọi lại tới khi `remaining = 0`), `/stale-publications/refresh`, `/upload`                     |
| Nội dung AI           | `GET /admin/ai-meanings`, `POST /admin/ai-meanings/:id/approve`                                                                                                                                           |
| Báo lỗi nội dung      | `GET /admin/content-reports`, `GET /:id`, `POST /:id/status`                                                                                                                                              |
| Redeem code           | `GET/POST /admin/redeem-codes`, `POST /:code/disable`                                                                                                                                                     |
| Ranking               | `GET /admin/ranking/reports`, `POST .../:id/resolve`, `POST /admin/users/:id/username/reset`, `PUT /admin/users/:id/ranking-eligibility` (id là `app_user`)                                               |
| Người dùng            | `GET /admin/users`, `PUT /admin/users/:id/role`                                                                                                                                                           |
| Meta                  | `GET /admin/meta`                                                                                                                                                                                         |

Quy tắc: chỉ xóa được nội dung chưa từng publish (đã publish thì `recall` / `retire`; còn tham chiếu → `409 CONTENT_LOCKED`). `lemma` và `homographKey` bị khóa khi đã có nghĩa publish hoặc có người sở hữu. Publish practice item chạy cùng kiểm tra planner dùng lúc phát hành. Nghĩa riêng chỉ có thể duyệt hoặc recall, không sửa. `collection personal` và topic cá nhân vô hình với các route này.

## 20. Placement test (`placement`)

`GET /me/placement-test` trả tối đa 3 câu `select/gloss` mỗi level A1–C2, dễ trước khó sau, lấy từ nội dung curated của kho chung. Option id là `wordId` (UUID), nên chấm không cần lưu đáp án; không lưu đề hay lịch sử. `POST` chấm: một level đạt khi đúng ≥ 60%; kết quả là level cao nhất mà nó và mọi level dưới đều đạt (không đạt gì → A1), lưu luôn vào hồ sơ. Không tạo tiến trình học hay tiến độ nói. Level chỉ sắp thứ tự từ mới, không loại từ nào.

## 21. Vận hành

### 21.1. Chạy local

```sh
pnpm install
cp .env.example .env      # điền giá trị Supabase
pnpm db:migrate           # cần DIRECT_URL
pnpm db:seed              # tài khoản admin + nội dung demo (4 collection, 13 topic, 120 từ, 218 curated item, chỉ text) + 3 user demo
pnpm start:dev
```

Seed phải chạy qua build Nest (`tsx`/esbuild không phát decorator metadata). Mọi seed đều idempotent.

| Lệnh                                  | Việc                                                                              |
| ------------------------------------- | --------------------------------------------------------------------------------- |
| `pnpm test`                           | Unit + REST integration trên Postgres nhúng; test mang mã case của spec (C01–C62) |
| `pnpm test:unit`, `pnpm test:int`     | Từng phần (`src/` và `test/`)                                                     |
| `pnpm lint`, `pnpm build`             |                                                                                   |
| `pnpm db:migrate`, `pnpm db:generate` |                                                                                   |
| `pnpm db:seed`                        | Admin + demo                                                                      |
| `pnpm db:seed:heteronyms`             | Vài từ mà các nghĩa đọc khác nhau (tear, bass, lead, row, bow)                    |
| `pnpm db:seed:redeem [count] [note]`  | Sinh redeem code 1 năm, mỗi code dùng một lần                                     |

### 21.2. Biến môi trường chính

Nguồn: `src/config/app-config.ts` và `.env.example`.

| Biến                                                                                                                                             | Ghi chú                                                                         |
| ------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------- |
| `DATABASE_URL`                                                                                                                                   | Supabase transaction pooler (6543)                                              |
| `DIRECT_URL`                                                                                                                                     | Kết nối trực tiếp (5432), chỉ cho migration                                     |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`                                                                                 | Auth, seed admin, `/admin/users`                                                |
| `AZURE_SPEECH_KEY`, `AZURE_SPEECH_REGION`                                                                                                        | Chấm phát âm                                                                    |
| `ANTHROPIC_API_KEY`, `LEXICAL_AI_MODEL`                                                                                                          | Custom word                                                                     |
| `ELEVENLABS_API_KEY`, `ELEVENLABS_VOICE_ID`, `ELEVENLABS_MODEL_ID`, `ELEVENLABS_VOICE_OPTIONS`                                                   | TTS (đọc theo IPA, cần `eleven_v4`); voice phụ cho admin chọn khi tạo hàng loạt |
| `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET`, `R2_PUBLIC_BASE_URL`                                                   | Lưu audio TTS; base URL phải ổn định vì snapshot giữ URL mãi                    |
| `FREEMIUM_ENABLED`, `FREE_MAX_TOPICS`, `FREE_MAX_NEW_WORDS`, `REDEEM_ENABLED`, `AD_EVERY_SESSIONS`                                               | Gói free (§12)                                                                  |
| `APPSTORE_BUNDLE_ID`, `APPSTORE_PRODUCT_IDS`, `APPSTORE_ALLOW_XCODE`, `APPSTORE_ROOT_FINGERPRINTS`                                               | App Store; `ALLOW_XCODE` chỉ cho local                                          |
| `PLAYSTORE_PACKAGE_NAME`, `PLAYSTORE_PRODUCT_IDS`, `PLAYSTORE_SERVICE_ACCOUNT_JSON`, `PLAYSTORE_PUSH_AUDIENCE`, `PLAYSTORE_PUSH_SERVICE_ACCOUNT` | Google Play và RTDN                                                             |
| `APPLE_ANDROID_PACKAGE`                                                                                                                          | App Android nhận kết quả Sign in with Apple                                     |
| `RANKING_ENABLED`                                                                                                                                | Cờ launch bảng xếp hạng                                                         |
| `CORS_ORIGINS`                                                                                                                                   | Origin trình duyệt được gọi cross-origin (trang admin); trống là tắt CORS       |
| `ENABLE_CRON`                                                                                                                                    | `false` trên replica phụ                                                        |
| `ALLOW_PLACEHOLDER_AUDIO`                                                                                                                        | Chỉ fixture local                                                               |
| `DB_POOL_SIZE`, `PORT`, `JWT_AUDIENCE`                                                                                                           | Tùy chọn                                                                        |
| `APP_VERSION`, `APP_COMMIT`                                                                                                                      | Deploy đặt; `/health` trả lại để so với bản vừa build                           |
| `SEED_ADMIN_EMAIL`, `SEED_ADMIN_PASSWORD`, `SEED_ADMIN_USERNAME`                                                                                 | Tài khoản admin duy nhất                                                        |

### 21.3. Cron (`maintenance`, trong process)

| Nhịp                  | Việc                                                                                                                                                                                                                                                                   |
| --------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Mỗi giờ               | Đánh dấu session `issued` quá hạn là `expired`; sau 30 ngày kể từ hết hạn hoặc commit thì xóa `plan` và `raw_events` (giữ `result`); dọn `deleted_identities` sau 7 ngày; hết hạn challenge run, xóa plan/events của run sau 90 ngày; xóa điểm ranking tuần cũ đã chốt |
| 5 phút                | Làm mới histogram ranking tuần                                                                                                                                                                                                                                         |
| Phút 10 mỗi giờ (UTC) | Chốt mọi tuần ranking đã kết thúc ≥ 10 phút (bắt kịp nếu lỡ lần Thứ Hai)                                                                                                                                                                                               |
| 03:00 UTC             | Nâng Tier theo policy, reconcile LP với sổ (chỉ log)                                                                                                                                                                                                                   |
| Lúc khởi động         | Nâng Tier theo policy                                                                                                                                                                                                                                                  |

Override `until_date` quá hạn được coi như không có ngay lúc đọc. Giả định một instance chạy cron; replica khác chạy `ENABLE_CRON=false`.

### 21.4. Deploy

Chạy trên cùng VM OCI với money-space, qua domain của money-space tại `https://<money-space domain>/service/vocab/`:

```text
push master ──► build image arm64 ──► OCIR (vocab-backend) ──► ssh vào VM
                                                                  │
  Caddy (của money-space) ── network edge ──► vocab-backend ◄─────┘
     └─ routes/vocab.caddy (deploy ghi vào, handle_path bỏ /service/vocab)
```

- Migration chạy **trước** restart ở mỗi deploy (bỏ qua bằng _skip_migrations_ khi chạy tay).
- Port app chỉ mở trên `127.0.0.1` (mặc định 3001).
- Rollback: đặt `BACKEND_IMAGE` trong `$APP_DIR/.env` về tag `:<sha>` cũ rồi `docker compose up -d`. Migration không được đảo ngược.
- Log: GitHub Actions → _Fetch backend logs_. Registry được dọn hằng tuần (`prune-registry.yml`).
- Thiết lập một lần, secrets và variables: `vocab-backend/DEPLOYMENT.md`.

## 22. Chưa làm và còn mở

- Mô phỏng tham số (spec §13). `routineEstimateTable` đang rỗng nên gợi ý ở bước đặt goal tắt.
- Thời gian ước tính mỗi loại bài của chế độ Tự động chưa được đo; free limit áp sau khi chia nên phần thời gian bị cắt không chuyển sang ôn.
- Ranking & Tier: các gate P1–P8 còn mở (dashboard admin, quy trình sửa LP, mô phỏng, blocklist username đa ngôn ngữ).
- `speaking_practice` có được LP không; mặc định chấm nói (lần đầu trên máy, receipt đầu trên Azure) có đúng không.
- Match Madness: chưa có rate limit, kiểm tra start từ thiết bị khác, tóm tắt challenge trong learn-home.
- Tách DB role tối thiểu quyền (app đang kết nối bằng `postgres`; trigger vẫn bảo vệ snapshot).
- Rate limit theo request (chỉ giới hạn kích thước event/audio và hạn mức riêng của AI, báo cáo).
- Audio cho từ catalog có sẵn chưa được bù tự động; admin phải chạy `/admin/audio/generate`.
- Metrics giám sát và audit log (log mới có `requestId`).
- Giới hạn lạm dụng event `unavailable` của recording.
- Cột `meanings.popularity` chờ xóa ở migration sau.
- Xóa `checkpoint`, `journey` và các trường legacy khi client cũ hết hỗ trợ.

Danh sách đầy đủ các điểm cần quyết định ở `vocab-backend/docs/DECISIONS.md`.

_Cập nhật: 30/11/2026._
