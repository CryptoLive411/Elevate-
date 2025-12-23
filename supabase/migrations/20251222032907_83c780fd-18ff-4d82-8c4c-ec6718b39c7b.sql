-- Drop the name-only unique constraint as it's too restrictive
-- (there can be multiple schools with same name in different states)
ALTER TABLE public.universities DROP CONSTRAINT IF EXISTS universities_name_unique;

-- Add composite unique constraint on name + state instead
-- (This allows universities to be unique per state)
ALTER TABLE public.universities 
ADD CONSTRAINT universities_name_state_unique UNIQUE (name, state);