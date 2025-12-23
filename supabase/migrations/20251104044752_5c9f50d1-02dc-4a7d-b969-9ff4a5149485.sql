-- Create role enum
create type public.app_role as enum ('player', 'mentor', 'coach', 'admin');

-- User roles table
create table public.user_roles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  role app_role not null default 'player',
  unique (user_id, role)
);

alter table public.user_roles enable row level security;

-- Security definer function to check roles
create or replace function public.has_role(_user_id uuid, _role app_role)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_roles
    where user_id = _user_id and role = _role
  )
$$;

-- Profiles table
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  username text unique,
  country text,
  position text,
  gpa numeric(3,2),
  graduation_year int,
  bio text,
  avatar_url text,
  is_verified boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table public.profiles enable row level security;

create policy "Public profiles viewable by everyone"
  on public.profiles for select
  using (true);

create policy "Users can update own profile"
  on public.profiles for update
  using (auth.uid() = id);

create policy "Users can insert own profile"
  on public.profiles for insert
  with check (auth.uid() = id);

-- Posts table (highlights, questions, updates)
create table public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid references public.profiles(id) on delete cascade not null,
  kind text check (kind in ('highlight', 'question', 'update')) not null,
  text text,
  media_url text,
  thumb_url text,
  visibility text check (visibility in ('public', 'followers')) default 'public',
  created_at timestamptz default now()
);

alter table public.posts enable row level security;

create policy "Public posts viewable by everyone"
  on public.posts for select
  using (visibility = 'public' or author_id = auth.uid());

create policy "Users can insert own posts"
  on public.posts for insert
  with check (auth.uid() = author_id);

create policy "Users can update own posts"
  on public.posts for update
  using (auth.uid() = author_id);

create policy "Users can delete own posts"
  on public.posts for delete
  using (auth.uid() = author_id);

-- Post likes
create table public.post_likes (
  post_id uuid references public.posts(id) on delete cascade not null,
  user_id uuid references public.profiles(id) on delete cascade not null,
  created_at timestamptz default now(),
  primary key (post_id, user_id)
);

alter table public.post_likes enable row level security;

create policy "Likes viewable by everyone"
  on public.post_likes for select
  using (true);

create policy "Users can insert own likes"
  on public.post_likes for insert
  with check (auth.uid() = user_id);

create policy "Users can delete own likes"
  on public.post_likes for delete
  using (auth.uid() = user_id);

-- Post comments
create table public.post_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid references public.posts(id) on delete cascade not null,
  author_id uuid references public.profiles(id) on delete cascade not null,
  text text not null,
  created_at timestamptz default now()
);

alter table public.post_comments enable row level security;

create policy "Comments viewable by everyone"
  on public.post_comments for select
  using (true);

create policy "Users can insert comments"
  on public.post_comments for insert
  with check (auth.uid() = author_id);

create policy "Users can update own comments"
  on public.post_comments for update
  using (auth.uid() = author_id);

create policy "Users can delete own comments"
  on public.post_comments for delete
  using (auth.uid() = author_id);

-- Mentor offerings
create table public.offerings (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid references public.profiles(id) on delete cascade not null,
  title text not null,
  kind text check (kind in ('call', 'highlight_review', 'qna')) not null,
  price_cents int not null,
  duration_min int,
  description text,
  is_active boolean default true,
  created_at timestamptz default now()
);

alter table public.offerings enable row level security;

create policy "Offerings viewable by everyone"
  on public.offerings for select
  using (is_active = true);

create policy "Mentors can manage own offerings"
  on public.offerings for all
  using (auth.uid() = mentor_id)
  with check (auth.uid() = mentor_id);

-- Bookings
create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  offering_id uuid references public.offerings(id) on delete cascade not null,
  buyer_id uuid references public.profiles(id) on delete cascade not null,
  mentor_id uuid references public.profiles(id) on delete cascade not null,
  status text check (status in ('pending', 'paid', 'completed', 'refunded', 'cancelled')) default 'pending',
  scheduled_at timestamptz,
  notes text,
  stripe_payment_intent text,
  stripe_transfer_id text,
  created_at timestamptz default now()
);

alter table public.bookings enable row level security;

create policy "Users can view own bookings"
  on public.bookings for select
  using (auth.uid() = buyer_id or auth.uid() = mentor_id);

create policy "Users can create bookings"
  on public.bookings for insert
  with check (auth.uid() = buyer_id);

-- Messages and threads
create table public.threads (
  id uuid primary key default gen_random_uuid(),
  user_a_id uuid references public.profiles(id) on delete cascade not null,
  user_b_id uuid references public.profiles(id) on delete cascade not null,
  created_at timestamptz default now(),
  unique (user_a_id, user_b_id)
);

alter table public.threads enable row level security;

create policy "Users can view own threads"
  on public.threads for select
  using (auth.uid() = user_a_id or auth.uid() = user_b_id);

create policy "Users can create threads"
  on public.threads for insert
  with check (auth.uid() = user_a_id or auth.uid() = user_b_id);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid references public.threads(id) on delete cascade not null,
  sender_id uuid references public.profiles(id) on delete cascade not null,
  text text,
  media_url text,
  created_at timestamptz default now()
);

alter table public.messages enable row level security;

create policy "Thread participants can view messages"
  on public.messages for select
  using (
    exists (
      select 1 from public.threads
      where threads.id = messages.thread_id
      and (threads.user_a_id = auth.uid() or threads.user_b_id = auth.uid())
    )
  );

create policy "Users can send messages in their threads"
  on public.messages for insert
  with check (
    auth.uid() = sender_id and
    exists (
      select 1 from public.threads
      where threads.id = messages.thread_id
      and (threads.user_a_id = auth.uid() or threads.user_b_id = auth.uid())
    )
  );

-- Trigger to auto-create profile on signup
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, username)
  values (
    new.id,
    new.raw_user_meta_data->>'full_name',
    new.raw_user_meta_data->>'username'
  );
  
  insert into public.user_roles (user_id, role)
  values (new.id, 'player');
  
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- Enable realtime for messages
alter publication supabase_realtime add table public.messages;