-- المدفوع من الالتزام قبل تسجيله في الداشبورد
alter table public.liabilities add column if not exists paid0 numeric(14,2) not null default 0 check (paid0 >= 0);
