# Syll: bộ tài liệu

> **Learn words. Enjoy the process. Remember for longer.**

Syll (tên cũ trong code và backend: *Vocab Flow* / *VocabFlow*) là app iOS học và ghi nhớ từ vựng tiếng Anh với nghĩa tiếng Việt (ngôn ngữ giải thích mặc định của backend, `vi-VN`), qua các micro-lesson ngắn có tính game, active recall và spaced repetition. Mascot của app là **Syllie**.

| File | Nội dung | Dành cho |
|---|---|---|
| [01_APP_CONCEPT.md](01_APP_CONCEPT.md) | Định vị, đối tượng, kiến trúc nội dung Collection → Topic → Vocabulary, core loop, nguyên tắc học, MVP, validation, rủi ro, đối chiếu concept với hiện trạng | Product, design, mọi người mới vào team |
| [02_FRONTEND.md](02_FRONTEND.md) | Tính năng app theo từng màn hình và các core function của client iOS (kiến trúc, session engine, 7 template, Premium, networking, design system, localization) | iOS engineer, designer, QA |
| [03_BACKEND.md](03_BACKEND.md) | Backend NestJS: module, data model, API, plan → commit, chấm điểm, FSRS, luyện nói, Challenge, LP / Ranking, Premium, custom word bằng AI, báo lỗi nội dung, admin, vận hành | Backend engineer, iOS engineer cần hiểu contract |
| [04_CHALLENGE_IOS_NOTES.md](04_CHALLENGE_IOS_NOTES.md) | Challenge Map / Match Madness phía iOS: code nằm ở đâu, các chỗ đã lệch với backend, cách kiểm tra lại | iOS engineer, backend engineer |

## Repo và tài liệu nguồn

| Nơi | Vai trò |
|---|---|
| `vocab-learning` (repo này) | App iOS SwiftUI (mã nguồn trong `Syll/`, test trong `SyllTests/`), landing page (`landing/`), file Rive và âm thanh (`design/`) |
| `vocab-learning/CLAUDE.md` | Ghi chú kiến trúc chi tiết cho client |
| `vocab-learning/design/DESIGN_SYSTEM.md`, `design/ui-design-mockup/ui-mockup.html` | Design system (quy tắc) và màn hình theo từng flow |
| `vocab-learning/docs/AUTH_SETUP.md`, `PREMIUM_SETUP.md`, `ADS_SETUP.md`, `LOCALIZATION_MARKETS.md` | Cấu hình đăng nhập, StoreKit, AdMob; danh sách thị trường và ngôn ngữ |
| `vocab-backend` (repo anh em) | Backend |
| `vocab-backend/docs/FRONTEND_FLOW.md` | Contract API chi tiết từng endpoint và từng template (nguồn chuẩn) |
| `vocab-backend/docs/DECISIONS.md` | Các quyết định mà spec còn để mở, giá trị đang dùng |
| `vocab-backend/docs/word-and-meaning.md`, `content-reports.md` | Word / Meaning, mở rộng nghĩa, độ dài buổi học; luật báo lỗi nội dung |
| `vocab-backend/spec/` | Spec backend v0.4 gốc (Engineering Review Draft, chưa được duyệt; nhiều phần đã bị `DECISIONS.md` thay thế) |
| `vocab-admin-frontend` | Trang quản trị nội dung |
| `vocab-android-app` | Bản Android (đang port, xem `docs/PORT_PLAN.md` của repo đó) |

Khi các file ở đây mâu thuẫn với code hoặc với `FRONTEND_FLOW.md`, code và `FRONTEND_FLOW.md` đúng. Các con số policy (FSRS, số lần thử, hạn mức, giới hạn free, LP) đều là **giá trị thử nghiệm**, nằm trong `vocab-backend/src/config/policy.ts`.

*Cập nhật: 30/11/2026.*
