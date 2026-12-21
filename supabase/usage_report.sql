-- 기능별 사용량 조회 (읽기 전용: SELECT 한 개, 개수만 셈. 이름·내용은 읽지 않음)
-- Supabase SQL Editor에서 실행하면 결과가 JSON 한 칸으로 나온다.
with f as (
  select '출석 체크' as feature, user_id as uid, created_at as at from public.attendance
  union all select case when minutes is not null then 'Max Rep 기록' else '1RM 기록' end, user_id, created_at from public.one_rm_records
  union all select 'PR 달성(명예의 벽)', user_id, created_at from public.activities
  union all select '축하해요', user_id, created_at from public.activity_likes
  union all select '채팅', user_id, created_at from public.chat_messages
  union all select 'Q&A 문의', user_id, created_at from public.qna_questions
  union all select case kind when 'competition' then '대회 글' when 'gathering' then '모임 글' else '행사 글' end, created_by, created_at from public.events
  union all select case e.kind when 'competition' then '대회 참가 신청' when 'gathering' then '모임 참가 신청' else '행사 참가 신청' end, p.user_id, p.created_at from public.event_participants p join public.events e on e.id = p.event_id
  union all select '대회·모임 댓글', user_id, created_at from public.event_comments
  union all select '공지 글', created_by, created_at from public.notices
  union all select 'WOD 등록', created_by, created_at from public.wods
  union all select 'WOD 사진', uploaded_by, created_at from public.wod_photos
  union all select '알림 켠 기기', user_id, created_at from public.push_subscriptions
)
select jsonb_build_object(
  'as_of', now(),
  'members', (select jsonb_object_agg(role, n) from (select role::text, count(*) n from public.profiles group by role) r),
  'features', (select jsonb_agg(x order by x.feature) from (
     select feature, count(*) total,
       count(*) filter (where at > now() - interval '30 days') d30,
       count(*) filter (where at > now() - interval '7 days') d7,
       count(distinct uid) users_total,
       count(distinct uid) filter (where at > now() - interval '30 days') users_30,
       min(at)::date first_at, max(at)::date last_at
     from f group by feature) x),
  'weekly', (select jsonb_agg(w order by w.wk, w.feature) from (
     select feature, date_trunc('week', at at time zone 'Asia/Seoul')::date wk, count(*) n, count(distinct uid) u
     from f where at > now() - interval '84 days' group by 1, 2) w),
  'push_hosts', (select jsonb_object_agg(h, n) from (select split_part(split_part(endpoint, '//', 2), '/', 1) h, count(*) n from public.push_subscriptions group by 1) s),
  'push_users', (select count(distinct user_id) from public.push_subscriptions)
) as usage;
