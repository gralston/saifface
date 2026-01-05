# SAIF Database Schema - Shared Core Model

## Overview
Shared database schema for all SAIF applications (CRM, Saifface, future apps). This design uses a core set of shared tables for users, companies, and investments, with application-specific tables for each app's unique features.

## Architecture Philosophy

**Shared Core Tables:**
- `saif_users` - All users across all applications
- `saif_companies` - All companies (prospects, portfolio, exited)
- `saif_investments` - Investment details for portfolio companies
- `saif_company_people` - User-to-company relationships

**Application-Specific Tables:**
- `saifcrm_*` - CRM workflow and operations
- `saifface_*` - Community platform features

**Benefits:**
- Single source of truth for users and companies
- No duplicate data across applications
- Easy cross-app analytics and reporting
- Simple to add new applications
- Clean data relationships

## Core Shared Tables

### 1. saif_users
All users of SAIF applications (partners, founders, prospects, advisors)

| Column | Type | Description | Constraints |
|--------|------|-------------|-------------|
| id | uuid | Primary key | PK, references auth.users(id) ON DELETE CASCADE |
| email | text | User email | NOT NULL, unique |
| role | text | User role | NOT NULL, CHECK: 'partner', 'founder', 'prospect', 'advisor' |
| status | text | Account status | DEFAULT 'active', CHECK: 'active', 'inactive', 'pending' |
| first_name | text | First name | |
| last_name | text | Last name | |
| title | text | Job title | |
| bio | text | Personal bio | |
| avatar_url | text | Profile photo URL | |
| linkedin_url | text | LinkedIn profile | |
| twitter_url | text | Twitter/X handle | |
| mobile_phone | text | Mobile phone number | |
| location | text | User location | |
| created_at | timestamptz | Account creation | DEFAULT now() |
| updated_at | timestamptz | Last update | DEFAULT now() |

**Notes:**
- References `auth.users(id)` - Supabase Auth manages passwords and authentication
- `auth.users.last_sign_in_at` tracks last login (no need to duplicate)
- `avatar_url` points to Supabase Storage (bucket: `saif-avatars`)
- `role` determines access across all applications
- `status` = 'pending' can be used for approval workflows

**Indexes:**
```sql
CREATE INDEX idx_saif_users_role ON saif_users(role);
CREATE INDEX idx_saif_users_status ON saif_users(status);
CREATE INDEX idx_saif_users_email ON saif_users(email);
```

**Trigger:**
```sql
-- Auto-update updated_at timestamp
CREATE TRIGGER update_saif_users_updated_at
  BEFORE UPDATE ON saif_users
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();
```

### 2. saif_companies
All companies SAIF interacts with (prospects, portfolio, exited)

| Column | Type | Description | Constraints |
|--------|------|-------------|-------------|
| id | uuid | Primary key | PK, DEFAULT gen_random_uuid() |
| name | text | Company name | NOT NULL |
| previous_names | text[] | Previous company names | Array, searchable |
| short_description | text | Brief company tagline | |
| website | text | Company website | |
| logo_url | text | Company logo URL | |
| industry | text | Industry/sector | |
| founded_year | integer | Year founded | |
| is_AIsafety_company | boolean | AI safety focus | DEFAULT false |
| YC_batch | text | Y Combinator batch | Format: 'W24', 'S23', nullable |
| city | text | City location | |
| country | text | Country location | |
| stage | text | Company stage | CHECK: 'prospect', 'diligence', 'portfolio', 'exited', 'passed' |
| is_active | boolean | Active record | DEFAULT true |
| created_at | timestamptz | Record creation | DEFAULT now() |
| updated_at | timestamptz | Last update | DEFAULT now() |

**Notes:**
- `previous_names` is a PostgreSQL array for searchable name history
  - Example: `['StartupX', 'TechCo']`
  - Search: `WHERE 'OldName' = ANY(previous_names)`
- `YC_batch` format: Season + Year (W24 = Winter 2024, S23 = Summer 2023)
- `stage` tracks company lifecycle:
  - `prospect` - Evaluating
  - `diligence` - Active due diligence
  - `portfolio` - Invested
  - `exited` - IPO, acquired, or closed
  - `passed` - Decided not to invest
- `logo_url` points to Supabase Storage (bucket: `saif-company-logos`)

**Indexes:**
```sql
CREATE INDEX idx_saif_companies_stage ON saif_companies(stage);
CREATE INDEX idx_saif_companies_industry ON saif_companies(industry);
CREATE INDEX idx_saif_companies_country ON saif_companies(country);
CREATE INDEX idx_saif_companies_is_AIsafety ON saif_companies(is_AIsafety_company);
CREATE INDEX idx_saif_companies_YC_batch ON saif_companies(YC_batch);
```

**Trigger:**
```sql
CREATE TRIGGER update_saif_companies_updated_at
  BEFORE UPDATE ON saif_companies
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();
```

### 3. saif_investments
Investment details for portfolio companies (multiple investments per company possible)

| Column | Type | Description | Constraints |
|--------|------|-------------|-------------|
| id | uuid | Primary key | PK, DEFAULT gen_random_uuid() |
| company_id | uuid | Company invested in | FK to saif_companies(id), NOT NULL |
| investment_date | date | Date of investment | NOT NULL |
| type | text | Investment instrument | CHECK: 'note', 'safe', 'equity', 'option' |
| amount | numeric(20, 2) | Investment amount ($) | |
| round | text | Funding round | e.g., 'seed', 'series_a' |
| post_money_valuation | numeric(20, 2) | Valuation or cap ($) | See note below |
| discount | numeric(5, 4) | Discount rate | Decimal: 0.20 = 20%, nullable |
| shares | bigint | Total shares held | |
| common_shares | bigint | Common shares | nullable |
| preferred_shares | bigint | Preferred shares | nullable |
| FD_shares | bigint | Fully diluted shares | nullable, for ownership calc |
| share_location | text | Where shares stored | e.g., 'Carta', nullable |
| share_cert_numbers | text[] | Certificate numbers | Array, nullable |
| lead_partner_id | uuid | Lead partner | FK to saif_users(id) |
| status | text | Investment status | CHECK: 'active', 'acquired', 'ipo', 'failed', 'written_off' |
| exit_date | date | Date of exit | nullable |
| acquirer | text | Acquiring company | nullable |
| created_at | timestamptz | Record creation | DEFAULT now() |
| updated_at | timestamptz | Last update | DEFAULT now() |

**Important Notes:**

**post_money_valuation - Dual Purpose:**
- For `equity` investments: Actual post-money valuation
- For `safe` or `note` investments: Valuation cap

**Ownership Percentage Calculation:**
Not stored in table - calculate when needed:
```sql
SELECT
  *,
  ROUND((shares::numeric / NULLIF(FD_shares, 0) * 100), 2) as ownership_percentage
FROM saif_investments;
```

**Multiple Investments:**
- Same company can have multiple rows (follow-on rounds)
- Each investment is a separate record
- Query totals: `SUM(amount) GROUP BY company_id`

**Status Values:**
- `active` - Current portfolio company
- `acquired` - Successfully acquired
- `ipo` - Public offering
- `failed` - Company shut down
- `written_off` - Investment written to zero

**Indexes:**
```sql
CREATE INDEX idx_saif_investments_company ON saif_investments(company_id);
CREATE INDEX idx_saif_investments_status ON saif_investments(status);
CREATE INDEX idx_saif_investments_lead_partner ON saif_investments(lead_partner_id);
CREATE INDEX idx_saif_investments_date ON saif_investments(investment_date);
```

**Trigger:**
```sql
CREATE TRIGGER update_saif_investments_updated_at
  BEFORE UPDATE ON saif_investments
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();
```

### 4. saif_company_people
Junction table linking users to companies with their roles

| Column | Type | Description | Constraints |
|--------|------|-------------|-------------|
| id | uuid | Primary key | PK, DEFAULT gen_random_uuid() |
| company_id | uuid | Company | FK to saif_companies(id), NOT NULL |
| user_id | uuid | User | FK to saif_users(id), NOT NULL |
| relationship_type | text | Relationship | CHECK: 'founder', 'employee', 'advisor', 'board_member' |
| title | text | Job title at company | |
| is_primary_contact | boolean | Primary contact | DEFAULT false |
| start_date | date | Started at company | |
| end_date | date | Left company | nullable, NULL = current |
| created_at | timestamptz | Record creation | DEFAULT now() |
| updated_at | timestamptz | Last update | DEFAULT now() |

**Notes:**
- Handles many-to-many relationships:
  - Companies can have multiple founders/employees
  - Users can be associated with multiple companies (serial entrepreneurs)
- `is_primary_contact` flags the main contact person
- `end_date = NULL` means currently active at company

**Indexes:**
```sql
CREATE INDEX idx_saif_company_people_company ON saif_company_people(company_id);
CREATE INDEX idx_saif_company_people_user ON saif_company_people(user_id);
CREATE INDEX idx_saif_company_people_type ON saif_company_people(relationship_type);
CREATE INDEX idx_saif_company_people_primary ON saif_company_people(is_primary_contact) WHERE is_primary_contact = true;
```

**Unique Constraint:**
```sql
-- Prevent duplicate active relationships
CREATE UNIQUE INDEX idx_unique_active_company_user
ON saif_company_people(company_id, user_id)
WHERE end_date IS NULL;
```

**Trigger:**
```sql
CREATE TRIGGER update_saif_company_people_updated_at
  BEFORE UPDATE ON saif_company_people
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();
```

## Application-Specific Tables

### SAIFCRM Tables (Nick's CRM)

```
saifcrm_applications
├── References saif_companies
├── application_stage
├── submitted_date
└── CRM workflow fields

saifcrm_votes
├── References saif_users (partner voting)
├── References saifcrm_applications
└── Vote data

saifcrm_deliberations
├── References saifcrm_applications
└── Deliberation notes

saifcrm_meeting_notes
├── References saif_companies or saif_users
└── Meeting content
```

### Saifface Tables (Community Platform)

```
saifface_connections
├── founder_id (FK to saif_users)
├── connected_founder_id (FK to saif_users)
├── status ('pending', 'accepted', 'declined')
└── Founder networking relationships

saifface_posts (future)
├── author_id (FK to saif_users)
├── content
└── Community posts/updates
```

## Database Functions

### 1. update_updated_at()
Auto-updates the `updated_at` timestamp

```sql
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
```

### 2. handle_new_user()
Auto-creates saif_users record when auth.users created

```sql
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO saif_users (id, email, role, status)
  VALUES (
    NEW.id,
    NEW.email,
    'founder', -- default role
    'active'   -- or 'pending' if approval required
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();
```

### 3. is_partner()
Helper for RLS policies

```sql
CREATE OR REPLACE FUNCTION is_partner()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM saif_users
    WHERE id = auth.uid() AND role = 'partner'
  )
$$ LANGUAGE sql SECURITY DEFINER STABLE;
```

### 4. is_founder()
Helper for RLS policies

```sql
CREATE OR REPLACE FUNCTION is_founder()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM saif_users
    WHERE id = auth.uid() AND role = 'founder'
  )
$$ LANGUAGE sql SECURITY DEFINER STABLE;
```

## Storage Buckets

### saif-avatars
User profile photos

**Configuration:**
- Public: false (requires authentication)
- File size limit: 5MB
- Allowed MIME types: image/jpeg, image/png, image/webp
- File structure: `{user_id}/avatar.{ext}`

### saif-company-logos
Company logos

**Configuration:**
- Public: false (requires authentication)
- File size limit: 2MB
- Allowed MIME types: image/jpeg, image/png, image/svg+xml
- File structure: `{company_id}/logo.{ext}`

## Access Control (RLS)

### User Roles & Access Patterns

**Partners (SAIF employees):**
- Full access to all tables in CRM and Saifface
- Can edit any user profile
- Can manage companies and investments
- Can view all data

**Founders (Portfolio company founders):**
- Access to Saifface only (not CRM)
- Can view other active founders
- Can edit own profile
- Can view own company data (read-only)
- Cannot access investment details

**Prospects (Evaluating companies):**
- Very limited access
- Can edit own profile only
- No access to community features

**Advisors:**
- Case-by-case access
- Generally read-only

### Example RLS Policies

```sql
-- Users can view active profiles
CREATE POLICY "View active profiles"
ON saif_users FOR SELECT
TO authenticated
USING (status = 'active' OR id = auth.uid());

-- Users can update own profile
CREATE POLICY "Update own profile"
ON saif_users FOR UPDATE
TO authenticated
USING (id = auth.uid())
WITH CHECK (
  id = auth.uid()
  AND role = (SELECT role FROM saif_users WHERE id = auth.uid())
);

-- Partners can update any profile
CREATE POLICY "Partners update any profile"
ON saif_users FOR UPDATE
TO authenticated
USING (is_partner())
WITH CHECK (is_partner());
```

## Common Queries

### Get user with their companies
```sql
SELECT
  u.*,
  json_agg(
    json_build_object(
      'company', c.name,
      'role', cp.relationship_type,
      'title', cp.title
    )
  ) as companies
FROM saif_users u
LEFT JOIN saif_company_people cp ON cp.user_id = u.id AND cp.end_date IS NULL
LEFT JOIN saif_companies c ON c.id = cp.company_id
WHERE u.id = :user_id
GROUP BY u.id;
```

### Get company with founders and investments
```sql
SELECT
  c.*,
  json_agg(DISTINCT jsonb_build_object(
    'name', u.first_name || ' ' || u.last_name,
    'title', cp.title,
    'email', u.email
  )) FILTER (WHERE cp.relationship_type = 'founder') as founders,
  json_agg(DISTINCT jsonb_build_object(
    'date', i.investment_date,
    'amount', i.amount,
    'type', i.type,
    'round', i.round
  )) as investments
FROM saif_companies c
LEFT JOIN saif_company_people cp ON cp.company_id = c.id AND cp.end_date IS NULL
LEFT JOIN saif_users u ON u.id = cp.user_id
LEFT JOIN saif_investments i ON i.company_id = c.id
WHERE c.id = :company_id
GROUP BY c.id;
```

### Calculate total investment per company
```sql
SELECT
  c.name,
  COUNT(i.id) as num_investments,
  SUM(i.amount) as total_invested,
  SUM(i.shares) as total_shares
FROM saif_companies c
JOIN saif_investments i ON i.company_id = c.id
WHERE i.status = 'active'
GROUP BY c.id, c.name
ORDER BY total_invested DESC;
```

### Find companies by previous name
```sql
SELECT * FROM saif_companies
WHERE 'OldCompanyName' = ANY(previous_names);
```

## Migration Strategy

See `MIGRATION_README.md` for detailed migration plan and coordination with existing data.

## Future Enhancements

**Possible additions:**
- `saif_company_funding_rounds` - Track all funding rounds (not just SAIF's)
- `saif_interactions` - Log all interactions (emails, calls, meetings)
- `saif_tags` - Flexible tagging system for companies/users
- `saif_documents` - Document storage and tracking
- Audit tables for sensitive data changes
