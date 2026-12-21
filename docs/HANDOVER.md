# 인수인계 문서 (유지보수 안내서)

> 051 BOX를 다른 계정에서 이어서 관리할 때 이 문서부터 읽는다.
> 최종 정리: 2026-12-03 (기준 코드: main 브랜치, DB 마이그레이션 0031까지)
> **이 문서에는 비밀값을 적지 않는다.** 저장소가 공개라서, 비밀값은 각 서비스 화면에만 둔다. 이름과 위치만 적는다.

## 1. 한눈에 보기

| 항목 | 내용 |
|---|---|
| 서비스 | 크로스핏051 회원 전용 커뮤니티 웹앱(PWA). 2D 박스 공간, WOD, 공지, 대회·모임, 1RM·Max Rep, 채팅, Q&A, 푸시 알림, 네이버 카페 연동 |
| 운영자 | 크로스핏051 코치(앱의 관리자). 웹 개발은 처음이라 한 단계씩 설명하고 선택지의 장단점을 알려 주는 방식을 좋아한다. **모든 대화는 한국어** |
| 화면 | https://051-box.vercel.app (Vercel, Next.js 16) |
| 서버 | https://zero51-box.onrender.com (Render 무료, Express 5). 상태: `/health`, 배포된 버전: `/health`의 `version` |
| DB | Supabase (프로젝트 ref `tgjgoxxkpateubkijwoz`, 서울 리전) |
| 코드 | https://github.com/kwkworks/051-box (공개 저장소, main 브랜치에 push 하면 Vercel·Render가 자동 배포) |
| 비용 | 모두 무료 플랜 (월 0원) |
| 규모 | 회원 수십 명 수준. 무료 한도 안에서 운영 |

구조 그림과 선택 이유는 [README.md](../README.md), [architecture-notion.md](architecture-notion.md), [design.md](design.md), [decisions.md](decisions.md)(D1~D77)에 있다.

## 2. 계정과 접근 권한 (가장 먼저 확인)

코드가 아니라 **서비스 계정**이 앱의 주인이다. Claude 계정이나 PC 계정을 바꿔도 아래 서비스는 그대로이고, 새 환경에서 각 서비스에 **다시 로그인만** 하면 된다.

| 서비스 | 용도 | 로그인한 계정으로 할 수 있는 일 | 새 환경에서 확인 |
|---|---|---|---|
| GitHub | 코드 저장, 매일 DB 백업(Actions), 보안 경고 | push, Actions 실행, Secrets 변경 | `gh auth status` (계정이 저장소 소유자 `kwkworks`인지) |
| Vercel | 화면 배포 · 화면용 환경변수 | 재배포, 환경변수 | 대시보드에서 프로젝트가 보이는지 |
| Render | 서버 배포 · 서버용 환경변수 · 로그 | 재배포, 환경변수, 로그 | 대시보드에서 `zero51-box`가 보이는지 |
| Supabase | DB, 로그인(Auth), 사진 저장(Storage), 실시간 | SQL 실행, 사용자·키 확인 | 프로젝트가 보이는지 |
| 카카오·구글 개발자 콘솔 | 소셜 로그인 | 리디렉션 주소, 키 | 로그인 설정을 바꿀 때만 |
| 네이버 개발자센터 / 카페 | 카페 자동 글쓰기(API) | 앱 키, Callback URL | 카페 연동을 바꿀 때만 |
| UptimeRobot(또는 비슷한 모니터) | 서버 깨우기 핑 | 모니터 확인 | 서버가 자주 잠들 때만 |

### 이 PC에서 계정을 바꿀 때

**A. Claude 계정만 바꾸는 경우** (같은 Windows 계정 · 같은 폴더)
- 프로젝트 폴더 `C:\Users\dnjsr\Documents\AIFFEL\box-community`, `node_modules`, `.env` 파일, GitHub 로그인은 그대로 남아 있다. 다시 할 일은 없다.
- 새 Claude는 이 폴더에서 시작하면 [CLAUDE.md](../CLAUDE.md)를 자동으로 읽는다. 이전 대화 기억은 이어지지 않으므로 **이 문서와 CLAUDE.md, decisions.md가 기억을 대신한다.**
- 이전 Claude의 로컬 기억 파일은 `C:\Users\dnjsr\.claude\projects\C--Users-dnjsr-Documents-AIFFEL\memory\`에 있다. 같은 Windows 계정이면 새 Claude 계정에서도 같은 위치를 쓴다. 중요한 규칙은 모두 CLAUDE.md에도 옮겨 두었다.

**B. Windows 사용자 계정을 바꾸는 경우** (다른 사용자 폴더)
- 다른 사용자는 `C:\Users\dnjsr\...`를 열지 못할 수 있다. 가장 안전한 방법은 새 계정에서 저장소를 **새로 받는 것**이다 (3절).
- 사라지는 것: `.env` 파일(각 서비스 화면에서 다시 복사), `node_modules`(`npm ci`로 복구), GitHub 로그인(`gh auth login`), Git 사용자 이름·이메일 설정, Claude 로그인, 로컬 기억 파일.
- 옛 계정 폴더는 새 환경이 잘 되는 것을 확인한 뒤에 정리한다 (바로 지우지 않는다).

## 3. 새 환경에서 시작하기 (순서대로)

1. 설치: Git, Node.js 22 이상, GitHub CLI(`gh`), Python 3 (SQL 점검 스크립트용), Claude Code
2. GitHub 로그인: `gh auth login` (저장소 소유자 계정으로)
3. 저장소 받기 (B의 경우만; A는 건너뜀):
   ```powershell
   git clone https://github.com/kwkworks/051-box.git box-community
   ```
4. Git 사용자 설정이 없으면: `git config user.name` / `git config user.email`을 GitHub 계정의 값으로 설정
5. 패키지 설치: `backend`와 `frontend` 폴더에서 각각 `npm ci`
6. 환경변수 파일 만들기 (**비밀값은 서비스 화면에서 직접 복사, 채팅에 붙여 넣지 않는다**)
   - `backend/.env` ← `backend/.env.example`을 복사해 채움. 값은 Render 환경변수 화면 / Supabase API 화면에서 확인
   - `frontend/.env.local` ← `frontend/.env.example`을 복사해 채움. 값은 Vercel 환경변수 화면에서 확인
   - 로컬 개발만 할 때는 푸시·네이버 값은 비워 둬도 된다 (해당 기능만 꺼진다)
7. 실행: `backend`에서 `npm run dev` (4000번), `frontend`에서 `npm run dev` (3000번). Claude Code 데스크톱에서는 프로젝트의 `.claude/launch.json`으로 프론트를 바로 띄울 수 있다
8. 동작 확인: `http://localhost:3000` 접속 → 로그인 화면. 서버는 `http://localhost:4000/health`가 `{"ok":true,...}`
9. 선택: Supabase MCP(`.mcp.json`에 이 프로젝트 전용으로 설정돼 있음). 처음 쓸 때 브라우저에서 Supabase 로그인으로 승인한다. **운영 데이터가 있으니 읽기 전용 사용을 권장**

## 4. 환경변수와 비밀값 (이름과 위치만)

원칙: **service_role(secret) 키는 어디에도 쓰지 않는다.** 이 앱은 publishable 키와 사용자 토큰만 쓴다. 비밀값 원문은 Render/GitHub 화면에만 넣고, Supabase에는 해시만 둔다.

### Render (서버) 환경변수
| 이름 | 설명 |
|---|---|
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | Supabase API 화면의 값 |
| `ALLOWED_ORIGIN` | 서버를 부를 수 있는 화면 주소(`https://051-box.vercel.app`). 틀리면 화면이 서버를 못 부른다 |
| `NODE_ENV` | `production` |
| `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT` | 푸시 알림 키. 비공개 키는 아무에게도 보내지 않는다 |
| `PUSH_SECRET` | 푸시 예약 호출 확인용. Supabase에는 해시(`push_secret_sha256`)만 저장 |
| `NAVER_CLIENT_ID`, `NAVER_CLIENT_SECRET` | 네이버 개발자센터 앱 값 |
| `NAVER_SECRET` | 네이버 연결 토큰 전용 비밀값(`PUSH_SECRET`과 다른 값). 해시(`naver_secret_sha256`)만 DB에 저장 |
| `NAVER_REDIRECT_URI`, `APP_URL` | 기본값을 쓰면 비워 둔다 (기본 콜백: `https://zero51-box.onrender.com/naver/callback`) |

### Vercel (화면) 환경변수
`NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `NEXT_PUBLIC_API_URL`(Render 주소), `NEXT_PUBLIC_VAPID_PUBLIC_KEY`(서버의 공개 키와 같은 값). `NEXT_PUBLIC_*`는 브라우저에 공개되므로 비밀값을 넣지 않는다.

### GitHub Actions Secrets (매일 백업용)
`SUPABASE_DB_URL`(Session pooler 주소 + DB 비밀번호), `BACKUP_PASSPHRASE`(백업 암호. **잃어버리면 백업을 열 수 없다**: 안전한 곳에 따로 보관).

### 키를 새로 만들어야 할 때
- 푸시 키 교체, 네이버 비밀값 교체 절차: [setup.md](setup.md) "푸시 알림 설정", "네이버 연결 전용 비밀값"
- 푸시 키를 바꾸면 회원들이 알림을 한 번 껐다 켜야 한다 (기존 구독은 예전 공개 키에 묶여 있음)
- 비밀값을 Claude나 채팅, 문서, GitHub에 붙여 넣지 않는다 (DB 비밀번호, `SUPABASE_DB_URL`, `BACKUP_PASSPHRASE`, VAPID 비공개 키, `PUSH_SECRET`, `NAVER_SECRET`, `NAVER_CLIENT_SECRET`)

## 5. 코드 지도

```
box-community/
├─ frontend/            Next.js 16 (App Router) + Tailwind v4, TypeScript
│  ├─ public/sw.js      서비스 워커(푸시 수신, 알림 누르면 해당 화면으로)
│  └─ src/
│     ├─ app/           화면(라우트): 공간(/), wod, notices, events, one-rm, wall, qna, board, admin, install, privacy …
│     │                 dev-preview(개발용 미리보기, 배포 환경에서는 404)
│     ├─ components/    화면 부품 (ChatPanel, OneRmBoard, NotificationSettings, PushHelp, NoticeEditor …)
│     ├─ game/          2D 박스 공간(Canvas 2D 직접 구현)
│     ├─ lib/           api.ts(서버 호출), push.ts(알림 구독), format.ts, installEnv.ts …
├─ backend/             Express 5 (ESM, Node 22+)
│  └─ src/
│     ├─ app.js         미들웨어와 라우터 연결(인증·권한·rate limit)
│     ├─ routes/        admin, chat, events, feed, me, naver, notices, oneRm, push, qna, wods
│     ├─ schemas.js     입력 검증(zod). 새 입력 항목은 여기부터
│     ├─ naver.js       네이버 카페 연동(토큰, 글쓰기, 주소 변환, serialCafe 순서 잠금)
│     ├─ push.js        웹 푸시 발송
│     ├─ sheet.js       구글 시트 WOD 가져오기
│     └─ errors.js      DB 오류 → 사용자에게 보여줄 안전한 문구
├─ supabase/
│  ├─ migrations/       0001~0031 (순서대로, 손으로 SQL Editor에서 실행)
│  ├─ tests/rls_test.sql  보안 규칙 테스트 (161개)
│  ├─ tests/push_check.sql  알림 상태 읽기 전용 점검
│  └─ check_sql.py      SQL 괄호 짝 검사
├─ .github/workflows/db-backup.yml   매일 DB 백업
└─ docs/                문서 (아래 8절)
```

핵심 설계: **권한·정원·날짜 규칙은 DB(RLS·트리거·함수)가 강제**하고, 서버는 사용자 토큰으로 DB에 접근한다. 서버에 실수가 있어도 DB가 한 번 더 막는다.

## 6. 일상 운영

### 6-1. 코드를 고쳐서 배포하기
1. 코드 수정
2. 확인 (아래 7절 점검 명령)
3. `git commit` → `git push origin main` → **Vercel(화면)과 Render(서버)가 자동 배포** (서버는 몇 분 걸림)
4. 배포 확인: 서버 `https://zero51-box.onrender.com/health`의 `version`이 방금 커밋(앞 7자리)과 같은지. 화면은 `/version` 페이지나 Vercel 대시보드

### 6-2. DB를 바꿔야 할 때 (마이그레이션)
DB 변경은 **자동 배포되지 않는다.** 순서가 중요하다.
1. `supabase/migrations/00NN_이름.sql` 작성 (번호는 마지막 번호 + 1, 지금 다음은 0032)
2. `grep -n "function public.<함수이름>" supabase/migrations/*.sql`로 **같은 이름의 함수가 이미 있는지** 확인 (과거에 이름 충돌로 참가 신청이 모두 실패한 적이 있음: D 기록 0014)
3. `python supabase/check_sql.py <파일>`로 괄호 짝 확인 (Windows 한글 출력 오류가 나면 `PYTHONIOENCODING=utf-8` 붙이기)
4. 운영자가 Supabase SQL Editor에서 직접 실행
5. **그 다음에** 이 DB를 쓰는 코드를 push (순서가 반대면 서버가 없는 열·함수를 부른다)
6. 트리거·정책을 건드렸으면 `rls_test.sql`을 SQL Editor에서 실행해 모두 통과하는지 확인 후 [security-test.md](security-test.md)에 기록

### 6-3. 관리자 일
- 가입 승인·거절, 공지, WOD(구글 시트 가져오기), 대회·모임, 채팅 고정 공지·잠금, 휴무일(공휴일) 등록은 앱의 관리자 화면에서 한다
- 처음 관리자 지정은 SQL: [setup.md](setup.md) 4절
- **2027년 공휴일**: 초기 목록에 2027-10-09(한글날, 토), 2027-12-25(성탄절, 토)가 빠져 있다. 박스가 쉬는 날이면 관리자 화면에서 추가해야 연속 출석이 끊기지 않는다. 매년 말에 다음 해 휴무일을 확인한다

## 7. 점검 명령 (push 전)

| 확인 | 명령 | 통과 기준 |
|---|---|---|
| 화면 타입 | `frontend`에서 `npx tsc --noEmit` | 오류 0 (빌드 후 생성되는 타입이 필요할 수 있어 빌드를 먼저) |
| 화면 문법 | `frontend`에서 `npm run lint` | 오류 0 |
| 화면 빌드 | `frontend`에서 `npm run build > $env:TEMP\build.log 2>&1; $LASTEXITCODE` | **종료 코드 0.** `| grep`으로 거르면 빌드 실패를 놓친다 |
| 서버 문법 | `backend`에서 `node --check src/<파일>.js` | 오류 없음 |
| 서버 경로 등록 | 아래 참고 | 새 경로가 목록에 보임 |
| 취약점 | 두 폴더에서 `npm audit --omit=dev` | 0건 |
| SQL | `python supabase/check_sql.py <파일>` | "괄호 짝 모두 맞음" |

**서버 경로 등록 확인**: `node --check`는 경로가 다른 함수 안에 잘못 들어가도 통과한다. 경로를 추가·이동했다면 `backend/.env.example`의 자리 값을 환경변수로 넣고 각 라우터의 `router.stack`에서 `route.methods`와 `route.path`를 출력해 새 경로가 있는지 본다.

## 8. 자동으로 돌아가는 것들

| 무엇 | 언제 | 어디서 | 실패하면 |
|---|---|---|---|
| 내일 WOD 공개 푸시 | 매일 20:25(서버 깨우기) · 20:30(발송) · 20:35(예비) 한국 시간 | Supabase pg_cron → 서버 `/push/wod-release` (0011) | 서버가 하루 한 번만 보낸다. `supabase/tests/push_check.sql`로 상태 확인 |
| 오늘의 WOD 카페 자동 등록 | 위 20:30 호출과 함께 (중복 방지 포함) | 서버 `autoPostWodToCafe` | 관리자 화면의 네이버 카드에서 연결 상태 확인 |
| DB 백업 | 매일 03:23 한국 시간 (GitHub가 몇 시간 늦출 수 있음) | GitHub Actions `db-backup.yml`, 30일 보관, 암호화 | Actions 탭에서 실패 여부. 복원 방법은 [backup.md](backup.md) |
| 서버 깨우기 핑 | 5~10분 간격 | 외부 모니터(UptimeRobot 등)가 `/health` 호출 (설정은 해당 사이트에서 확인) | 없어도 앱은 동작(첫 접속만 최대 1분 느림, "서버를 깨우는 중" 안내) |
| 보안 경고 | 상시 | GitHub Dependabot·비밀값 유출 감시 | GitHub Security 탭 |

## 9. 정기 점검 루틴 (1~2주에 한 번 권장)

과거 기록: D49, D50, D62, D73, D74, D75, D76, D77. 같은 방식으로 한다.
1. **실제 사이트 읽기 전용 확인**: 화면 주소들 200, 로그인 없는 서버 요청 401, 다른 사이트에서 보낸 요청 403, `/dev-preview`·`.env`·`.git` 404, 보안 헤더, 인증서 만료일
2. **GitHub**: Dependabot·비밀값 유출 경고 0건, 접근 권한(소유자만), 배포 키·웹훅 없음, 백업 Actions 성공
3. **코드**: `npm audit`, 추적 파일에 비밀값 없는지 검색, 경로 등록 목록
4. **화면**: dev-preview의 모든 탭을 휴대폰(344·360·393·412·440)·태블릿(768)·PC(1280) 크기로 확인, 다크 모드
5. **DB**: `rls_test.sql` 전부 통과 (현재 161개)
6. 결과를 [decisions.md](decisions.md)에 새 번호(D75…)로 기록
- **점검 중에는 실제 서비스에 쓰기 요청(POST·PUT·DELETE)을 보내지 않는다.** 일부 요청은 실제 푸시 알림이나 카페 글을 만든다.

## 10. 알려진 한계와 보류 중인 일

| 항목 | 상태 |
|---|---|
| GPS 출석 체크 | **보류** (운영자 결정, 2026-11-22). 구현 가능성만 검토함 |
| 갤럭시 A23(삼성 인터넷 설치 앱)의 알림 | 응답 없는 허용 창 대비 보완과 안내 카드를 넣었으나 **안내를 다 따라도 켜지지 않음** (2026-12-21 운영자 확인, 원인 미확정 → D77) |
| 네이버 카페 글 삭제 동기화 | 네이버가 지원하지 않음. 앱에서 지워도 카페 글은 남는다 |
| 카페 API 글 모양 | API로 올린 글은 예전 편집기(SmartEditor) 모양. 카페에서 먼저 쓴 글(SmartEditor ONE)은 글 주소를 붙여 연결한다 |
| 카페 글 중복 가능성(가설) | 올리기는 성공했는데 올림 표시 저장이 실패하면 다음 예비 호출에서 중복 가능. 근거는 없고 확인된 적 없음 |
| 무료 플랜 한도 | Render 무료(잠듦), Supabase 무료(자동 백업 없음 → 그래서 Actions 백업), Vercel 무료. 한도 상태는 관리자 화면 용량 표시와 각 대시보드 |
| 인증서 | 2027년 1~2월까지 유효. 자동 갱신이지만 이 시기에 한 번 확인 |
| 푸시와 아이폰 | 아이폰은 홈 화면에 설치한 앱에서만 알림 가능 |

## 11. 자주 겪는 문제와 해결

| 증상 | 원인·해결 |
|---|---|
| 첫 접속이 1분 가까이 걸림 | Render 무료 서버가 잠들었다 깸. 정상. 핑이 살아 있는지 확인 |
| 관리자 화면 "없는 주소입니다" | 서버가 그 경로를 등록하지 못함. 배포 버전(`/health`)과 경로 등록 목록 확인 |
| 서버 오류가 DB 쪽 | Supabase SQL이 아직 실행되지 않았을 수 있음. 마이그레이션 번호와 배포 순서 확인 |
| 푸시가 안 옴 | 알림 설정 화면의 안내 카드와 "문제 정보"를 캡처해 확인. 브라우저별 해결법이 [PushHelp.tsx](../frontend/src/components/PushHelp.tsx)에 있음. 서버 상태는 `push_check.sql` |
| 네이버 카페 연결이 끊김 | 관리자 화면 → 네이버 카페 "다시 연결". **연결을 시작한 브라우저 창에서** 끝내야 한다 |
| 카페 글 주소가 틀리다고 나옴 | 카페 글을 열고 주소창 주소 또는 "공유 → 링크 복사"를 붙여 넣기. 우리 카페 글만 받는다 |
| 화면에서 서버 호출이 막힘 | Render `ALLOWED_ORIGIN`과 화면 주소가 같은지 |
| 로그인 후 돌아오지 않음 | Supabase Authentication → URL Configuration(Site URL, Redirect URLs) 확인 |
| 데이터가 사라졌다 | [backup.md](backup.md)로 복원. 복원은 되돌리기 어려우니 반드시 같이 확인하며 진행 |

## 12. 작업할 때 지킬 규칙 요약

(자세한 내용은 [CLAUDE.md](../CLAUDE.md))
- service_role 키 금지, 비밀값은 채팅·문서·GitHub에 남기지 않기
- 운영자에게 SQL을 주기 전: 이름 충돌 확인 + 괄호 검사
- DB 먼저, 그다음 코드 push
- 빌드 종료 코드가 0일 때만 commit·push
- 경로를 추가했다면 등록 목록 확인
- 점검 중에는 운영 서비스에 쓰기 요청 금지
- 운영자를 "회원님"이라고 부르지 않기 (운영자는 관리자, 회원은 앱 사용자)
- 결정과 점검 결과는 decisions.md에 번호를 붙여 기록
- 보안 테스트가 바뀌면 security-test.md도 갱신

## 13. 문서 지도

| 문서 | 내용 |
|---|---|
| [README.md](../README.md) | 소개, 기능, 구조, 로컬 실행 |
| [docs/PRD.md](PRD.md) | 기획(문제, 대상, 기능, 화면, 데이터) |
| [docs/design.md](design.md) | 기술 설계, API, 보안 설계 |
| [docs/architecture-notion.md](architecture-notion.md) | 서비스 구성 한눈에 정리 |
| [docs/decisions.md](decisions.md) | 모든 결정과 점검 기록(D1~D77). **"왜 이렇게 했지?"의 답** |
| [docs/setup.md](setup.md) | 서비스 최초 설정(Supabase, 로그인, 배포, 푸시, 네이버) |
| [docs/backup.md](backup.md) | 백업과 복원 |
| [docs/security-test.md](security-test.md) | RLS 보안 테스트 기록(161/161) |
| [docs/cafe/](cafe) | 카페 공지 문구, 설치 QR |
| [CLAUDE.md](../CLAUDE.md) | Claude Code가 자동으로 읽는 작업 규칙 |
