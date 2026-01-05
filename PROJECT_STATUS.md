# Saifface Project - Current Status

**Last Updated:** December 31, 2024
**Status:** Ready for Migration & Development

---

## 🎯 Project Overview

Saifface is a private social networking platform for SAIF Ventures portfolio founders and partners. It allows founders to create profiles, upload photos, connect with each other, and view the SAIF community.

**Technology Stack:**
- **Frontend:** Next.js 15 + TypeScript + Tailwind CSS
- **Backend:** Supabase (PostgreSQL + Auth + Storage)
- **Design:** Montserrat font, minimalist palette (matching saif.vc)

---

## ✅ Completed: Database Schema & Migrations

### Core Shared Tables (Ready to Deploy)

All migration files are in `supabase/migrations_v2/`:

1. **saif_users** (Enhanced) - All users across applications
   - Partners (mike, geoff, nick)
   - Founders (~60-100 from parsed data)
   - Fields: role, status, first/last name, bio, avatar, social links, etc.

2. **saif_companies** (~250 companies) - Single source of truth for all companies
   - Migrated from saifcrm_applications (prospects)
   - Migrated from saifcrm_investments (portfolio)
   - Fields: name, previous_names[], description, website, YC_batch, location, stage, etc.

3. **saif_investments** (31 investments) - Enhanced investment tracking
   - Copied from saifcrm_investments
   - New fields: type (safe/note/equity), shares, valuation, exit info, etc.
   - Parsed terms to extract deal types and caps

4. **saif_company_people** (~60-100 relationships) - User-company relationships
   - Links founders to their companies
   - Supports multiple founders per company
   - Supports serial entrepreneurs (multiple companies)

### Security & Access Control

- **RLS policies** for all tables (partners see everything, founders see portfolio only)
- **Storage policies** for avatars and logos
- **Helper functions** (is_partner, is_founder, get_user_role)

### Migration Files Created

| File | Description | Status |
|------|-------------|--------|
| 001_enhance_saif_users.sql | Add columns to existing table | ✅ Ready |
| 002_create_saif_companies.sql | Create & migrate company data | ✅ Ready |
| 003_create_saif_investments.sql | Create & migrate investments | ✅ Ready |
| 004_create_company_people.sql | Create junction table | ✅ Ready |
| 005_parse_founders.sql | Parse founders from text fields | ✅ Ready |
| 006_create_rls_policies.sql | Enable RLS & create policies | ✅ Ready |
| 007_create_storage_buckets.sql | Storage setup & policies | ✅ Ready |
| 000_RUN_ALL_MIGRATIONS.md | Complete migration guide | ✅ Ready |

**Estimated Migration Time:** 20-30 minutes
**Impact:** Non-destructive (creates new tables, enhances existing)

---

## ✅ Completed: Next.js Application Setup

### Project Structure

```
saifface/
├── app/
│   ├── auth/
│   │   ├── login/page.tsx         ✅ Login page
│   │   ├── signup/page.tsx        ✅ Signup with email verification
│   │   ├── verify/page.tsx        ✅ Email verification handler
│   │   └── reset-password/        📝 To build
│   ├── dashboard/                  📝 To build
│   ├── profile/
│   │   ├── claim/                  📝 To build (claiming flow)
│   │   └── edit/                   📝 To build (profile editor)
│   ├── companies/                  📝 To build (directory)
│   ├── globals.css                 ✅ Montserrat font, SAIF styling
│   ├── layout.tsx                  ✅ Root layout
│   └── page.tsx                    ✅ Landing page
├── lib/
│   ├── supabase/
│   │   ├── client.ts               ✅ Browser client
│   │   ├── server.ts               ✅ Server client
│   │   └── middleware.ts           ✅ Auth middleware
│   └── types/
│       └── database.ts             ✅ TypeScript types
├── components/                      📝 To build (reusable UI)
├── middleware.ts                    ✅ Auth protection
├── CLAUDE.md                        ✅ Project documentation
├── DATABASE_SCHEMA.md               ✅ Complete schema reference
└── supabase/
    ├── migrations_v2/              ✅ All migration files
    └── MIGRATION_README.md          ✅ Migration strategy
```

### Authentication Flow (Built)

1. **Signup** (`/auth/signup`)
   - ✅ Founder enters email, password, name
   - ✅ Creates auth.users record
   - ✅ Sends verification email
   - ✅ Redirects to "check your email" screen

2. **Email Verification** (`/auth/verify`)
   - ✅ User clicks link in email
   - ✅ Supabase verifies email
   - ✅ Redirects to profile claiming flow

3. **Login** (`/auth/login`)
   - ✅ Email/password authentication
   - ✅ Checks email verification
   - ✅ Redirects to dashboard

---

## 📝 Next Steps: Build Remaining UI

### 1. Profile Claiming Flow (`/profile/claim`)

**Purpose:** When founders sign up, they need to claim/link their profile to their company.

**Flow:**
1. Show welcome screen
2. Search for their company (by name)
3. Select company from results
4. Confirm they're a founder at that company
5. Submit for admin approval (or auto-approve if email matches)
6. Redirect to profile completion

**Key Features:**
- Company search/autocomplete
- Show company details for confirmation
- Handle case where company doesn't exist (contact admin)

### 2. Profile Creation/Editing (`/profile/edit`)

**Purpose:** Let founders complete their profiles with rich information.

**Fields to Build:**
- Photo upload (avatar)
- Bio (textarea)
- Title (e.g., "CEO", "Co-founder")
- LinkedIn URL
- Twitter/X handle
- Mobile phone
- Location

**Features:**
- Image upload with preview
- Crop/resize avatar
- Real-time save
- Character limits on bio

### 3. Company Directory (`/companies`)

**Purpose:** Browse all portfolio companies in the SAIF network.

**Features:**
- Card grid layout (like saif.vc)
- Company logo, name, tagline
- Filter by industry, location, AI safety
- Search by name
- Click to view company detail page

**Company Detail Page:**
- Company info
- List of founders with photos
- Recent activity/updates (future)

### 4. Main Dashboard (`/dashboard`)

**Purpose:** Landing page after login - personalized for each user.

**For Founders:**
- Welcome message with name
- Quick stats (# of companies, # of founders)
- Recent founders who joined
- Search bar to find companies/founders
- Your company card
- Discover similar companies

**For Partners:**
- Portfolio overview
- Recent founder signups
- Quick access to CRM
- Company stats

---

## 🚀 Deployment Checklist

### Before Running Migrations

- [ ] **Review with Nick** - all migration files
- [ ] **Backup database** - full snapshot
- [ ] **Staging test** - if environment available
- [ ] **Schedule window** - low-traffic time

### Run Migrations

Follow `supabase/migrations_v2/000_RUN_ALL_MIGRATIONS.md`:

1. Run migrations 001-007 in order
2. Create storage buckets manually (saif-avatars, saif-company-logos)
3. Verify data migrated correctly
4. Test RLS policies

### Nick's CRM Updates

Nick needs to update queries to use new tables:
- `saifcrm_investments` → `saif_investments`
- Inline `company_name` → FK to `saif_companies`
- Add founder lookups from `saif_company_people`

**Estimated time:** 1-2 hours of code updates

### Post-Migration

- [ ] Verify 3 partners exist with role='partner'
- [ ] Verify ~60-100 founders created
- [ ] Verify ~250 companies created
- [ ] Verify ~31 investments migrated
- [ ] Test login as partner
- [ ] Test signup as new founder

---

## 🎨 UI/UX Guidelines

### Design System (Match saif.vc)

**Colors:**
- Background: White (#FFFFFF)
- Text: Dark gray (#171717)
- Primary: Black (#000000)
- Borders: Light gray (#E5E5E5)

**Typography:**
- Font: Montserrat (weights 300-700)
- Headings: Bold (700)
- Body: Regular (400)
- Small text: Light (300)

**Layout:**
- Card-based grid system
- Spacious layouts (generous padding)
- Responsive breakpoints: 991px, 767px, 479px
- Clean, minimal aesthetic

**Components Needed:**
- Company card (with logo, name, description)
- User card (with avatar, name, title)
- Search bar
- Filter dropdowns
- Modal dialogs (for claiming, editing)
- Image upload widget
- Loading states
- Empty states

---

## 📊 Current Data Summary

**From Nick's Database (before migration):**
- 3 partners (mike, geoff, nick)
- 223 company applications
- 31 portfolio investments
- 652 votes
- 108 deliberations

**After Migration (Estimated):**
- 3 partners + ~60-100 founders = ~103 total users
- ~250 unique companies (deduplicated)
- 31 enhanced investments
- ~60-100 founder-company relationships

**Founders Pending Signup:**
- All parsed founders have status='pending'
- When they sign up with matching email, status → 'active'
- Can then complete profile and access platform

---

## 🔐 Security & Privacy

**Access Control:**
- Partners: Full access to everything (CRM + Saifface)
- Founders: Portfolio companies only, own profile edit
- Unauthenticated: No access

**Data Protection:**
- RLS enforced on all tables
- Email verification required
- HTTPS only
- Supabase handles password encryption

**Privacy:**
- Profiles only visible to authenticated users
- Email addresses hidden (except own profile)
- Investment details hidden from founders

---

## 📞 Support & Next Actions

### For You (Geoff)

1. **Review migrations** with Nick
2. **Schedule migration** window
3. **Run migrations** (20-30 min)
4. **Build remaining UI** (profile claiming, directory, dashboard)
5. **Test with pilot founders**

### For Nick

1. **Review migration impact** on CRM
2. **Update CRM code** to use new tables
3. **Test CRM** after migration
4. **Help invite** founders to platform

### Questions to Resolve

- Should founder signup be auto-approved or require partner approval?
- What happens if a founder's company isn't in the system?
- Should we allow founders to add new companies themselves?
- Do we want founder-to-founder messaging? (future feature)
- Should there be a feed/timeline of updates? (future feature)

---

## 📈 Success Metrics

**Launch Goals:**
- 20+ founders signed up (out of ~60)
- All 31 portfolio companies have at least one founder
- 100% of founders have completed profiles (photo + bio)
- 50+ founder-to-founder profile views
- Zero security incidents

**Future Enhancements:**
- Founder messaging
- Company updates feed
- Event calendar (SAIF events, founder meetups)
- Resource library
- Founder-only content (playbooks, templates)

---

## 🎉 Ready to Launch!

**What's Done:**
✅ Complete database schema designed
✅ All migration scripts ready
✅ Next.js project initialized
✅ Authentication flow built
✅ Supabase configured
✅ Security policies defined

**What's Next:**
📝 Run migrations (20-30 min)
📝 Build profile claiming UI (4-6 hours)
📝 Build company directory (4-6 hours)
📝 Build dashboard (4-6 hours)
📝 Testing & polish (4-6 hours)

**Total Time to Launch:** 1-2 weeks

Let's build this! 🚀
