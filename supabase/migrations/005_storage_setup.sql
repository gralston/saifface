-- =====================================================
-- Migration 005: Storage Buckets and Policies
-- Description: Create storage buckets for avatars and logos
-- WARNING: This must be run through Supabase Dashboard or CLI
-- =====================================================

-- NOTE: Storage bucket creation is typically done via Dashboard or CLI
-- This file documents the required configuration

-- ============================================
-- Bucket: saifface-avatars
-- ============================================
-- Create via Dashboard: Storage → New Bucket
-- Configuration:
--   Name: saifface-avatars
--   Public: false (requires authentication)
--   File size limit: 5MB
--   Allowed MIME types: image/jpeg, image/png, image/webp

-- Storage Policies for saifface-avatars

-- SELECT: Authenticated users can view avatars
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Authenticated users can view avatars',
  'saifface-avatars',
  'SELECT',
  '(role() = ''authenticated''::text)'
)
ON CONFLICT DO NOTHING;

-- INSERT: Users can upload to their own folder
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Users can upload own avatar',
  'saifface-avatars',
  'INSERT',
  '((bucket_id = ''saifface-avatars''::text) AND ((storage.foldername(name))[1] = (auth.uid())::text))'
)
ON CONFLICT DO NOTHING;

-- UPDATE: Users can update their own avatars
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Users can update own avatar',
  'saifface-avatars',
  'UPDATE',
  '((bucket_id = ''saifface-avatars''::text) AND ((storage.foldername(name))[1] = (auth.uid())::text))'
)
ON CONFLICT DO NOTHING;

-- DELETE: Users can delete their own avatars
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Users can delete own avatar',
  'saifface-avatars',
  'DELETE',
  '((bucket_id = ''saifface-avatars''::text) AND ((storage.foldername(name))[1] = (auth.uid())::text))'
)
ON CONFLICT DO NOTHING;

-- ============================================
-- Bucket: saifface-company-logos
-- ============================================
-- Create via Dashboard: Storage → New Bucket
-- Configuration:
--   Name: saifface-company-logos
--   Public: false (requires authentication)
--   File size limit: 2MB
--   Allowed MIME types: image/jpeg, image/png, image/svg+xml

-- Storage Policies for saifface-company-logos

-- SELECT: Authenticated users can view logos
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Authenticated users can view logos',
  'saifface-company-logos',
  'SELECT',
  '(role() = ''authenticated''::text)'
)
ON CONFLICT DO NOTHING;

-- INSERT: Authorized users can upload company logos
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Authorized users can upload company logos',
  'saifface-company-logos',
  'INSERT',
  '((bucket_id = ''saifface-company-logos''::text) AND (((storage.foldername(name))[1] IN ( SELECT (saifface_profiles.company_id)::text FROM saifface_profiles WHERE ((saifface_profiles.id = auth.uid()) AND (saifface_profiles.role = ''founder''::text)))) OR is_partner()))'
)
ON CONFLICT DO NOTHING;

-- UPDATE: Authorized users can update company logos
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Authorized users can update company logos',
  'saifface-company-logos',
  'UPDATE',
  '((bucket_id = ''saifface-company-logos''::text) AND (((storage.foldername(name))[1] IN ( SELECT (saifface_profiles.company_id)::text FROM saifface_profiles WHERE ((saifface_profiles.id = auth.uid()) AND (saifface_profiles.role = ''founder''::text)))) OR is_partner()))'
)
ON CONFLICT DO NOTHING;

-- DELETE: Authorized users can delete company logos
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES (
  'Authorized users can delete company logos',
  'saifface-company-logos',
  'DELETE',
  '((bucket_id = ''saifface-company-logos''::text) AND (((storage.foldername(name))[1] IN ( SELECT (saifface_profiles.company_id)::text FROM saifface_profiles WHERE ((saifface_profiles.id = auth.uid()) AND (saifface_profiles.role = ''founder''::text)))) OR is_partner()))'
)
ON CONFLICT DO NOTHING;
