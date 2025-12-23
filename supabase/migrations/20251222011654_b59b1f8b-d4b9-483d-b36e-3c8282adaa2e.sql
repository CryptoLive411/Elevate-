-- Create mentor earnings ledger for proper tracking
CREATE TABLE IF NOT EXISTS public.mentor_earnings_ledger (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  mentor_id UUID NOT NULL,
  booking_id UUID REFERENCES public.bookings(id) ON DELETE SET NULL,
  amount_cents INTEGER NOT NULL,
  fee_cents INTEGER NOT NULL DEFAULT 0,
  net_amount_cents INTEGER GENERATED ALWAYS AS (amount_cents - fee_cents) STORED,
  source_type TEXT NOT NULL DEFAULT 'booking',
  status TEXT NOT NULL DEFAULT 'pending',
  paid_out_at TIMESTAMPTZ,
  stripe_transfer_id TEXT,
  description TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Create indexes for efficient queries
CREATE INDEX idx_mentor_earnings_ledger_mentor_id ON public.mentor_earnings_ledger(mentor_id);
CREATE INDEX idx_mentor_earnings_ledger_created_at ON public.mentor_earnings_ledger(mentor_id, created_at DESC);
CREATE INDEX idx_mentor_earnings_ledger_status ON public.mentor_earnings_ledger(mentor_id, status);

-- Enable RLS
ALTER TABLE public.mentor_earnings_ledger ENABLE ROW LEVEL SECURITY;

-- Mentors can view their own earnings
CREATE POLICY "Mentors can view their own earnings" 
ON public.mentor_earnings_ledger 
FOR SELECT 
USING (auth.uid() = mentor_id);

-- Mentors can insert their own earnings
CREATE POLICY "Mentors can insert their own earnings" 
ON public.mentor_earnings_ledger 
FOR INSERT 
WITH CHECK (auth.uid() = mentor_id);

-- Add indexes for bookings table for better mentor queries
CREATE INDEX IF NOT EXISTS idx_bookings_mentor_scheduled ON public.bookings(mentor_id, scheduled_at DESC);
CREATE INDEX IF NOT EXISTS idx_bookings_mentor_status ON public.bookings(mentor_id, status);

-- Add index for mentor_reviews
CREATE INDEX IF NOT EXISTS idx_mentor_reviews_mentor_id ON public.mentor_reviews(mentor_id, created_at DESC);