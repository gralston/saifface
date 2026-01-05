-- =====================================================
-- Migration 003: Create Triggers
-- Description: Set up triggers for automation
-- WARNING: Review before running on production database
-- =====================================================

-- ============================================
-- Trigger: Auto-create profile on user signup
-- ============================================
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();

COMMENT ON TRIGGER on_auth_user_created ON auth.users IS
  'Automatically creates a saifface_profile when a new user signs up';

-- ============================================
-- Trigger: Update saifface_profiles timestamp
-- ============================================
DROP TRIGGER IF EXISTS update_saifface_profiles_updated_at ON saifface_profiles;

CREATE TRIGGER update_saifface_profiles_updated_at
  BEFORE UPDATE ON saifface_profiles
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

COMMENT ON TRIGGER update_saifface_profiles_updated_at ON saifface_profiles IS
  'Updates the updated_at timestamp when profile is modified';

-- ============================================
-- Trigger: Update saifface_companies timestamp
-- ============================================
DROP TRIGGER IF EXISTS update_saifface_companies_updated_at ON saifface_companies;

CREATE TRIGGER update_saifface_companies_updated_at
  BEFORE UPDATE ON saifface_companies
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

COMMENT ON TRIGGER update_saifface_companies_updated_at ON saifface_companies IS
  'Updates the updated_at timestamp when company info is modified';

-- ============================================
-- Trigger: Update saifface_founder_connections timestamp
-- ============================================
DROP TRIGGER IF EXISTS update_saifface_connections_updated_at ON saifface_founder_connections;

CREATE TRIGGER update_saifface_connections_updated_at
  BEFORE UPDATE ON saifface_founder_connections
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

COMMENT ON TRIGGER update_saifface_connections_updated_at ON saifface_founder_connections IS
  'Updates the updated_at timestamp when connection status changes';
