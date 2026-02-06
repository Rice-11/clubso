# AI Assistant Module Specification

> **Module**: AI Assistant Domain  
> **Status**: Draft v1.0  
> **Last Updated**: 2026-02-05

---

## 1. Overview

The AI Assistant provides personalized club and event recommendations via a conversational interface, with strict privacy through local-only storage.

### Entities Involved
| Entity | Role |
|--------|------|
| **ChatSession** | Local conversation container |
| **ChatMessage** | Individual messages (user + AI) |
| **StudentContext** | User data for personalization |

---

## 2. Key Privacy Features

| Feature | Description |
|---------|-------------|
| **Local Storage Only** | Chat data stored on device, never sent to server |
| **Session-Based Deletion** | History cleared when user starts new session or closes chat |
| **No Cloud Sync** | Conversations do not sync across devices |
| **Anonymized Context** | Only aggregated preferences sent for recommendations |

---

## 3. Student Functionalities

### 3.1 Access AI Assistant

| Item | Description |
|------|-------------|
| **Trigger** | Pull-down gesture on Discovery tab |
| **UI** | Chat interface slides down from top |
| **Indicator** | Subtle hint animation on first use |

### 3.2 Chat Interface

| Item | Description |
|------|-------------|
| **Input** | Text input with send button |
| **Output** | AI responses with club/event cards |
| **Quick Actions** | Predetermined prompt buttons (see §3.5) |
| **History** | Current session only (cleared on new session) |

### 3.3 Ask for Recommendations

| Question Type | Example | Response |
|---------------|---------|----------|
| Club recommendations | "Which clubs should I join?" | List based on interests |
| Event suggestions | "What events are happening this week?" | Filtered by preferences |

### 3.4 View Recommendation Cards

| Item | Description |
|------|-------------|
| **Club Card** | Name, category, member count, "View" button |
| **Event Card** | Title, date, club name, "Register" button |
| **Tap Action** | Navigate to Club/Event detail |

### 3.5 Quick Action Buttons

| Button | Action |
|--------|--------|
| 🎯 "Recommend clubs for me" | AI suggests clubs based on interests |
| 📅 "Events this week" | Lists upcoming events |
| 🏆 "Popular clubs" | Shows top clubs by member count |

---

## 4. Context Used for Recommendations

| Data Point | Source | Purpose |
|------------|--------|---------|
| Interests | Student profile | Match club categories |
| Faculty | Student profile | Academic-related clubs |
| Joined Clubs | Club memberships | Avoid recommending joined clubs |
| Attended Events | Event registrations | Suggest similar events |
| Badges | EarnedBadge | Activity pattern analysis |

> **Privacy**: Context is processed locally. Only anonymized preferences sent for AI inference.

---

## 5. AI Capabilities

### 5.1 RAG (Retrieval-Augmented Generation)

| Item | Description |
|------|-------------|
| **Index** | Club descriptions, event details |
| **Updates** | Index refreshed weekly |
| **Scope** | **User's university ONLY** - strict filtering by uni_id |

> ⚠️ **Critical**: RAG must filter by `uni_id` to prevent cross-university data leakage.

### 5.2 Response Types

| Type | Description |
|------|-------------|
| Text | Conversational answer |
| Club List | Clickable club cards |
| Event List | Clickable event cards |
| Fallback | "I'm having trouble connecting. Please try again later." |

---

## 6. Business Rules Summary

| ID | Rule |
|----|------|
| AI1 | Chat data stored **locally only** |
| AI2 | History cleared on **new session** (not time-based) |
| AI3 | No chat data synced to cloud |
| AI4 | Recommendations based on student context |
| AI5 | Pull-down gesture activates assistant |
| AI6 | Max **50 messages** per session |
| AI7 | Response time target: **< 3 seconds** |
| AI8 | RAG data filtered by **user's university only** |
| AI9 | Fallback message shown when AI unavailable |

---

## 7. ChatSession Schema (Local)

```dart
ChatSession {
  id: String (local UUID)
  startedAt: DateTime
  messages: List<ChatMessage>
  isActive: Boolean
}
```

---

## 8. ChatMessage Schema (Local)

```dart
ChatMessage {
  id: String (local UUID)
  sessionId: String
  role: MessageRole  // user, assistant
  content: String
  timestamp: DateTime
  recommendations: List<Recommendation>?  // club/event IDs
}
```

---

## 9. Resolved Questions

| Question | Resolution |
|----------|------------|
| Where is chat stored? | Device only (SharedPreferences/Hive) |
| How long kept? | Cleared on new session |
| Cross-device sync? | ❌ No |
| Can user export chat? | ❌ No |
| Offline mode? | ❌ Requires internet for AI inference |
| Quick action buttons? | ✅ Yes - predetermined prompts |
| Rate recommendations? | ❌ No |
| Fallback when unavailable? | ✅ Yes - error message shown |
| Cross-university data? | ❌ Strictly filtered by uni_id |

---

*Updated per user feedback - 2026-02-05*
