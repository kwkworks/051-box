import { Router } from 'express';
import { requireMember } from '../auth.js';
import { HttpError, fromDbError, unwrap } from '../errors.js';
import { meUpdateSchema } from '../schemas.js';
import { sendSignupPushLater } from '../push.js';

export const meRouter = Router();

// 내 정보 + 출석 스트릭 + 종목별 최고 1RM (WOD 무게 자동 계산용)
meRouter.get('/', async (req, res) => {
  const { profile, sb, userId } = req;
  const base = { profile };
  // 처음 가입한 사람(승인 대기)이 들어오면 관리자에게 한 번 알린다 (같은 사람은 DB가 중복을 막음)
  if (profile.role === 'pending') sendSignupPushLater(userId, userId, profile.nickname);
  if (!['member', 'admin'].includes(profile.role)) {
    return res.json({ ...base, streak: 0, checkedInToday: false, bestLifts: {} });
  }

  const [streak, today, best] = await Promise.all([
    sb.rpc('my_streak'),
    sb.rpc('kst_today'),
    sb.from('one_rm_best').select('movement, weight_lb').eq('user_id', userId).eq('is_custom', false).eq('unit', 'lb'),
  ]);
  const todayDate = unwrap(today);
  const { data: attended, error } = await sb
    .from('attendance')
    .select('attend_date')
    .eq('user_id', userId)
    .eq('attend_date', todayDate)
    .maybeSingle();
  if (error) throw fromDbError(error);

  res.json({
    ...base,
    streak: unwrap(streak),
    today: todayDate,
    checkedInToday: Boolean(attended),
    bestLifts: Object.fromEntries(unwrap(best).map((r) => [r.movement, Number(r.weight_lb)])),
  });
});

// 닉네임, 캐릭터 저장 (승인 대기 중에도 가능)
meRouter.patch('/', async (req, res) => {
  const body = meUpdateSchema.parse(req.body);
  const result = await req.sb.from('profiles').update(body).eq('id', req.userId).select('id, nickname, role, avatar, gender, notify_prefs').single();
  if (result.error?.code === '23505') throw new HttpError(409, '이미 다른 회원이 쓰는 닉네임이에요');
  const profile = unwrap(result);
  res.json({ profile });
});

// 가입이 거절된 사람이 다시 신청 (거절 → 승인 대기). DB 함수가 거절 상태일 때만 허용한다
meRouter.post('/reapply', async (req, res) => {
  const role = unwrap(await req.sb.rpc('reapply_membership'));
  // 다시 신청도 관리자에게 알린다 (하루 한 번까지)
  const kstDay = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Seoul' }).format(new Date()); // 한국 날짜 기준 하루 한 번
  sendSignupPushLater(req.userId, `${req.userId}:re:${kstDay}`, req.profile.nickname);
  res.json({ role });
});

// 회원 탈퇴: 계정과 모든 기록 삭제 (되돌릴 수 없음). 관리자 계정은 DB 함수가 막는다
meRouter.delete('/', async (req, res) => {
  unwrap(await req.sb.rpc('delete_my_account'));
  res.status(204).end();
});

// 오늘 출석 체크. 날짜는 DB가 한국 시간 기준으로 정한다(클라이언트 값 사용 안 함).
meRouter.post('/attendance', requireMember, async (req, res) => {
  const { error } = await req.sb.from('attendance').insert({});
  if (error && error.code !== '23505') throw fromDbError(error);
  const streak = unwrap(await req.sb.rpc('my_streak'));
  res.status(error ? 200 : 201).json({ checkedInToday: true, alreadyChecked: Boolean(error), streak });
});
