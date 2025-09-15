-- Migration: 003_create_shops_table.sql
-- Description: Create shops table for multi-tenant store management
-- Author: Zathang Store Manager
-- Date: 2025-09-15

-- Create shops table for multi-tenant architecture
CREATE TABLE IF NOT EXISTS public.shops (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  slug VARCHAR(100) UNIQUE NOT NULL,
  description TEXT,
  logo_url TEXT,
  cover_image_url TEXT,
  address TEXT,
  city VARCHAR(100),
  state VARCHAR(100),
  country VARCHAR(100) DEFAULT 'US',
  postal_code VARCHAR(20),
  phone VARCHAR(20),
  email VARCHAR(255),
  website_url TEXT,
  social_media JSONB DEFAULT '{}',
  business_hours JSONB DEFAULT '{}',
  settings JSONB DEFAULT '{}',
  status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'inactive', 'suspended', 'pending')),
  subscription_plan VARCHAR(50) DEFAULT 'basic',
  subscription_expires_at TIMESTAMP WITH TIME ZONE,
  tax_settings JSONB DEFAULT '{}',
  currency VARCHAR(3) DEFAULT 'USD',
  timezone VARCHAR(50) DEFAULT 'UTC',
  is_public BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT valid_email CHECK (email IS NULL OR email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'),
  CONSTRAINT valid_slug CHECK (slug ~* '^[a-z0-9-]+$'),
  CONSTRAINT slug_length CHECK (LENGTH(slug) >= 3 AND LENGTH(slug) <= 100)
);

-- Create shop_members table for team management
CREATE TABLE IF NOT EXISTS public.shop_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_id UUID NOT NULL REFERENCES public.shops(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  role VARCHAR(50) NOT NULL DEFAULT 'employee' CHECK (role IN ('owner', 'admin', 'manager', 'employee', 'viewer')),
  permissions JSONB DEFAULT '{}',
  invited_by UUID REFERENCES public.users(id),
  invited_at TIMESTAMP WITH TIME ZONE,
  joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT unique_shop_user UNIQUE(shop_id, user_id)
);

-- Enable Row Level Security
ALTER TABLE public.shops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_members ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_shops_owner_id ON public.shops(owner_id);
CREATE INDEX idx_shops_slug ON public.shops(slug);
CREATE INDEX idx_shops_status ON public.shops(status);
CREATE INDEX idx_shops_is_public ON public.shops(is_public);
CREATE INDEX idx_shops_created_at ON public.shops(created_at);

CREATE INDEX idx_shop_members_shop_id ON public.shop_members(shop_id);
CREATE INDEX idx_shop_members_user_id ON public.shop_members(user_id);
CREATE INDEX idx_shop_members_role ON public.shop_members(role);
CREATE INDEX idx_shop_members_is_active ON public.shop_members(is_active);

-- Create triggers
CREATE TRIGGER update_shops_updated_at
  BEFORE UPDATE ON public.shops
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_shop_members_updated_at
  BEFORE UPDATE ON public.shop_members
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- COMPREHENSIVE RLS POLICIES FOR SHOPS TABLE

-- Policy 1: Shop owners can view their own shops
CREATE POLICY "Shop owners can view own shops" ON public.shops
  FOR SELECT
  USING (owner_id = auth.uid());

-- Policy 2: Shop members can view shops they belong to
CREATE POLICY "Shop members can view member shops" ON public.shops
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.shop_members sm
      WHERE sm.shop_id = shops.id
      AND sm.user_id = auth.uid()
      AND sm.is_active = true
    )
  );

-- Policy 3: Public can view public shops
CREATE POLICY "Public can view public shops" ON public.shops
  FOR SELECT
  USING (is_public = true AND status = 'active');

-- Policy 4: Shop owners can update their own shops
CREATE POLICY "Shop owners can update own shops" ON public.shops
  FOR UPDATE
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

-- Policy 5: Shop admins and managers can update shop details (except ownership)
CREATE POLICY "Shop admins can update shops" ON public.shops
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.shop_members sm
      WHERE sm.shop_id = shops.id
      AND sm.user_id = auth.uid()
      AND sm.role IN ('admin', 'manager')
      AND sm.is_active = true
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.shop_members sm
      WHERE sm.shop_id = shops.id
      AND sm.user_id = auth.uid()
      AND sm.role IN ('admin', 'manager')
      AND sm.is_active = true
    )
    -- Prevent changing owner_id by non-owners
    AND (owner_id = OLD.owner_id OR owner_id = auth.uid())
  );

-- Policy 6: Shop owners can insert new shops
CREATE POLICY "Shop owners can create shops" ON public.shops
  FOR INSERT
  WITH CHECK (owner_id = auth.uid());

-- Policy 7: Only shop owners can delete their shops
CREATE POLICY "Shop owners can delete own shops" ON public.shops
  FOR DELETE
  USING (owner_id = auth.uid());

-- Policy 8: Admins can view all shops (system admin)
CREATE POLICY "System admins can view all shops" ON public.shops
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid()
      AND u.role = 'admin'
      AND u.is_active = true
    )
  );

-- Policy 9: System admins can update any shop
CREATE POLICY "System admins can update any shop" ON public.shops
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid()
      AND u.role = 'admin'
      AND u.is_active = true
    )
  );

-- RLS POLICIES FOR SHOP_MEMBERS TABLE

-- Policy 1: Shop owners can view all members of their shops
CREATE POLICY "Shop owners can view shop members" ON public.shop_members
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.shops s
      WHERE s.id = shop_members.shop_id
      AND s.owner_id = auth.uid()
    )
  );

-- Policy 2: Shop admins can view shop members
CREATE POLICY "Shop admins can view members" ON public.shop_members
  FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.shop_members sm
      WHERE sm.shop_id = shop_members.shop_id
      AND sm.user_id = auth.uid()
      AND sm.role IN ('admin', 'manager')
      AND sm.is_active = true
    )
  );

-- Policy 3: Users can view their own membership records
CREATE POLICY "Users can view own memberships" ON public.shop_members
  FOR SELECT
  USING (user_id = auth.uid());

-- Policy 4: Shop owners can manage all shop members
CREATE POLICY "Shop owners can manage members" ON public.shop_members
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.shops s
      WHERE s.id = shop_members.shop_id
      AND s.owner_id = auth.uid()
    )
  );

-- Policy 5: Shop admins can manage members (except owners)
CREATE POLICY "Shop admins can manage non-owner members" ON public.shop_members
  FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.shop_members sm
      WHERE sm.shop_id = shop_members.shop_id
      AND sm.user_id = auth.uid()
      AND sm.role = 'admin'
      AND sm.is_active = true
    )
    AND shop_members.role != 'owner'
  );

-- Policy 6: Users can update their own membership status (like leaving)
CREATE POLICY "Users can update own membership" ON public.shop_members
  FOR UPDATE
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid() AND role = OLD.role); -- Prevent self role change

-- Function to automatically add shop owner as member
CREATE OR REPLACE FUNCTION public.add_shop_owner_as_member()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.shop_members (shop_id, user_id, role)
  VALUES (NEW.id, NEW.owner_id, 'owner');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to add shop owner as member automatically
CREATE TRIGGER on_shop_created_add_owner
  AFTER INSERT ON public.shops
  FOR EACH ROW
  EXECUTE FUNCTION public.add_shop_owner_as_member();

-- Function to generate unique slug
CREATE OR REPLACE FUNCTION public.generate_shop_slug(shop_name TEXT)
RETURNS TEXT AS $$
DECLARE
  base_slug TEXT;
  final_slug TEXT;
  counter INTEGER := 0;
BEGIN
  -- Create base slug from shop name
  base_slug := LOWER(REGEXP_REPLACE(TRIM(shop_name), '[^a-zA-Z0-9]+', '-', 'g'));
  base_slug := REGEXP_REPLACE(base_slug, '^-+|-+$', '', 'g');
  
  -- Ensure minimum length
  IF LENGTH(base_slug) < 3 THEN
    base_slug := base_slug || '-shop';
  END IF;
  
  final_slug := base_slug;
  
  -- Check for uniqueness and append counter if needed
  WHILE EXISTS (SELECT 1 FROM public.shops WHERE slug = final_slug) LOOP
    counter := counter + 1;
    final_slug := base_slug || '-' || counter;
  END LOOP;
  
  RETURN final_slug;
END;
$$ LANGUAGE plpgsql;

-- Comments
COMMENT ON TABLE public.shops IS 'Multi-tenant shops for store management';
COMMENT ON TABLE public.shop_members IS 'Shop team members and their roles';
COMMENT ON COLUMN public.shops.slug IS 'Unique URL-friendly identifier for the shop';
COMMENT ON COLUMN public.shops.social_media IS 'JSON object containing social media links';
COMMENT ON COLUMN public.shops.business_hours IS 'JSON object containing operating hours';
COMMENT ON COLUMN public.shops.settings IS 'JSON object containing shop-specific settings';
COMMENT ON COLUMN public.shops.tax_settings IS 'JSON object containing tax configuration';
COMMENT ON COLUMN public.shop_members.permissions IS 'JSON object containing granular permissions';
