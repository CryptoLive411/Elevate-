-- Drop the existing check constraint on posts.kind
ALTER TABLE public.posts DROP CONSTRAINT IF EXISTS posts_kind_check;

-- Add updated check constraint with new kinds
ALTER TABLE public.posts ADD CONSTRAINT posts_kind_check 
CHECK (kind IN ('highlight', 'update', 'achievement', 'question', 'announcement', 'reel', 'commitment'));