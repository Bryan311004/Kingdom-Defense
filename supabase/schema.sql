-- Ejecutar en Supabase > SQL Editor (una vez).
create table if not exists public.puntuaciones (
  id bigint generated always as identity primary key,
  nombre varchar(24) not null check (char_length(trim(nombre)) between 1 and 24),
  puntuacion integer not null check (puntuacion between 0 and 100000),
  ronda smallint not null check (ronda between 1 and 30),
  vida smallint not null check (vida between 0 and 50),
  victoria boolean not null default false,
  creado_en timestamptz not null default now()
);
create index if not exists puntuaciones_top_idx on public.puntuaciones(puntuacion desc, creado_en asc);
alter table public.puntuaciones enable row level security;
-- Sin políticas para anon/authenticated: solo la función de servidor usa la clave privada.
revoke all on public.puntuaciones from anon, authenticated;
revoke all on sequence public.puntuaciones_id_seq from anon, authenticated;
