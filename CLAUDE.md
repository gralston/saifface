# Saifface Project

## Project Overview
Saifface is a private social networking application for SAIF Ventures and its portfolio companies. It serves as a community platform where founders of SAIF-funded companies can:
- Create and manage their profiles with photos and bios
- Discover and connect with other founders in the SAIF portfolio
- Share information about their companies
- Build relationships within the SAIF venture community

**Target Users:**
- Founders of SAIF portfolio companies
- SAIF Ventures team members

**Core Functionality:**
- User profile creation and management
- Photo uploads
- Company information and bios
- Member discovery and search
- Community directory

## Technology Stack

**Frontend:**
- Next.js (React framework with SSR/SSG)
- React for UI components
- TypeScript (recommended for type safety)
- Tailwind CSS or similar for styling

**Backend:**
- Supabase (Backend-as-a-Service)
  - PostgreSQL database
  - Built-in authentication with email verification
  - Row Level Security (RLS) for access control
  - Storage for photo uploads
  - Real-time subscriptions (optional)
  - RESTful API and/or GraphQL

**Key Advantages:**
- Supabase provides auth with email verification out of the box
- Supabase Storage handles photo uploads securely
- PostgreSQL with RLS ensures data privacy
- Next.js API routes for custom backend logic if needed
- Easy deployment (Vercel for Next.js, Supabase hosted)

**Deployment:**
- Frontend: Vercel (optimized for Next.js)
- Backend: Supabase Cloud

## Project Structure
```
saifface/
├── [Add your directory structure as it develops]
```

## Authentication Flow
1. **Registration**
   - Founders register using company or personal email
   - System sends verification email with confirmation link
   - User must verify email before accessing the platform

2. **Login/Logout**
   - Standard email/password login
   - Secure session management
   - Clean logout functionality

3. **Post-Login Access**
   - Add/edit profile information
   - Upload photo
   - Search and browse other founders
   - View community directory

## Key Features to Implement
1. Email-based registration with verification
2. Login/logout system with session management
3. Profile management (photo, bio, company info)
4. Founder search and discovery
5. Member directory and browsing
6. Photo upload and storage
7. Admin controls for SAIF team
8. Privacy and access control (SAIF community only)

## Security Considerations
- Authentication required for all access
- Restricted to SAIF portfolio founders and team
- Secure photo uploads
- Data privacy compliance

## Development Workflow
[Add setup, testing, and deployment instructions as project develops]

## Design Guidelines

**Brand Alignment:** UI should match the look and feel of the SAIF website (saif.vc)

**Reference Site:** https://saif.vc

**Design Characteristics from SAIF Website:**

*Color Scheme:*
- Minimalist palette with whites and neutrals
- Dark text for readability
- Clean, professional appearance

*Typography:*
- **Montserrat font family** (weights 100-900)
- Geometric sans-serif for modern, tech-forward aesthetic
- Clear hierarchy and flexibility

*Layout Style:*
- Card-based grid system
- Modular, scannable design
- Responsive breakpoints (991px desktop, 767px tablet, 479px mobile)
- Clean spacing and alignment

*Visual Elements:*
- Card-carousel pattern for browsing
- Logo/brand mark prominently featured
- Consistent heading and descriptive tagline structure
- Left-aligned navigation with mobile menu toggle

*Overall Aesthetic:*
- Professional yet approachable
- Emphasizes clarity and trust
- Modern and contemporary
- Spacious layouts with clear content hierarchy

## Important Notes
- This is a private community platform, not public-facing
- Focus on ease of use for busy founders
- Full name: Safe Artificial Intelligence Fund (SAIF)
