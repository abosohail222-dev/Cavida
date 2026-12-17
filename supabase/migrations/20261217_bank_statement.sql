-- آخر كشف حساب بنكي مرفوع للمطابقة: صف واحد، يشوفه الأدمن واللي معاه صلاحية المصروفات البنكية، والأدمن بس يرفع أو يمسح
create table if not exists public.bank_statement (
  id int primary key default 1 check (id = 1),
  data jsonb not null,
  uploader text,
  uploaded_at timestamptz not null default now()
);
alter table public.bank_statement enable row level security;
create policy bst_select on public.bank_statement for select using (public.my_role() = 'admin' or public.my_bank());
create policy bst_write on public.bank_statement for all using (public.my_role() = 'admin') with check (public.my_role() = 'admin');
grant select, insert, update, delete on public.bank_statement to authenticated;
