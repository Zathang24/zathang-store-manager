-- Migration: 002_create_profiles_table.sql
-- Description: Create profiles table for extended user information
-- Author: Zathang Store Manager
-- Date: 2025-09-15

-- Create profiles table for extended user information
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  business_name VARCHAR(255),
  business_type VARCHAR(100),
  business_address TEXT,
  business_phone VARCHAR(20),
  business_email VARCHAR(255),
  tax_number VARCHAR(50),
  website_url TEXT,
  social_media JSONB DEFAULT '{}',
  preferences JSONB DEFAULT '{}',
  timezone VARCHAR(50) DEFAULT 'UTC',
  language VARCHAR(10) DEFAULT 'en',
  currency VARCHAR(3) DEFAULT 'USD',
  date_format VARCHAR(20) DEFAULT 'YYYY-MM-DD',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT unique_user_profile UNIQUE(user_id),
  CONSTRAINT valid_business_email CHECK (business_email IS NULL OR business_email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'),
  CONSTRAINT valid_currency CHECK (currency IN ('USD', 'EUR', 'GBP', 'INR', 'JPY', 'CAD', 'AUD')),
  CONSTRAINT valid_language CHECK (language IN ('en', 'es', 'fr', 'de', 'it', 'pt', 'hi', 'zh', 'ja', 'ko'))
);

-- Enable Row Level Security
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_profiles_user_id ON public.profiles(user_id);
CREATE INDEX idx_profiles_business_name ON public.profiles(business_name);
CREATE INDEX idx_profiles_business_type ON public.profiles(business_type);
CREATE INDEX idx_profiles_created_at ON public.profiles(created_at);

-- Create trigger for profiles table
CREATE TRIGGER update_profiles_updated_at 
  BEFORE UPDATE ON public.profiles 
  FOR EACH ROW 
  EXECUTE FUNCTION update_updated_at_column();

-- RLS Policies for profiles table

-- Policy: Users can view their own profile
CREATE POLICY "Users can view own profile" ON public.profiles
  FOR SELECT
  USING (user_id = auth.uid());

-- Policy: Users can update their own profile
CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Policy: Users can insert their own profile
CREATE POLICY "Users can insert own profile" ON public.profiles
  FOR INSERT
  WITH CHECK (user_id = auth.uid());

-- Policy: Admins can view all profiles
CREATE POLICY "Admins can view all profiles" ON public.profiles
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id = auth.uid() 
      AND role = 'admin' 
      AND is_active = true
    )
  );

-- Policy: Admins can update any profile
CREATE POLICY "Admins can update any profile" ON public.profiles
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users 
      WHERE id = auth.uid() 
      AND role = 'admin' 
      AND is_active = true
    )
  );

-- Function to create default profile for new users
CREATE OR REPLACE FUNCTION public.create_default_profile()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (user_id)
  VALUES (NEW.id);
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to create default profile when user is created
CREATE TRIGGER on_user_created_create_profile
  AFTER INSERT ON public.users
  FOR EACH ROW
  EXECUTE FUNCTION public.create_default_profile();

-- Comments
COMMENT ON TABLE public.profiles IS 'Extended user profiles for business information and preferences';
COMMENT ON COLUMN public.profiles.social_media IS 'JSON object containing social media links';
COMMENT ON COLUMN public.profiles.preferences IS 'JSON object containing user preferences';
COMMENT ON COLUMN public.profiles.timezone IS 'User timezone for proper date/time display';
COMMENT ON COLUMN public.profiles.currency IS 'Default currency for the user/business';
