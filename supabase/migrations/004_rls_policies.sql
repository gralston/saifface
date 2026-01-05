-- =====================================================
-- Migration 004: Row Level Security Policies
-- Description: Enable RLS and create access control policies
-- WARNING: Review before running on production database
-- =====================================================

-- ============================================
-- Enable RLS on all saifface tables
-- ============================================
ALTER TABLE saifface_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE saifface_companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE saifface_founder_connections ENABLE ROW LEVEL SECURITY;

-- ============================================
-- Policies for: saifface_profiles
-- ============================================

-- SELECT: Users can view active profiles
CREATE POLICY "Users can view active profiles"
ON saifface_profiles
FOR SELECT
TO authenticated
USING (
  is_active = true
  AND (is_partner() OR is_founder())
);

-- SELECT: Users can view own profile even if inactive
CREATE POLICY "Users can view own profile"
ON saifface_profiles
FOR SELECT
TO authenticated
USING (id = auth.uid());

-- INSERT: Users can create their own profile
CREATE POLICY "Users can insert own profile"
ON saifface_profiles
FOR INSERT
TO authenticated
WITH CHECK (id = auth.uid());

-- UPDATE: Users can update their own profile (except role)
CREATE POLICY "Users can update own profile"
ON saifface_profiles
FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (
  id = auth.uid()
  AND role = (SELECT role FROM saifface_profiles WHERE id = auth.uid())
);

-- UPDATE: Partners can update any profile including roles
CREATE POLICY "Partners can update any profile"
ON saifface_profiles
FOR UPDATE
TO authenticated
USING (is_partner())
WITH CHECK (is_partner());

-- ============================================
-- Policies for: saifface_companies
-- ============================================

-- SELECT: Users can view public companies
CREATE POLICY "Users can view public companies"
ON saifface_companies
FOR SELECT
TO authenticated
USING (
  is_public = true
  AND (is_partner() OR is_founder())
);

-- SELECT: Partners can view all companies
CREATE POLICY "Partners can view all companies"
ON saifface_companies
FOR SELECT
TO authenticated
USING (is_partner());

-- UPDATE: Founders can update their own company info
CREATE POLICY "Founders can update own company"
ON saifface_companies
FOR UPDATE
TO authenticated
USING (
  id IN (
    SELECT company_id FROM saifface_profiles
    WHERE id = auth.uid() AND role = 'founder'
  )
)
WITH CHECK (
  id IN (
    SELECT company_id FROM saifface_profiles
    WHERE id = auth.uid() AND role = 'founder'
  )
);

-- INSERT: Partners can add companies
CREATE POLICY "Partners can insert companies"
ON saifface_companies
FOR INSERT
TO authenticated
WITH CHECK (is_partner());

-- UPDATE: Partners can update any company
CREATE POLICY "Partners can update companies"
ON saifface_companies
FOR UPDATE
TO authenticated
USING (is_partner())
WITH CHECK (is_partner());

-- DELETE: Partners can delete companies
CREATE POLICY "Partners can delete companies"
ON saifface_companies
FOR DELETE
TO authenticated
USING (is_partner());

-- ============================================
-- Policies for: saifface_founder_connections
-- ============================================

-- SELECT: Users can view connections they're involved in
CREATE POLICY "Users can view own connections"
ON saifface_founder_connections
FOR SELECT
TO authenticated
USING (
  founder_id = auth.uid()
  OR connected_founder_id = auth.uid()
  OR is_partner()
);

-- INSERT: Founders can create connection requests
CREATE POLICY "Founders can create connections"
ON saifface_founder_connections
FOR INSERT
TO authenticated
WITH CHECK (
  founder_id = auth.uid()
  AND is_founder()
);

-- UPDATE: Users can update connections they're part of
CREATE POLICY "Users can update own connections"
ON saifface_founder_connections
FOR UPDATE
TO authenticated
USING (
  founder_id = auth.uid()
  OR connected_founder_id = auth.uid()
)
WITH CHECK (
  founder_id = auth.uid()
  OR connected_founder_id = auth.uid()
);

-- DELETE: Users can delete their own connections
CREATE POLICY "Users can delete own connections"
ON saifface_founder_connections
FOR DELETE
TO authenticated
USING (
  founder_id = auth.uid()
  OR connected_founder_id = auth.uid()
  OR is_partner()
);
