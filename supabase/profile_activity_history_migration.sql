begin;

alter table public.activity_participants
  add column if not exists user_id uuid references auth.users(id) on delete cascade,
  add column if not exists activity_location text not null default '',
  add column if not exists activity_date date not null default current_date;

alter table public.activity_participants
  drop constraint if exists activity_participants_unique_member;

alter table public.activity_participants
  add constraint activity_participants_unique_member unique (activity_title, user_id);

create index if not exists idx_activity_participants_user_date
  on public.activity_participants (user_id, activity_date desc);

commit;
