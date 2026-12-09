alter table public.liabilities add column if not exists kind text not null default 'loan';
alter table public.liabilities drop constraint if exists liabilities_kind_chk;
alter table public.liabilities add constraint liabilities_kind_chk check (kind in ('loan','sup'));
