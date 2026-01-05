# SAIF Database Migration Plan

## Overview
This migration plan transforms the database to use a **shared core model** where all SAIF applications (CRM, Saifface, future apps) share common tables for users, companies, and investments.

**⚠️ CRITICAL: This requires coordination with Nick and careful migration of existing CRM data.**

## Current State (Nick's CRM)

Nick's existing tables:
- `saifcrm_applications` (223 records)
- `saifcrm_votes` (652 records)
- `saifcrm_deliberations` (108 records)
- `saifcrm_investments` (31 records)
- `saifcrm_meeting_notes` (0 records)
- `users` (3 records: mike, geoff, nick)

## Target State (Shared Core Model)

**New Shared Tables:**
- `saif_users` - All users (partners, founders, prospects, advisors)
- `saif_companies` - All companies (prospects + portfolio + exited)
- `saif_investments` - Investment details (enhanced schema)
- `saif_company_people` - User-to-company relationships

**Updated CRM Tables:**
- `saifcrm_applications` - References `saif_companies` instead of inline company data
- `saifcrm_votes` - References `saif_users` instead of `users`
- `saifcrm_deliberations` - References `saif_companies`
- `saifcrm_meeting_notes` - References `saif_users` and `saif_companies`

**New Saifface Tables:**
- `saifface_connections` - Founder networking

## Migration Strategy

### Phase 1: Assessment & Planning (DO THIS FIRST)

#### 1.1 Get Current Schema from Nick
Before any changes, document exactly what exists:

```sql
-- Run in Supabase SQL Editor to get current schema
SELECT
  table_name,
  column_name,
  data_type,
  is_nullable,
  column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name LIKE 'saifcrm_%' OR table_name = 'users'
ORDER BY table_name, ordinal_position;

-- Get foreign key relationships
SELECT
  tc.table_name,
  kcu.column_name,
  ccu.table_name AS foreign_table_name,
  ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
  ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
  ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'public';
```

#### 1.2 Identify Data Mapping

**Key Questions:**
1. Where is company data currently stored?
   - In `saifcrm_investments`?
   - In `saifcrm_applications`?
   - Separate company table?

2. How are users currently managed?
   - `users` table structure?
   - Relationship to `auth.users`?
   - How are roles stored?

3. What data needs to be migrated?
   - Companies → `saif_companies`
   - Users → `saif_users`
   - Investments → `saif_investments`

#### 1.3 Review with Nick

**Critical discussions:**
- Timeline and downtime requirements
- Backup strategy
- Rollback plan
- Testing approach
- Who runs the migration

### Phase 2: Create New Core Tables (Non-Destructive)

Create new shared tables WITHOUT touching existing CRM tables.

**Migration Files:**
- `001_create_core_functions.sql` - Helper functions
- `002_create_core_tables.sql` - saif_users, saif_companies, saif_investments, saif_company_people
- `003_create_core_triggers.sql` - Auto-update timestamps

**Run these migrations first.** They don't affect existing tables.

### Phase 3: Migrate Data (CAREFULLY)

#### 3.1 Migrate Users

```sql
-- Create saif_users from existing users table
INSERT INTO saif_users (id, email, role, status, first_name, last_name, created_at)
SELECT
  u.id,
  u.email,
  'partner' as role, -- All current users are partners
  'active' as status,
  -- Map other fields from Nick's users table
  ...
FROM users u
ON CONFLICT (id) DO NOTHING;
```

#### 3.2 Migrate Companies

```sql
-- Option A: If companies are in saifcrm_investments
INSERT INTO saif_companies (id, name, stage, ...)
SELECT
  id,
  company_name,
  'portfolio' as stage, -- These are all investments
  ...
FROM saifcrm_investments
ON CONFLICT (id) DO NOTHING;

-- Option B: If companies are in saifcrm_applications
INSERT INTO saif_companies (id, name, stage, ...)
SELECT
  id,
  company_name,
  CASE
    WHEN status = 'accepted' THEN 'portfolio'
    WHEN status = 'rejected' THEN 'passed'
    ELSE 'prospect'
  END as stage,
  ...
FROM saifcrm_applications
ON CONFLICT (id) DO NOTHING;
```

#### 3.3 Migrate Investments

```sql
-- Migrate investment data to new enhanced schema
INSERT INTO saif_investments (
  id,
  company_id,
  investment_date,
  amount,
  type,
  round,
  status,
  ...
)
SELECT
  id,
  company_id,
  investment_date,
  amount,
  'equity' as type, -- Default, update if known
  round,
  'active' as status,
  ...
FROM saifcrm_investments
ON CONFLICT (id) DO NOTHING;
```

### Phase 4: Update Foreign Keys (CAREFULLY)

Update existing CRM tables to reference new shared tables:

```sql
-- Update saifcrm_applications to reference saif_companies
ALTER TABLE saifcrm_applications
ADD COLUMN company_id_new uuid REFERENCES saif_companies(id);

-- Copy data
UPDATE saifcrm_applications
SET company_id_new = company_id;

-- Verify data
SELECT COUNT(*) FROM saifcrm_applications WHERE company_id_new IS NULL;

-- If all good, swap columns (requires downtime)
BEGIN;
  ALTER TABLE saifcrm_applications DROP COLUMN company_id;
  ALTER TABLE saifcrm_applications RENAME COLUMN company_id_new TO company_id;
  ALTER TABLE saifcrm_applications ALTER COLUMN company_id SET NOT NULL;
COMMIT;
```

### Phase 5: Create RLS Policies

**Migration File:**
- `004_create_rls_policies.sql` - All RLS policies for shared tables

**Test RLS extensively:**
```sql
-- Test as partner
SET request.jwt.claim.sub = '[partner-user-id]';
SELECT * FROM saif_users; -- Should see all
SELECT * FROM saif_companies; -- Should see all
SELECT * FROM saif_investments; -- Should see all

-- Test as founder
SET request.jwt.claim.sub = '[founder-user-id]';
SELECT * FROM saif_users WHERE status = 'active'; -- Should see active only
SELECT * FROM saif_companies WHERE stage = 'portfolio'; -- Should see portfolio only
SELECT * FROM saif_investments; -- Should be blocked or limited
```

### Phase 6: Create Storage Buckets

**Migration File:**
- `005_create_storage_buckets.sql` - Documentation for storage setup

**Manual Steps in Dashboard:**
1. Create `saif-avatars` bucket
2. Create `saif-company-logos` bucket
3. Apply storage policies

### Phase 7: Create Saifface Tables

**Migration File:**
- `006_create_saifface_tables.sql` - Saifface-specific tables

```sql
CREATE TABLE saifface_connections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  founder_id uuid REFERENCES saif_users(id) NOT NULL,
  connected_founder_id uuid REFERENCES saif_users(id) NOT NULL,
  status text CHECK (status IN ('pending', 'accepted', 'declined')),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE(founder_id, connected_founder_id)
);
```

## Migration Files (In Order)

```
supabase/migrations/
├── 001_create_core_functions.sql      [SAFE - Creates helper functions]
├── 002_create_core_tables.sql         [SAFE - Creates new tables]
├── 003_create_core_triggers.sql       [SAFE - Creates triggers]
├── 004_migrate_users.sql              [COORDINATE - Migrates user data]
├── 005_migrate_companies.sql          [COORDINATE - Migrates company data]
├── 006_migrate_investments.sql        [COORDINATE - Migrates investment data]
├── 007_update_foreign_keys.sql        [RISKY - Updates CRM table references]
├── 008_create_rls_policies.sql        [SAFE - Creates access policies]
├── 009_create_storage_buckets.sql     [MANUAL - Storage setup docs]
└── 010_create_saifface_tables.sql     [SAFE - Creates Saifface tables]
```

## Pre-Migration Checklist

- [ ] **Database backup created and verified**
- [ ] **Full schema export of current database**
- [ ] **Staging/test environment available**
- [ ] **All migration files reviewed by Nick and Geoff**
- [ ] **Data mapping documented and agreed upon**
- [ ] **Rollback scripts prepared**
- [ ] **Maintenance window scheduled**
- [ ] **Team members available during migration**
- [ ] **Communication plan for any downtime**

## Testing Strategy

### 1. Test on Staging First

Create a copy of production data in staging and run full migration:

```bash
# Export production schema and data
pg_dump $PROD_DATABASE_URL > backup.sql

# Import to staging
psql $STAGING_DATABASE_URL < backup.sql

# Run migrations on staging
psql $STAGING_DATABASE_URL -f supabase/migrations/001_create_core_functions.sql
# ... etc
```

### 2. Validation Queries

After each phase, verify data integrity:

```sql
-- Verify user count matches
SELECT
  (SELECT COUNT(*) FROM users) as old_count,
  (SELECT COUNT(*) FROM saif_users) as new_count;

-- Verify company count
SELECT
  (SELECT COUNT(DISTINCT company_id) FROM saifcrm_investments) as old_count,
  (SELECT COUNT(*) FROM saif_companies) as new_count;

-- Verify all foreign keys valid
SELECT * FROM saifcrm_applications a
LEFT JOIN saif_companies c ON c.id = a.company_id
WHERE c.id IS NULL; -- Should be empty

-- Verify RLS working
SELECT * FROM saif_users; -- As different users
```

### 3. Application Testing

- [ ] Nick's CRM still works with new schema
- [ ] Saifface can query shared tables
- [ ] Authentication flow works
- [ ] File uploads work
- [ ] All reports/analytics still run

## Rollback Plan

### If Migration Fails Early (Before Phase 4)

**Easy rollback:**
```sql
-- Drop new tables (doesn't affect existing CRM)
DROP TABLE IF EXISTS saifface_connections CASCADE;
DROP TABLE IF EXISTS saif_company_people CASCADE;
DROP TABLE IF EXISTS saif_investments CASCADE;
DROP TABLE IF EXISTS saif_companies CASCADE;
DROP TABLE IF EXISTS saif_users CASCADE;

-- Drop functions
DROP FUNCTION IF EXISTS is_partner();
DROP FUNCTION IF EXISTS is_founder();
DROP FUNCTION IF EXISTS handle_new_user();
DROP FUNCTION IF EXISTS update_updated_at();
```

### If Migration Fails After Phase 4 (Foreign Keys Updated)

**More complex - requires restore:**
```bash
# Restore from backup
psql $DATABASE_URL < backup_before_migration.sql
```

**Or manual reversal:**
```sql
-- Restore old foreign key structure
ALTER TABLE saifcrm_applications
ADD COLUMN company_id_old uuid;

UPDATE saifcrm_applications ...
-- Restore old references
```

## Post-Migration Tasks

### 1. Update Existing Partner Accounts

```sql
-- Ensure partners have correct role
UPDATE saif_users
SET role = 'partner'
WHERE email IN ('nick@saif.vc', 'mike@saif.vc', 'geoff@saif.vc');
```

### 2. Verify All Data Migrated

```sql
-- Check for any orphaned records
SELECT * FROM saifcrm_applications
WHERE company_id NOT IN (SELECT id FROM saif_companies);

SELECT * FROM saifcrm_votes
WHERE user_id NOT IN (SELECT id FROM saif_users);
```

### 3. Create Initial Founder Accounts

```sql
-- For each portfolio company, create founder user accounts
-- This will be done as founders sign up to Saifface
```

### 4. Test Authentication Flow

- [ ] Partner can log in and access CRM
- [ ] Partner can access Saifface
- [ ] New founder can sign up
- [ ] Founder receives verification email
- [ ] Founder can complete profile
- [ ] Founder can view directory

## Monitoring

After migration, monitor:

- **Performance:** Query times, especially with new joins
- **Errors:** Check Supabase logs for failed queries
- **RLS:** Ensure users only see appropriate data
- **Storage:** File upload success rate

## Support & Questions

### Before Migration - Review with Nick:

1. **Current schema** - What exact tables/columns exist?
2. **Company data** - Where is it stored now?
3. **User data** - How are users currently structured?
4. **Downtime** - Can we take CRM offline briefly?
5. **Testing** - Do we have a staging environment?
6. **Timing** - When is the best time to migrate?

### During Migration - Stay in Communication:

- Screen share or video call during migration
- Test CRM after each phase
- Document any issues encountered
- Be ready to rollback if needed

### After Migration - Verify Everything:

- Nick tests CRM thoroughly
- Geoff tests Saifface
- Run all reports
- Check all queries
- Monitor performance

## Key Success Factors

✅ **Thorough planning** - Understand current schema completely
✅ **Test on staging** - Never test on production first
✅ **Good backups** - Multiple recent backups verified
✅ **Clear rollback** - Know exactly how to undo changes
✅ **Team coordination** - Nick and Geoff aligned and available
✅ **Incremental approach** - One phase at a time, verify each
✅ **Good communication** - Keep team updated on progress

## Timeline Estimate

- **Phase 1 (Planning):** 1-2 days
- **Phase 2 (Create tables):** 1 hour
- **Phase 3 (Migrate data):** 2-4 hours (depending on testing)
- **Phase 4 (Update FKs):** 1-2 hours + testing
- **Phase 5 (RLS):** 1 hour
- **Phase 6 (Storage):** 30 minutes
- **Phase 7 (Saifface):** 30 minutes
- **Testing & Validation:** 2-4 hours

**Total: 1-2 weeks** (including planning, testing, and buffer time)

## Next Steps

1. **Share this document** with Nick
2. **Schedule planning meeting** with Nick and Geoff
3. **Export current schema** from Supabase
4. **Create data mapping document** (old → new schema)
5. **Set up staging environment** if not already available
6. **Write migration scripts** based on actual current schema
7. **Test on staging thoroughly**
8. **Schedule migration window**
9. **Execute migration** with team available
10. **Validate and monitor**
