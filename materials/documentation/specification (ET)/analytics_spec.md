# Analytics Module Specification

> **Module**: Analytics Domain  
> **Status**: Draft v1.0  
> **Last Updated**: 2026-02-05

---

## 1. Overview

The Analytics module provides insights into club activity, student participation, and system health.

### Entities Involved
| Entity | Role |
|--------|------|
| **ClubHealthReport** | Monthly club activity metrics |
| **ParticipationSummary** | Student's co-curricular portfolio |

---

## 2. Club Health Score

### 2.1 Purpose
Measure club activity to identify thriving vs inactive clubs.

### 2.2 Algorithm

| Component | Weight | Metric |
|-----------|--------|--------|
| Events | 40% | Events held in past 30 days |
| Active Members | 40% | Members attending ≥1 event in past 30 days |
| Posts | 20% | Posts published in past 30 days |

```
Health Score = (Events × 0.4) + (ActiveMemberRatio × 0.4) + (Posts × 0.2)
```

### 2.3 Health Status

| Status | Score Range | Minimum Threshold | Action |
|--------|-------------|-------------------|--------|
| 🟢 **Healthy** | 70 - 100 | ≥1 event + ≥4 posts/month | No action needed |
| 🟡 **At Risk** | 30 - 69 | Below threshold | Leader warned |
| 🔴 **Ghost** | 0 - 29 | No activity | Admin review |

### 2.4 Calculation Schedule
| Item | Description |
|------|-------------|
| Frequency | Monthly (end of month) |
| Stored In | `ClubHealthReport` table |
| Trigger | Scheduled job via Supabase Edge Function |

---

## 3. Student Functionalities

### 3.1 View Participation Summary

| Item | Description |
|------|-------------|
| **Location** | Profile → My Activity |
| **Content** | Events attended, clubs joined, badges earned |

#### Summary Data
| Metric | Description |
|--------|-------------|
| Total Events | Count of attended events |
| Total Clubs | Count of active memberships |
| Badges Earned | Count + showcase |
| Volunteer Hours | Sum from volunteer events |

---

## 4. Leader Functionalities

### 4.1 View Club Dashboard

| Item | Description |
|------|-------------|
| **Location** | Club Management → Dashboard |
| **Access** | President, Vice President |

#### Dashboard Metrics
| Metric | Description |
|--------|-------------|
| Current Health Score | Latest score + trend arrow |
| Member Count | Total + active (attended event this month) |
| Event Stats | Events this month, avg attendance |
| Post Engagement | Posts this month, total comments |
| Top Badges | Most common badges among members |

### 4.2 View Member Activity

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps on member |
| **Shows** | Events attended, badges in this club |

---

> **Note**: Admin functionalities (View All Clubs Health, Ghost Club Management, Report Generation) are handled by teammate's Admin module.

## 6. Business Rules Summary

| ID | Rule |
|----|------|
| A1 | Health Score calculated **monthly** |
| A2 | Score = Events 40% + Active Members 40% + Posts 20% |
| A3 | Healthy requires **≥1 event + ≥4 posts** per month |
| A4 | Ghost clubs (<30 score) flagged for admin review |
| A5 | At Risk clubs (30-69) trigger leader notification |
| A6 | Health history stored for **12 months** |
| A7 | ParticipationSummary viewable by student only |

---

## 7. ClubHealthReport Schema

```dart
ClubHealthReport {
  id: UUID
  clubId: UUID (FK)
  calculatedAt: DateTime
  eventCountMonth: Integer
  activeMemberCount: Integer
  totalMemberCount: Integer
  postCountMonth: Integer
  healthScore: Integer (0-100)
  status: HealthStatus  // healthy, at_risk, ghost
  previousScore: Integer?
}
```

---

## 8. ParticipationSummary Schema

```dart
ParticipationSummary {
  id: UUID
  studentId: UUID (FK)
  totalEventsAttended: Integer
  totalClubsJoined: Integer
  totalBadgesEarned: Integer
  volunteerHours: Float
  lastUpdated: DateTime
}
```

---

## 7. Resolved Questions

| Question | Resolution |
|----------|------------|
| Who sees health scores? | Leader sees own club, Admin sees all |
| How often calculated? | Monthly |
| Historical data retention? | 12 months |
| Student university ranking? | ❌ No - avoid competition |
| Week-over-week trends? | ❌ Keep it simple, monthly only |
| Minimum for Healthy? | ≥1 event + ≥4 posts per month |

---

*Updated per user feedback - 2026-02-05*
