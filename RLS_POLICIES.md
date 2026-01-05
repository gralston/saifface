# Row Level Security (RLS) Policies

## Overview
RLS policies enforce access control at the database level, ensuring:
- **Partners** (SAIF employees) can access both CRM and Saifface
- **Founders** can only access Saifface (not CRM)
- Users can view public profiles but only edit their own
- All data requires authentication

## Helper Functions

### Get Current User Role
```sql
CREATE OR REPLACE FUNCTION get_user_role()
RETURNS TEXT AS $$
  SELECT role FROM saifface_profiles
  WHERE id = auth.uid()
$$ LANGUAGE sql SECURITY DEFINER STABLE;
```

### Check if User is Partner
```sql
CREATE OR REPLACE FUNCTION is_partner()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM saifface_profiles
    WHERE id = auth.uid() AND role = 'partner'
  )
$$ LANGUAGE sql SECURITY DEFINER STABLE;
```

### Check if User is Founder
```sql
CREATE OR REPLACE FUNCTION is_founder()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM saifface_profiles
    WHERE id = auth.uid() AND role = 'founder'
  )
$$ LANGUAGE sql SECURITY DEFINER STABLE;
```

## Saifface Table Policies

### saifface_profiles

**Enable RLS:**
```sql
ALTER TABLE saifface_profiles ENABLE ROW LEVEL SECURITY;
```

**Policies:**

#### 1. View Profiles (SELECT)
Partners and founders can view all active profiles

```sql
CREATE POLICY "Users can view active profiles"
ON saifface_profiles
FOR SELECT
TO authenticated
USING (
  is_active = true
  AND (is_partner() OR is_founder())
);
```

#### 2. View Own Profile Even if Inactive (SELECT)
Users can always view their own profile

```sql
CREATE POLICY "Users can view own profile"
ON saifface_profiles
FOR SELECT
TO authenticated
USING (id = auth.uid());
```

#### 3. Insert Own Profile (INSERT)
Users can create their own profile (triggered on signup)

```sql
CREATE POLICY "Users can insert own profile"
ON saifface_profiles
FOR INSERT
TO authenticated
WITH CHECK (id = auth.uid());
```

#### 4. Update Own Profile (UPDATE)
Users can update their own profile information

```sql
CREATE POLICY "Users can update own profile"
ON saifface_profiles
FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (
  id = auth.uid()
  AND role = (SELECT role FROM saifface_profiles WHERE id = auth.uid()) -- Prevent role escalation
);
```

#### 5. Partners Can Update Any Profile (UPDATE)
SAIF partners can update any profile (including role changes)

```sql
CREATE POLICY "Partners can update any profile"
ON saifface_profiles
FOR UPDATE
TO authenticated
USING (is_partner())
WITH CHECK (is_partner());
```

#### 6. Soft Delete Own Profile (UPDATE)
Users can deactivate their own profile

```sql
CREATE POLICY "Users can deactivate own profile"
ON saifface_profiles
FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (
  id = auth.uid()
  AND is_active = false
);
```

### saifface_companies

**Enable RLS:**
```sql
ALTER TABLE saifface_companies ENABLE ROW LEVEL SECURITY;
```

**Policies:**

#### 1. View Public Companies (SELECT)
Authenticated users can view public companies

```sql
CREATE POLICY "Users can view public companies"
ON saifface_companies
FOR SELECT
TO authenticated
USING (
  is_public = true
  AND (is_partner() OR is_founder())
);
```

#### 2. Partners View All Companies (SELECT)
Partners can view all companies including non-public

```sql
CREATE POLICY "Partners can view all companies"
ON saifface_companies
FOR SELECT
TO authenticated
USING (is_partner());
```

#### 3. Founders Can Update Own Company (UPDATE)
Founders can update their associated company information

```sql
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
```

#### 4. Partners Can Manage Companies (INSERT, UPDATE, DELETE)
Partners have full access to manage companies

```sql
CREATE POLICY "Partners can insert companies"
ON saifface_companies
FOR INSERT
TO authenticated
WITH CHECK (is_partner());

CREATE POLICY "Partners can update companies"
ON saifface_companies
FOR UPDATE
TO authenticated
USING (is_partner())
WITH CHECK (is_partner());

CREATE POLICY "Partners can delete companies"
ON saifface_companies
FOR DELETE
TO authenticated
USING (is_partner());
```

### saifface_founder_connections

**Enable RLS:**
```sql
ALTER TABLE saifface_founder_connections ENABLE ROW LEVEL SECURITY;
```

**Policies:**

#### 1. View Own Connections (SELECT)
Users can view connections they're involved in

```sql
CREATE POLICY "Users can view own connections"
ON saifface_founder_connections
FOR SELECT
TO authenticated
USING (
  founder_id = auth.uid()
  OR connected_founder_id = auth.uid()
  OR is_partner()
);
```

#### 2. Create Connections (INSERT)
Founders can create connection requests

```sql
CREATE POLICY "Founders can create connections"
ON saifface_founder_connections
FOR INSERT
TO authenticated
WITH CHECK (
  founder_id = auth.uid()
  AND is_founder()
);
```

#### 3. Update Connections (UPDATE)
Users can update connections they're part of (accept/decline)

```sql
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
```

#### 4. Delete Connections (DELETE)
Users can delete their own connections

```sql
CREATE POLICY "Users can delete own connections"
ON saifface_founder_connections
FOR DELETE
TO authenticated
USING (
  founder_id = auth.uid()
  OR connected_founder_id = auth.uid()
  OR is_partner()
);
```

## Storage Policies

### saifface-avatars Bucket

**Enable RLS:**
```sql
-- In Supabase Dashboard: Storage → saifface-avatars → Policies
```

**Policies:**

#### 1. View Avatars (SELECT)
Authenticated users can view avatars

```sql
CREATE POLICY "Authenticated users can view avatars"
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'saifface-avatars');
```

#### 2. Upload Own Avatar (INSERT)
Users can upload to their own folder

```sql
CREATE POLICY "Users can upload own avatar"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'saifface-avatars'
  AND (storage.foldername(name))[1] = auth.uid()::text
);
```

#### 3. Update Own Avatar (UPDATE)
Users can update their own avatars

```sql
CREATE POLICY "Users can update own avatar"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'saifface-avatars'
  AND (storage.foldername(name))[1] = auth.uid()::text
)
WITH CHECK (
  bucket_id = 'saifface-avatars'
  AND (storage.foldername(name))[1] = auth.uid()::text
);
```

#### 4. Delete Own Avatar (DELETE)
Users can delete their own avatars

```sql
CREATE POLICY "Users can delete own avatar"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'saifface-avatars'
  AND (storage.foldername(name))[1] = auth.uid()::text
);
```

### saifface-company-logos Bucket

**Policies:**

#### 1. View Logos (SELECT)
Authenticated users can view company logos

```sql
CREATE POLICY "Authenticated users can view logos"
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'saifface-company-logos');
```

#### 2. Founders Upload Own Company Logo (INSERT)
Founders can upload logos for their company

```sql
CREATE POLICY "Founders can upload own company logo"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'saifface-company-logos'
  AND (
    (storage.foldername(name))[1] IN (
      SELECT company_id::text FROM saifface_profiles
      WHERE id = auth.uid() AND role = 'founder'
    )
    OR is_partner()
  )
);
```

#### 3. Manage Company Logos (UPDATE, DELETE)
Founders and partners can manage company logos

```sql
CREATE POLICY "Authorized users can update company logos"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'saifface-company-logos'
  AND (
    (storage.foldername(name))[1] IN (
      SELECT company_id::text FROM saifface_profiles
      WHERE id = auth.uid() AND role = 'founder'
    )
    OR is_partner()
  )
);

CREATE POLICY "Authorized users can delete company logos"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'saifface-company-logos'
  AND (
    (storage.foldername(name))[1] IN (
      SELECT company_id::text FROM saifface_profiles
      WHERE id = auth.uid() AND role = 'founder'
    )
    OR is_partner()
  )
);
```

## Nick's CRM Table Policies (Coordination Required)

### Recommended Policies for saifcrm_* Tables

Nick should add policies to allow Saifface to read relevant data:

```sql
-- Example: Allow founders to view their own company's investment record
CREATE POLICY "Founders can view own company investment"
ON saifcrm_investments
FOR SELECT
TO authenticated
USING (
  id IN (
    SELECT company_id FROM saifface_profiles
    WHERE id = auth.uid() AND role = 'founder'
  )
  OR is_partner()
);
```

**Note:** Coordinate with Nick on exactly which CRM data should be visible to founders.

## Security Considerations

1. **Role Changes:** Only partners can change user roles (prevents privilege escalation)
2. **Authentication Required:** All policies require `TO authenticated`
3. **Soft Deletes:** Use `is_active = false` instead of hard deletes
4. **Storage Isolation:** Files organized by user/company ID to enforce access control
5. **Function Security:** Helper functions use `SECURITY DEFINER` to bypass RLS for role checks

## Testing RLS Policies

### Test as Partner
```sql
SET request.jwt.claim.sub = '[partner-user-id]';
-- Should see all profiles and companies
SELECT * FROM saifface_profiles;
SELECT * FROM saifface_companies;
SELECT * FROM saifcrm_investments;
```

### Test as Founder
```sql
SET request.jwt.claim.sub = '[founder-user-id]';
-- Should see active profiles and public companies only
SELECT * FROM saifface_profiles; -- Only active profiles
SELECT * FROM saifface_companies; -- Only public companies
SELECT * FROM saifcrm_investments; -- Should fail or only show own company
```

## Implementation Order

1. Create helper functions (get_user_role, is_partner, is_founder)
2. Enable RLS on all saifface_* tables
3. Create policies for saifface_profiles (most critical)
4. Create policies for saifface_companies
5. Create policies for saifface_founder_connections
6. Create storage bucket policies
7. Test policies with different user roles
8. Coordinate with Nick on CRM table access

## Migration Script

A complete migration script will be created in: `supabase/migrations/001_initial_schema.sql`
