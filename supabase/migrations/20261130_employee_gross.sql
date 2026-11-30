-- Cavida: الراتب الإجمالي للموظف (الأساسي = الإجمالي - 500)
alter table public.employees add column if not exists gross numeric;
