-- نقل الموظفين بين الفروع (زي Fal): تاريخ النقل في employees.transfers، وطلبات المسؤول ('st':'p') بتستنى اعتماد الأدمن
alter table public.employees add column if not exists transfers jsonb not null default '[]'::jsonb;

create or replace function public.emp_guard()
returns trigger language plpgsql security definer set search_path to 'public' as $function$
declare pend jsonb;
begin
  if public.my_role() is distinct from 'admin' then
    pend := coalesce((select jsonb_agg(x) from jsonb_array_elements(coalesce(new.transfers,'[]'::jsonb)) x where x->>'st' = 'p'), '[]'::jsonb);
    if tg_op = 'INSERT' then
      new.approved := null; new.code := null; new.user_id := null;
      new.transfers := pend;
    else
      new.approved := old.approved; new.code := old.code; new.user_id := old.user_id;
      new.transfers := coalesce((select jsonb_agg(x) from jsonb_array_elements(coalesce(old.transfers,'[]'::jsonb)) x where coalesce(x->>'st','') <> 'p'), '[]'::jsonb) || pend;
    end if;
  end if;
  new.updated_at := now();
  return new;
end $function$;

-- أسامي كل الفروع (للأدمن والملاك والمسؤولين) علشان المسؤول يختار الفرع اللي هينقل له
create or replace function public.branch_names()
returns table(id uuid, name text, sort int) language sql stable security definer set search_path to 'public' as $$
  select b.id, b.name, b.sort from public.branches b
  where public.my_role() in ('admin','owner','manager') order by b.sort
$$;
grant execute on function public.branch_names() to authenticated;
