-- Add scorecard_id column to universities for deduplication during import
ALTER TABLE public.universities 
ADD COLUMN IF NOT EXISTS scorecard_id TEXT UNIQUE;

-- Add state_abbr for easier filtering
ALTER TABLE public.universities 
ADD COLUMN IF NOT EXISTS state_abbr TEXT;

-- Add more fields for comprehensive university data
ALTER TABLE public.universities 
ADD COLUMN IF NOT EXISTS avg_sat INTEGER,
ADD COLUMN IF NOT EXISTS avg_act INTEGER,
ADD COLUMN IF NOT EXISTS room_and_board INTEGER,
ADD COLUMN IF NOT EXISTS is_public BOOLEAN DEFAULT true,
ADD COLUMN IF NOT EXISTS is_hbcu BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS has_soccer_program BOOLEAN DEFAULT true;

-- Create index on scorecard_id for faster upserts
CREATE INDEX IF NOT EXISTS idx_universities_scorecard_id ON public.universities(scorecard_id);

-- Create index on state for filtering
CREATE INDEX IF NOT EXISTS idx_universities_state ON public.universities(state);
CREATE INDEX IF NOT EXISTS idx_universities_division ON public.universities(division);