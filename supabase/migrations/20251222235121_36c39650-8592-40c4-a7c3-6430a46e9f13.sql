-- Add column to store multiple clip URLs for multi-clip reels
ALTER TABLE public.posts ADD COLUMN IF NOT EXISTS clip_urls TEXT[] DEFAULT NULL;

-- Add column to store clip metadata (trim points, durations)
ALTER TABLE public.posts ADD COLUMN IF NOT EXISTS clip_metadata JSONB DEFAULT NULL;

COMMENT ON COLUMN public.posts.clip_urls IS 'Array of video URLs for multi-clip reels';
COMMENT ON COLUMN public.posts.clip_metadata IS 'Metadata for each clip including trim points and duration';