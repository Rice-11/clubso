# CLUBSO Color Guidelines

> **For all developers and AI assistants working on this project**

## ⚠️ Critical Rules

1. **NEVER use `#FFFFFF`** - Use `AppColors.white` (`#F8F9FA`) instead
2. **NEVER use `#000000`** - Use `AppColors.black` (`#2D3436`) instead
3. **Import colors from** `lib/core/theme/app_colors.dart`

---

## Color Palette

| Name | Hex | Usage |
|------|-----|-------|
| **Brand** | `#8AB8A0` | Primary buttons, nav indicators, brand elements (use sparingly) |
| **Brand Dark** | `#6B9B7E` | Hover states, active states, links |
| **White** | `#F8F9FA` | Backgrounds, surfaces |
| **Black** | `#2D3436` | Text, dark elements |
| **Grey** | `#E8EAED` | Borders, dividers, disabled |
| **Danger** | `#E74C3C` | Destructive actions, errors, alerts |
| **Info** | `#658BD6` | Informational dialogs, non-alarming popups |
| **Award** | `#F4B942` | Badges, achievements, celebrations |

---

## Design Principles

### Brand Color (Vercel-Style)
- Brand green should be **present but not attention-seeking**
- Use for: active nav items, primary CTAs, subtle accents
- Don't: flood the UI with green

### Semantic Separation
- **Danger (Red)**: Delete, cancel subscription, remove member
- **Info (Blue)**: "Learn more", info banners, help dialogs
- **Success (Green)**: Confirmation toasts, checkmarks
- **Award (Gold)**: Badge earned, achievement unlocked

### Blue + Green Rule
- Do NOT place blue elements directly next to green elements
- They are for different contexts, not side-by-side

---

## Code Usage

```dart
import 'package:fnypj_clubso/core/theme/theme.dart';

// Direct usage
Container(color: AppColors.brand)
Container(color: AppColors.danger)

// Via theme (preferred in widgets)
Container(color: Theme.of(context).colorScheme.primary)
Text('Error', style: TextStyle(color: AppColors.danger))
```
