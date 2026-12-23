create table if not exists public.lumen_events (
    id           uuid primary key,
    install_id   text not null,
    name         text not null,
    screen       text,
    occurred_at  timestamptz not null,
    app_version  text,
    os_version   text,
    received_at  timestamptz not null default now()
);

create index if not exists lumen_events_install_id_idx on public.lumen_events (install_id);
create index if not exists lumen_events_occurred_at_idx on public.lumen_events (occurred_at);

alter table public.lumen_events enable row level security;

-- Apps (anon / publishable key) can only insert. No select, update or delete.
grant insert on public.lumen_events to anon;

drop policy if exists "apps can insert events" on public.lumen_events;
create policy "apps can insert events"
    on public.lumen_events
    for insert
    to anon
    with check (true);

-- "Delete my data": runs with elevated rights but only deletes one install ID.
create or replace function public.lumen_delete_install_data(p_install_id text)
returns void
language sql
security definer
set search_path = public
as $$
    delete from public.lumen_events where install_id = p_install_id;
$$;

revoke all on function public.lumen_delete_install_data(text) from public;
grant execute on function public.lumen_delete_install_data(text) to anon;
