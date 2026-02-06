# CLUBSO Project Handover - Specification Phase Complete

> **Date**: 2026-02-04  
> **Purpose**: Context for next AI to continue development

---

## 1. Project Overview

**CLUBSO** = University club management system
- **Mobile App** (Flutter) - Students & club leaders
- **Web Admin Portal** (separate dev) - University admins
- **Backend**: Supabase (Auth, Database, Storage)

---

## 2. Completed Specifications

All specs in `materials/documentation/specification (ET)/`:

| Spec | File | Key Points |
|------|------|------------|
| **Account Management** | `user_management_spec.md` | 7-step registration, 2FA for VP/President, Digital ID QR |
| **Club Management** | `club_management_spec.md` | 3-club limit, Combined Discovery tab, Leadership transfer |
| **Event Management** | `event_management_spec.md` | QR signature validation, Offline cache, Agenda structure |
| **Badges** | `badges_spec.md` | 7 MVP badges, App-side real-time triggers |

---

## 3. Architecture Decisions

### Folder Structure: Feature-First
```
lib/
├── core/           # Router, theme, services
├── features/       # Domain-organized (auth, club, event, social, badges, etc.)
└── shared/         # Cross-feature widgets/models
```

### State Management
- **Riverpod** for state
- **GoRouter** for navigation
- **Freezed** for models

---

## 4. Key Business Rules

| Rule | Description |
|------|-------------|
| 3-club limit | Students can join max 3 clubs |
| 2FA mandatory | For VP, President, Admin roles |
| QR signature | `clubso://student/{id}` prefix |
| MomentBucket | Only if check-in enabled, 24h after event |
| Badge triggers | App-side (not Supabase triggers) |
| Event delay | Requires Management verification |

---

## 5. What's NOT Started

- [ ] Social/Posts Specification
- [ ] AI Assistant Specification
- [ ] Actual code implementation of features

---

## 6. Important References

| Doc | Location |
|-----|----------|
| Class Specs (30+ classes) | `materials/documentation/class_specifications.md` |
| Project Context | `materials/documentation/CONVERSATION_CONTEXT.md` |
| File Structure Guide | `materials/documentation/file_structure_.md` |
| UML Diagram | `materials/documentation/diagrams/complete_class_diagram.mmd` |

---

## 7. Supabase Notes

- 28+ tables exist
- RLS configured per `materials/documentation/rls_configuration.md`
- Need to check schema consistency later

---

## 8. User Preferences

- **Consultation-first**: Always discuss before coding
- **Documentation emphasis**: Clear specs before implementation
- **Naming**: Use "Badges" not "Gamification"
- **UI**: Bottom sheets over full-screen dialogs

---

## 9. Next Steps

1. Review existing specs in `specification (ET)/`
2. Complete Social/Posts spec if needed
3. Begin implementing features based on specs
4. Start with Auth feature (registration/login flows)

---

*Refer to the specification documents for detailed flows and business rules.*
