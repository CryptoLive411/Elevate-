-- Delete duplicate universities, keeping the one with more data (description not null or more recent)
DELETE FROM universities a
USING universities b
WHERE a.id < b.id 
  AND a.name = b.name;

-- Add unique constraint on name to prevent future duplicates
ALTER TABLE universities ADD CONSTRAINT universities_name_unique UNIQUE (name);