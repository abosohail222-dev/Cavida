-- بيانات الموظفين: مسؤول الفرع يضيف ويعدّل ويحذف موظفين فروعه بس + تاريخ بداية العمل ورصيد الإجازة
alter table public.employees add column if not exists start_date date;
alter table public.employees add column if not exists leave_taken numeric not null default 0;
drop policy if exists emp_mgr on public.employees;
create policy emp_mgr on public.employees for all to authenticated
  using (public.my_role() = 'manager' and branch_id = any(public.my_branches()))
  with check (public.my_role() = 'manager' and branch_id = any(public.my_branches()));
