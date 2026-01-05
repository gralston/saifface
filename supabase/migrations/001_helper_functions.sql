-- =====================================================
-- Migration 001: Helper Functions
-- Description: Create helper functions for RLS policies
-- WARNING: Review before running on production database
-- =====================================================

-- Function to get the current user's role
CREATE OR REPLACE FUNCTION get_user_role()
RETURNS TEXT AS $$
  SELECT role FROM saifface_profiles
  WHERE id = auth.uid()
$$ LANGUAGE sql SECURITY DEFINER STABLE;

-- Function to check if current user is a partner
CREATE OR REPLACE FUNCTION is_partner()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM saifface_profiles
    WHERE id = auth.uid() AND role = 'partner'
  )
$$ LANGUAGE sql SECURITY DEFINER STABLE;

-- Function to check if current user is a founder
CREATE OR REPLACE FUNCTION is_founder()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM saifface_profiles
    WHERE id = auth.uid() AND role = 'founder'
  )
$$ LANGUAGE sql SECURITY DEFINER STABLE;

-- Function to automatically create profile on user signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO saifface_profiles (id, email, role, is_active)
  VALUES (
    NEW.id,
    NEW.email,
    'founder', -- default role, can be updated to 'partner'
    true
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
