-- =====================================================
-- Migration 002: Create Saifface Tables
-- Description: Create main tables for Saifface application
-- WARNING: Review before running on production database
-- =====================================================

-- ============================================
-- Table: saifface_profiles
-- Description: User profiles for founders and partners
-- ============================================
CREATE TABLE IF NOT EXISTS saifface_profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text NOT NULL UNIQUE,
  role text NOT NULL CHECK (role IN ('partner', 'founder')),
  first_name text,
  last_name text,
  title text,
  bio text,
  avatar_url text,
  company_id uuid REFERENCES saifcrm_investments(id),
  linkedin_url text,
  twitter_url text,
  is_active boolean DEFAULT true NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

-- Create indexes for saifface_profiles
CREATE INDEX IF NOT EXISTS idx_saifface_profiles_role ON saifface_profiles(role);
CREATE INDEX IF NOT EXISTS idx_saifface_profiles_company_id ON saifface_profiles(company_id);
CREATE INDEX IF NOT EXISTS idx_saifface_profiles_email ON saifface_profiles(email);

-- Add comment to table
COMMENT ON TABLE saifface_profiles IS 'User profiles for SAIF partners and portfolio founders';

-- ============================================
-- Table: saifface_companies
-- Description: Extended company information for community
-- ============================================
CREATE TABLE IF NOT EXISTS saifface_companies (
  id uuid PRIMARY KEY REFERENCES saifcrm_investments(id) ON DELETE CASCADE,
  short_description text,
  logo_url text,
  website text,
  industry text,
  founded_year integer,
  is_public boolean DEFAULT true NOT NULL,
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL
);

-- Create indexes for saifface_companies
CREATE INDEX IF NOT EXISTS idx_saifface_companies_industry ON saifface_companies(industry);

-- Add comment to table
COMMENT ON TABLE saifface_companies IS 'Extended company information for Saifface community (supplements saifcrm_investments)';

-- ============================================
-- Table: saifface_founder_connections
-- Description: Connections between founders
-- ============================================
CREATE TABLE IF NOT EXISTS saifface_founder_connections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  founder_id uuid NOT NULL REFERENCES saifface_profiles(id) ON DELETE CASCADE,
  connected_founder_id uuid NOT NULL REFERENCES saifface_profiles(id) ON DELETE CASCADE,
  status text NOT NULL CHECK (status IN ('pending', 'accepted', 'declined')),
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  UNIQUE(founder_id, connected_founder_id)
);

-- Create indexes for saifface_founder_connections
CREATE INDEX IF NOT EXISTS idx_saifface_connections_founder ON saifface_founder_connections(founder_id);
CREATE INDEX IF NOT EXISTS idx_saifface_connections_status ON saifface_founder_connections(status);

-- Add comment to table
COMMENT ON TABLE saifface_founder_connections IS 'Connection requests and relationships between founders';
