-- نوع فاتورة المصروف البنكي: ضريبية (hi و nv=false) / عادية بدون ضريبة (hi و nv=true) / بدون فاتورة (hi=false)
alter table public.bank_expenses add column if not exists nv boolean not null default false;
