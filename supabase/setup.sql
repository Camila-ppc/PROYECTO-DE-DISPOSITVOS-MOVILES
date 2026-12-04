-- UCB Perdidos: base compartida (pegar en Supabase -> SQL Editor -> Run)
-- Es una configuración de DEMO: cualquiera con la clave puede leer y escribir.

create table if not exists items (
  id text primary key,
  data jsonb not null,
  updated_at timestamptz not null default now()
);

alter table items enable row level security;

drop policy if exists "demo leer" on items;
drop policy if exists "demo insertar" on items;
drop policy if exists "demo actualizar" on items;

create policy "demo leer" on items for select using (true);
create policy "demo insertar" on items for insert with check (true);
create policy "demo actualizar" on items for update using (true) with check (true);

-- Bucket público para las fotos
insert into storage.buckets (id, name, public)
values ('fotos', 'fotos', true)
on conflict (id) do nothing;

drop policy if exists "demo subir fotos" on storage.objects;
drop policy if exists "demo ver fotos" on storage.objects;

create policy "demo subir fotos" on storage.objects
  for insert to anon with check (bucket_id = 'fotos');
create policy "demo ver fotos" on storage.objects
  for select to anon using (bucket_id = 'fotos');
