-- بيانات الموظفين: مسؤول الفرع يضيف ويعدّل موظفين فروعه (من غير حذف مباشر) + تاريخ بداية العمل والإجازة + اعتماد الأدمن لتعديلات المسؤولين
alter table public.employees add column if not exists start_date date;
alter table public.employees add column if not exists leave_taken numeric not null default 0;
alter table public.employees add column if not exists approved jsonb;   -- آخر نسخة اعتمدها الأدمن
alter table public.employees add column if not exists del_req boolean not null default false; -- المسؤول طالب حذف

update public.employees set approved = jsonb_build_object('n',coalesce(name,''),'t',coalesce(title,''),'bid',coalesce(branch_id::text,''),
  'h',coalesce(hours::text,''),'gs',coalesce(gross::text,''),'bs',coalesce(basic::text,''),'sd',coalesce(start_date::text,''))
 where approved is null;

drop policy if exists emp_mgr on public.employees;
drop policy if exists emp_mgr_ins on public.employees;
drop policy if exists emp_mgr_upd on public.employees;
create policy emp_mgr_ins on public.employees for insert to authenticated
  with check (public.my_role() = 'manager' and branch_id = any(public.my_branches()));
create policy emp_mgr_upd on public.employees for update to authenticated
  using (public.my_role() = 'manager' and branch_id = any(public.my_branches()))
  with check (public.my_role() = 'manager' and branch_id = any(public.my_branches()));

create or replace function public.emp_guard() returns trigger
 language plpgsql security definer set search_path to 'public' as $$
begin
  if public.my_role() is distinct from 'admin' then
    if tg_op = 'INSERT' then
      new.approved := null; new.code := null; new.user_id := null;
    else
      new.approved := old.approved; new.code := old.code; new.user_id := old.user_id;
    end if;
  end if;
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists emp_guard_trg on public.employees;
create trigger emp_guard_trg before insert or update on public.employees for each row execute function public.emp_guard();
