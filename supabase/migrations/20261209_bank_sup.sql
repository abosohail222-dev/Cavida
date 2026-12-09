-- اسم المورد في المصروفات البنكية منفصل عن البيان
alter table public.bank_expenses add column if not exists sup text;
