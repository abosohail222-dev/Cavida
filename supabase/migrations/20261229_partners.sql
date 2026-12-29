-- جاري الشركاء: نوع 'own' في المصروفات البنكية (اسم الشريك في cl)، وجدول تمويل الشركاء (الأدمن بس يكتب، الأدمن والملاك يقروا)
alter table public.bank_expenses drop constraint if exists bank_expenses_t_check;
alter table public.bank_expenses add constraint bank_expenses_t_check check (t in ('food','petty','liab','sal','own'));
create table if not exists public.partner_funds (
  id bigserial primary key,
  partner text not null,
  d date not null,
  amount numeric(14,2) not null check (amount > 0),
  note text,
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now()
);
alter table public.partner_funds enable row level security;
create policy pf_select on public.partner_funds for select using (public.my_role() in ('admin','owner'));
create policy pf_write on public.partner_funds for all using (public.my_role() = 'admin') with check (public.my_role() = 'admin');
grant select, insert, update, delete on public.partner_funds to authenticated;
grant usage, select on sequence public.partner_funds_id_seq to authenticated;
