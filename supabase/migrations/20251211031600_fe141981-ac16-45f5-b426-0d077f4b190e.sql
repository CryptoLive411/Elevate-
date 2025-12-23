-- Add read receipts and message status tracking
ALTER TABLE public.messages 
ADD COLUMN IF NOT EXISTS status text DEFAULT 'sent',
ADD COLUMN IF NOT EXISTS read_at timestamp with time zone,
ADD COLUMN IF NOT EXISTS delivered_at timestamp with time zone;

-- Add typing indicator support and thread metadata
ALTER TABLE public.threads
ADD COLUMN IF NOT EXISTS last_message_id uuid,
ADD COLUMN IF NOT EXISTS last_message_at timestamp with time zone,
ADD COLUMN IF NOT EXISTS last_message_text text,
ADD COLUMN IF NOT EXISTS user_a_unread_count integer DEFAULT 0,
ADD COLUMN IF NOT EXISTS user_b_unread_count integer DEFAULT 0;

-- Create typing indicators table
CREATE TABLE IF NOT EXISTS public.typing_indicators (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  thread_id uuid NOT NULL REFERENCES threads(id) ON DELETE CASCADE,
  user_id uuid NOT NULL,
  started_at timestamp with time zone DEFAULT now(),
  UNIQUE(thread_id, user_id)
);

-- Enable RLS on typing_indicators
ALTER TABLE public.typing_indicators ENABLE ROW LEVEL SECURITY;

-- Typing indicator policies
CREATE POLICY "Users can see typing in their threads"
ON public.typing_indicators
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM threads
    WHERE threads.id = typing_indicators.thread_id
    AND (threads.user_a_id = auth.uid() OR threads.user_b_id = auth.uid())
  )
);

CREATE POLICY "Users can manage own typing status"
ON public.typing_indicators
FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Enable realtime for typing_indicators
ALTER PUBLICATION supabase_realtime ADD TABLE public.typing_indicators;

-- Function to update thread metadata when a message is sent
CREATE OR REPLACE FUNCTION public.update_thread_on_message()
RETURNS TRIGGER AS $$
DECLARE
  other_user_id uuid;
BEGIN
  UPDATE public.threads
  SET 
    last_message_id = NEW.id,
    last_message_at = NEW.created_at,
    last_message_text = NEW.text
  WHERE id = NEW.thread_id;

  SELECT 
    CASE 
      WHEN user_a_id = NEW.sender_id THEN user_b_id
      ELSE user_a_id
    END INTO other_user_id
  FROM public.threads WHERE id = NEW.thread_id;

  IF other_user_id IS NOT NULL THEN
    UPDATE public.threads
    SET 
      user_a_unread_count = CASE WHEN user_a_id = other_user_id THEN user_a_unread_count + 1 ELSE user_a_unread_count END,
      user_b_unread_count = CASE WHEN user_b_id = other_user_id THEN user_b_unread_count + 1 ELSE user_b_unread_count END
    WHERE id = NEW.thread_id;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS on_message_created ON public.messages;
CREATE TRIGGER on_message_created
  AFTER INSERT ON public.messages
  FOR EACH ROW
  EXECUTE FUNCTION public.update_thread_on_message();