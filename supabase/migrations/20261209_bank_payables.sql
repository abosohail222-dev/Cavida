-- فواتير الموردين الآجلة في المصروفات البنكية: حالة الدفع واسم المورد وتاريخ السداد
alter table public.bank_expenses add column if not exists pay text not null default 'paid';
alter table public.bank_expenses drop constraint if exists bank_expenses_pay_chk;
alter table public.bank_expenses add constraint bank_expenses_pay_chk check (pay in ('paid','due'));
alter table public.bank_expenses add column if not exists sup text;
alter table public.bank_expenses add column if not exists paid_at date;
