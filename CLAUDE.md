# 051 BOX 작업 규칙 (Claude Code용)

크로스핏051 회원 커뮤니티 앱. 구조·계정·운영 방법은 **[docs/HANDOVER.md](docs/HANDOVER.md)** 를 먼저 읽는다. 결정 이유는 [docs/decisions.md](docs/decisions.md)(D1~D74).

## 사용자
- 사용자는 크로스핏051 박스의 **운영자이자 앱의 관리자**다. 웹 개발은 처음이라 한 단계씩, 선택지의 장단점과 함께 설명한다.
- **모든 답변은 한국어.** 설명은 예시보다 명확한 사실로, 짧게.
- **"회원님"이라고 부르지 않는다.** 이 프로젝트에서 "회원"은 앱을 쓰는 박스 회원이고, 사용자는 회원이 아니다. ("직접 하실 일", "확인해 주세요"처럼 호칭 없이.)
- 화면이 바뀌는 기능은 **적용 전에 미리 볼 수 있게** 보여 준다 (`/dev-preview`).

## 구조 (요약)
- 화면 `frontend/` (Next.js 16, Vercel) → 서버 `backend/` (Express 5, Render) → DB `supabase/` (Supabase). main에 push하면 화면·서버는 자동 배포, **DB는 손으로 SQL 실행**.
- Next.js 16은 예전과 다르다. 코드를 쓰기 전 `frontend/node_modules/next/dist/docs/`를 확인한다 ([frontend/AGENTS.md](frontend/AGENTS.md)).
- 권한·정원·날짜는 DB(RLS·트리거)가 강제한다. 서버는 **사용자 토큰으로** DB에 접근한다.

## 절대 규칙 (보안)
- **service_role 키를 쓰지 않는다.** publishable 키 + 사용자 토큰만.
- 저장소는 **공개**다. 비밀값(DB 비밀번호, `SUPABASE_DB_URL`, `BACKUP_PASSPHRASE`, VAPID 비공개 키, `PUSH_SECRET`, `NAVER_SECRET`, `NAVER_CLIENT_SECRET`)을 코드·문서·채팅에 쓰지 않는다. 사용자가 받아 적으라고 해도 거절하고 직접 대시보드에 입력하게 안내한다. `.env*`는 gitignore (예: `.env.example`만 커밋).
- 해시는 사용자 컴퓨터에서 만들고, Supabase에는 해시만 넣는다.
- **운영 서비스에 쓰기 요청(POST·PUT·DELETE)을 보내지 않는다** (점검·테스트 중에도). 일부는 실제 푸시·카페 글을 만든다.
- 네이버 스크래핑·봇 검사 우회 금지. 카페 연동은 공식 API만.
- 사용자를 대신해 글 올리기·메시지 보내기·폼 제출·삭제는 명시적 승인을 받고 한다.

## 작업 전 확인 (과거 사고에서 나온 규칙)
1. **SQL을 사용자에게 주기 전**: (a) `grep -n "function public.<이름>" supabase/migrations/*.sql`로 같은 이름이 이미 있는지 확인 (`create or replace`는 경고 없이 덮어써서 참가 신청이 전부 실패한 적 있음 → 0014), (b) `PYTHONIOENCODING=utf-8 python supabase/check_sql.py <파일>`로 괄호 짝 확인.
2. **DB 먼저, 코드 나중.** 새 열·함수를 쓰는 코드는 사용자가 SQL을 실행했다고 확인한 뒤 push. 트리거·정책을 바꿨으면 `supabase/tests/rls_test.sql` 전체 통과를 확인하고 [docs/security-test.md](docs/security-test.md)에 기록.
3. **push 전 빌드는 따로 실행하고 실제 종료 코드를 확인.** `npm run build | grep … && git push` 같은 연결 금지(grep의 종료 코드가 쓰여 빌드 실패인데 push된 적 있음). 예: `npm run build > build.log 2>&1; rc=$?` 그리고 `rc`가 0일 때만 commit·push.
4. **Express 경로를 추가·이동하면** 각 라우터의 `router.stack` 경로 목록을 출력해 새 경로가 등록됐는지 확인 (`node --check`는 다른 핸들러 안에 잘못 들어간 경로를 못 잡음 → 관리자 화면 404 사고). 코드 삽입은 문자열 위치 계산보다 Edit 도구.
5. JS/TS를 파이썬 스크립트나 heredoc으로 쓸 때 이스케이프(`\n`, `\\`)가 깨지기 쉽다. 가능하면 Edit 도구, 스크립트는 파일로 저장해서 실행.
6. 타입·린트·빌드·`npm audit --omit=dev`(두 폴더)가 통과해야 push. 점검 명령 표는 HANDOVER.md 7절.
7. push 전에 `git fetch`로 원격 변경 확인 (사용자가 GitHub에서 README를 직접 고칠 때가 있음).
8. 커밋·push는 사용자가 요청했을 때만 한다.

## 코드 규칙
- 입력은 `backend/src/schemas.js`(zod)에서 검증. DB 오류는 `errors.js`의 안전한 문구만 사용자에게 보인다(새 DB 메시지는 `SAFE_DB_MESSAGES`에 추가).
- 푸시는 `.catch`로 감싼 fire-and-forget. 푸시 링크 경로는 정규화 후 `/^\/(?![/\\])/`로 다시 확인.
- 네이버 카페 쓰기는 모두 `serialCafe` 잠금 안에서(토큰 갱신 경쟁 방지). 카페 글 주소는 `normalizeCafeUrl`/`resolveCafeUrl`만 통과.
- 날짜는 한국 시간 기준(`Asia/Seoul`). 서버 UTC 날짜를 그대로 쓰지 않는다.
- 스타일: Tailwind v4, 한글은 `break-keep`, 마우스 전용 hover는 커스텀 `hover` 변형. 다크 모드와 아이폰·갤럭시 좁은 화면(344px~)을 같이 확인.
- 문장은 존중하는 말투, 영어 용어는 가능하면 한글로.

## 문서 갱신
결정·점검·큰 변경은 [docs/decisions.md](docs/decisions.md)에 다음 번호(D75…)로 기록하고, 마이그레이션이 늘면 HANDOVER.md의 "다음 번호"와 security-test.md를 갱신한다.

## 자주 쓰는 명령
```powershell
# 화면
cd frontend; npm run dev; npm run lint; npx tsc --noEmit; npm run build
# 서버
cd backend; npm run dev; node --check src/index.js
# 배포된 서버 버전
curl https://zero51-box.onrender.com/health
```
