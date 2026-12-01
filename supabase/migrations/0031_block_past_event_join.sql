-- =====================================================================
-- 0031: 지난 일정 참가 신청 막기 (2026-12-01 점검)
--  접수 마감을 비워 둔 일정은 끝난 뒤에도 주소로 직접 부르면 참가 신청이 됐다 (화면 버튼은 이미 막혀 있음).
--  참가 신청 검사 함수에 '시작 후 12시간이 지나면 마감' 한 줄만 더한다. 나머지는 0030과 같다.
-- 0030까지 적용된 뒤 실행한다.
-- =====================================================================

begin;

create or replace function public.check_event_capacity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  ev     public.events%rowtype;
  taken  integer;
begin
  select * into ev from public.events where id = new.event_id for update;
  if not found then
    raise exception '이벤트를 찾을 수 없습니다' using errcode = 'P0001';
  end if;
  if ev.closed_at is not null then
    raise exception '신청이 마감되었습니다' using errcode = 'P0001';
  end if;
  -- 지난 일정(시작 후 12시간, 화면의 '지난 일정' 기준과 같음)에는 신청을 받지 않는다
  if now() > ev.starts_at + interval '12 hours' then
    raise exception '신청이 마감되었습니다' using errcode = 'P0001';
  end if;
  if ev.signup_opens_at is not null and now() < ev.signup_opens_at then
    raise exception '아직 접수 기간이 아니에요' using errcode = 'P0001';
  end if;
  if ev.signup_deadline is not null and now() > ev.signup_deadline then
    raise exception '신청이 마감되었습니다' using errcode = 'P0001';
  end if;
  if ev.capacity is not null then
    select count(*) into taken
    from public.event_participants ep
    where ep.event_id = new.event_id and public.is_active_member(ep.user_id);
    if taken >= ev.capacity then
      raise exception '정원이 가득 찼습니다' using errcode = 'P0001';
    end if;
  end if;
  return new;
end;
$$;

commit;
