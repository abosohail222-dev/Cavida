-- صرف الرواتب من البنك: نوع جديد 'sal' + شهر الرواتب اللي بيسدده (sal_ym = 'YYYY-MM'). مش بيدخل قائمة الدخل (الرواتب داخلة من المسير).
alter table public.bank_expenses add column if not exists sal_ym text check (sal_ym is null or sal_ym ~ '^\d{4}-\d{2}$');
alter table public.bank_expenses drop constraint if exists bank_expenses_t_check;
alter table public.bank_expenses add constraint bank_expenses_t_check check (t in ('food','petty','liab','sal'));
alter table public.bank_expenses drop constraint if exists bank_expenses_sal_chk;
alter table public.bank_expenses add constraint bank_expenses_sal_chk check (t = 'sal' or sal_ym is null);

create or replace function public.bank_guard()
 returns trigger language plpgsql security definer set search_path to 'public'
as $function$
declare fp text; fnm text; bk boolean;
begin
  if public.my_role() is distinct from 'admin' then
    bk := public.my_role() = 'owner' and coalesce(public.my_bank(), false);
    if tg_op = 'INSERT' then
      if not bk then new.t := null; new.cl := null; new.liab_id := null; new.sal_ym := null; end if;
      new.approved := false; new.approved_by := null; new.approved_at := null;
      new.created_by := auth.uid(); new.created_at := now();
    elsif old.approved then
      fp := new.file_path; fnm := new.file_name;
      new := old;
      if old.file_path is null then new.file_path := fp; new.file_name := fnm; end if;
    else
      if not bk then new.t := old.t; new.cl := old.cl; new.liab_id := old.liab_id; new.sal_ym := old.sal_ym; end if;
      new.approved := old.approved; new.approved_by := old.approved_by;
      new.approved_at := old.approved_at; new.created_by := old.created_by; new.created_at := old.created_at;
    end if;
  else
    if new.approved and (tg_op = 'INSERT' or not old.approved) then new.approved_by := auth.uid(); new.approved_at := now(); end if;
    if not new.approved then new.approved_by := null; new.approved_at := null; end if;
    if tg_op = 'UPDATE' then new.created_by := old.created_by; new.created_at := old.created_at; end if;
  end if;
  new.updated_by := auth.uid(); new.updated_at := now();
  return new;
end $function$;
