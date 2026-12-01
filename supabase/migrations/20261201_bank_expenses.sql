-- Cavida: المصروفات البنكية في جدول مستقل بصلاحيات دقيقة
-- مالك عليه علامة «صرف بنكي» يقدر يضيف ويعدّل ويمسح المصروفات البنكية لكل الفروع قبل الاعتماد بس.
-- الأدمن بيحدد النوع والتصنيف وبيعتمد. الملاك بيشوفوا كله، ومسؤول الفرع بيشوف مصروفات فرعه بس.

alter table public.profiles add column if not exists bank_entry boolean not null default false;

create or replace function public.my_bank() returns boolean
language sql stable security definer set search_path = public as
$$ select coalesce((select bank_entry and role in ('admin','owner') from public.profiles where id = auth.uid()), false) $$;

create table if not exists public.bank_expenses (
  id          bigserial primary key,
  branch_id   uuid not null references public.branches(id),
  d           date not null,
  ds          text not null default '',
  amount      numeric not null default 0,
  hi          boolean not null default false,
  inv_no      text,
  tax         numeric,
  file_path   text,
  file_name   text,
  t           text check (t in ('food','petty')),
  cl          text,
  approved    boolean not null default false,
  approved_by uuid,
  approved_at timestamptz,
  created_by  uuid default auth.uid(),
  created_at  timestamptz not null default now(),
  updated_by  uuid,
  updated_at  timestamptz not null default now()
);
create index if not exists bank_expenses_d on public.bank_expenses (d);
alter table public.bank_expenses enable row level security;

drop policy if exists bk_select on public.bank_expenses;
create policy bk_select on public.bank_expenses for select to authenticated
  using (public.my_role() in ('admin','owner') or (public.my_role() = 'manager' and branch_id = public.my_branch()));
drop policy if exists bk_insert on public.bank_expenses;
create policy bk_insert on public.bank_expenses for insert to authenticated
  with check (public.my_role() = 'admin' or (public.my_bank() and approved = false));
drop policy if exists bk_update on public.bank_expenses;
create policy bk_update on public.bank_expenses for update to authenticated
  using (public.my_role() = 'admin' or (public.my_bank() and approved = false))
  with check (public.my_role() = 'admin' or (public.my_bank() and approved = false));
drop policy if exists bk_delete on public.bank_expenses;
create policy bk_delete on public.bank_expenses for delete to authenticated
  using (public.my_role() = 'admin' or (public.my_bank() and approved = false));

-- غير الأدمن مايقدرش يغيّر النوع ولا التصنيف ولا الاعتماد
create or replace function public.bank_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if public.my_role() is distinct from 'admin' then
    if tg_op = 'INSERT' then
      new.t := null; new.cl := null; new.approved := false; new.approved_by := null; new.approved_at := null;
      new.created_by := auth.uid(); new.created_at := now();
    else
      new.t := old.t; new.cl := old.cl; new.approved := old.approved; new.approved_by := old.approved_by;
      new.approved_at := old.approved_at; new.created_by := old.created_by; new.created_at := old.created_at;
    end if;
  else
    if new.approved and (tg_op = 'INSERT' or not old.approved) then new.approved_by := auth.uid(); new.approved_at := now(); end if;
    if not new.approved then new.approved_by := null; new.approved_at := null; end if;
    if tg_op = 'UPDATE' then new.created_by := old.created_by; new.created_at := old.created_at; end if;
  end if;
  new.updated_by := auth.uid(); new.updated_at := now();
  return new;
end $$;
drop trigger if exists bank_guard on public.bank_expenses;
create trigger bank_guard before insert or update on public.bank_expenses
  for each row execute function public.bank_guard();

-- سجل العمليات
create or replace function public.bank_audit() returns trigger
language plpgsql security definer set search_path = public as $$
declare em text; r public.bank_expenses;
begin
  if tg_op = 'DELETE' then r := old; else r := new; end if;
  select email into em from public.profiles where id = auth.uid();
  insert into public.audit_log (user_id, email, branch_id, action, target, detail)
  values (auth.uid(), em, r.branch_id, 'bank_' || lower(tg_op), to_char(r.d, 'YYYY-MM'),
          jsonb_build_object('id', r.id, 'ds', r.ds, 'amount', r.amount, 'approved', r.approved, 'cl', r.cl));
  return r;
end $$;
drop trigger if exists bank_audit on public.bank_expenses;
create trigger bank_audit after insert or update or delete on public.bank_expenses
  for each row execute function public.bank_audit();

grant select, insert, update, delete on public.bank_expenses to authenticated;
grant usage, select on sequence public.bank_expenses_id_seq to authenticated;
revoke all on public.bank_expenses from anon;
revoke execute on function public.my_bank() from public, anon;
grant execute on function public.my_bank() to authenticated;

-- مرفقات المصروفات البنكية: invoices/bank/<branch_id>/<file>
drop policy if exists bank_files_select on storage.objects;
create policy bank_files_select on storage.objects for select to authenticated
  using (bucket_id = 'invoices' and (storage.foldername(name))[1] = 'bank'
         and (public.my_role() in ('admin','owner')
              or (public.my_role() = 'manager' and (storage.foldername(name))[2] = public.my_branch()::text)));
drop policy if exists bank_files_insert on storage.objects;
create policy bank_files_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'invoices' and (storage.foldername(name))[1] = 'bank' and (public.my_role() = 'admin' or public.my_bank()));
drop policy if exists bank_files_update on storage.objects;
create policy bank_files_update on storage.objects for update to authenticated
  using (bucket_id = 'invoices' and (storage.foldername(name))[1] = 'bank' and (public.my_role() = 'admin' or public.my_bank()));
drop policy if exists bank_files_delete on storage.objects;
create policy bank_files_delete on storage.objects for delete to authenticated
  using (bucket_id = 'invoices' and (storage.foldername(name))[1] = 'bank' and (public.my_role() = 'admin' or public.my_bank()));
