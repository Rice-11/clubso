#!/usr/bin/env python3
"""
Badge Seeding Script for CLUBSO (TAR UMT)
Seeds the `badges` table with badge definitions and the `earned_badges` table
by assigning badges to existing students based on their club memberships and roles.

Requirements:
    pip install supabase python-dotenv

Usage:
    python seed_badges.py

Environment variables (create .env file in this directory):
    SUPABASE_URL=https://jynbmqyqkxvopwjfpjxb.supabase.co
    SUPABASE_SERVICE_KEY=your_service_role_key
"""
import os
import random
from datetime import datetime, timedelta, timezone
from dotenv import load_dotenv
from supabase import create_client, Client

# Load environment variables from .env file in the scripts directory
script_dir = os.path.dirname(os.path.abspath(__file__))
dotenv_path = os.path.join(script_dir, '.env')
load_dotenv(dotenv_path)

# Configuration
SUPABASE_URL = os.getenv("SUPABASE_URL", "https://jynbmqyqkxvopwjfpjxb.supabase.co")
SUPABASE_SERVICE_KEY = os.getenv("SUPABASE_SERVICE_KEY")
TAR_UMT_ID = "8bae6786-cc56-4b7c-8e48-12527bfac86c"

# ============================================================
# Badge Definitions
# Organized by category with rarity and conditions
# ============================================================

BADGE_DEFINITIONS = [
    # ── Leadership Badges ──────────────────────────────────────
    {
        "name": "Club President",
        "description": "Elected as president of a club. A true leader guiding the team toward greatness.",
        "category": "Leadership",
        "rarity": "legendary",
        "is_stackable": True,  # Can earn multiple if president of multiple clubs
        "icon_url": None,
    },
    {
        "name": "Vice President",
        "description": "Serving as vice president of a club. The right hand that keeps things running smoothly.",
        "category": "Leadership",
        "rarity": "epic",
        "is_stackable": True,
        "icon_url": None,
    },
    {
        "name": "Committee Member",
        "description": "Part of the committee team. The backbone of every great club.",
        "category": "Leadership",
        "rarity": "rare",
        "is_stackable": True,
        "icon_url": None,
    },

    # ── Membership Badges ──────────────────────────────────────
    {
        "name": "First Steps",
        "description": "Joined your very first club. Every journey begins with a single step!",
        "category": "Membership",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Social Butterfly",
        "description": "Joined 2 or more clubs. You love being part of the community!",
        "category": "Membership",
        "rarity": "rare",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Club Enthusiast",
        "description": "Joined 3 or more clubs. Is there a club you HAVEN'T joined?",
        "category": "Membership",
        "rarity": "epic",
        "is_stackable": False,
        "icon_url": None,
    },

    # ── Category Explorer Badges ───────────────────────────────
    {
        "name": "Scholar",
        "description": "Member of an Academic club. Knowledge is power!",
        "category": "Academic",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Culture Keeper",
        "description": "Member of an Arts & Culture club. Preserving and celebrating heritage.",
        "category": "Arts & Culture",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Sports Star",
        "description": "Member of a Sports club. Breaking a sweat and having fun!",
        "category": "Sports",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Helping Hands",
        "description": "Member of a Volunteering club. Making the world a better place.",
        "category": "Volunteering",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Faithful Heart",
        "description": "Member of a Religious club. Strengthening your spiritual journey.",
        "category": "Religious",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Curious Mind",
        "description": "Member of a Special Interest club. Following your passions!",
        "category": "Special Interest",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Discipline & Duty",
        "description": "Member of a Uniform Bodies club. Standing tall with pride.",
        "category": "Uniform Bodies",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },

    # ── Event Badges ───────────────────────────────────────────
    {
        "name": "Event Rookie",
        "description": "Attended your first event. Welcome to the action!",
        "category": "Events",
        "rarity": "common",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Event Veteran",
        "description": "Attended 3 or more events. You never miss the fun!",
        "category": "Events",
        "rarity": "rare",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Event Legend",
        "description": "Attended 5 or more events. You ARE the event scene.",
        "category": "Events",
        "rarity": "epic",
        "is_stackable": False,
        "icon_url": None,
    },

    # ── Special / Milestone Badges ─────────────────────────────
    {
        "name": "Early Bird",
        "description": "One of the first 100 users to join the platform. An OG!",
        "category": "Milestone",
        "rarity": "legendary",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "All-Rounder",
        "description": "Joined clubs from 3 or more different categories. Truly well-rounded!",
        "category": "Milestone",
        "rarity": "epic",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Team Player",
        "description": "Active member in good standing across all your clubs.",
        "category": "Milestone",
        "rarity": "rare",
        "is_stackable": False,
        "icon_url": None,
    },
    {
        "name": "Event Organizer",
        "description": "Created and organized a club event. The mastermind behind the fun!",
        "category": "Events",
        "rarity": "rare",
        "is_stackable": True,
        "icon_url": None,
    },
]


def seed_badges(supabase: Client) -> dict:
    """Seed the badges table and return a map of badge_name -> badge_id."""
    print("\n🏅 Seeding badge definitions...")

    badge_map = {}

    for badge_def in BADGE_DEFINITIONS:
        try:
            result = supabase.table("badges").upsert(
                {
                    "name": badge_def["name"],
                    "description": badge_def["description"],
                    "category": badge_def["category"],
                    "rarity": badge_def["rarity"],
                    "is_stackable": badge_def["is_stackable"],
                    "icon_url": badge_def["icon_url"],
                },
                on_conflict="name",
            ).execute()

            badge_id = result.data[0]["id"]
            badge_map[badge_def["name"]] = badge_id
            print(f"  ✅ {badge_def['rarity'].upper():>10} │ {badge_def['name']}")

        except Exception as e:
            print(f"  ❌ Failed to seed badge '{badge_def['name']}': {e}")

    print(f"\n  📊 Total badges seeded: {len(badge_map)}")
    return badge_map


def get_tarumt_membership_data(supabase: Client) -> list:
    """
    Fetch all TARUMT students with their club memberships.
    Returns a list of dicts with student_id, profile_id, club_id, club_category, role.
    """
    print("\n📡 Fetching TARUMT student & membership data...")

    # Fetch all memberships joined with club info for TARUMT
    # We need to paginate since there are 8000+ memberships
    all_memberships = []
    page_size = 1000
    offset = 0

    while True:
        result = supabase.table("club_memberships").select(
            "student_id, profile_id, club_id, role, club!inner(university_id, category)"
        ).eq(
            "club.university_id", TAR_UMT_ID
        ).eq(
            "status", "active"
        ).range(offset, offset + page_size - 1).execute()

        if not result.data:
            break

        all_memberships.extend(result.data)
        if len(result.data) < page_size:
            break
        offset += page_size

    print(f"  📊 Fetched {len(all_memberships)} active memberships")
    return all_memberships


def get_event_registration_data(supabase: Client) -> dict:
    """
    Fetch event registration counts per student for TARUMT events.
    Returns dict: student_id -> count of events attended.
    """
    print("\n📡 Fetching event registration data...")

    result = supabase.table("event_registrations").select(
        "student_id, event!inner(university_id)"
    ).eq(
        "event.university_id", TAR_UMT_ID
    ).execute()

    # Count events per student
    student_event_counts = {}
    for reg in result.data:
        sid = reg["student_id"]
        if sid:
            student_event_counts[sid] = student_event_counts.get(sid, 0) + 1

    print(f"  📊 Found {len(student_event_counts)} students with event registrations")
    return student_event_counts


def get_event_creators(supabase: Client) -> set:
    """Get profile IDs of students who created events."""
    print("\n📡 Fetching event creators...")

    result = supabase.table("event").select(
        "created_by_id"
    ).eq(
        "university_id", TAR_UMT_ID
    ).execute()

    creators = {e["created_by_id"] for e in result.data if e["created_by_id"]}
    print(f"  📊 Found {len(creators)} event creators")
    return creators


def get_earliest_students(supabase: Client, limit: int = 100) -> set:
    """Get the earliest registered student IDs for the 'Early Bird' badge."""
    print(f"\n📡 Fetching first {limit} students...")

    result = supabase.table("student").select(
        "id"
    ).eq(
        "university_id", TAR_UMT_ID
    ).order(
        "created_at", desc=False
    ).limit(limit).execute()

    student_ids = {s["id"] for s in result.data}
    print(f"  📊 Found {len(student_ids)} early bird students")
    return student_ids


def build_student_profiles(memberships: list) -> dict:
    """
    Build a profile for each student from their memberships.
    Returns dict: student_id -> {
        profile_id, clubs_joined, categories, roles, club_details
    }
    """
    profiles = {}

    for m in memberships:
        sid = m["student_id"]
        if sid not in profiles:
            profiles[sid] = {
                "profile_id": m.get("profile_id"),
                "clubs_joined": 0,
                "categories": set(),
                "roles": [],
                "club_details": [],
            }

        category = m["club"]["category"] if isinstance(m.get("club"), dict) else None
        profiles[sid]["clubs_joined"] += 1
        if category:
            profiles[sid]["categories"].add(category)
        profiles[sid]["roles"].append(m["role"])
        profiles[sid]["club_details"].append({
            "club_id": m["club_id"],
            "role": m["role"],
            "category": category,
        })

    return profiles


def assign_badges(
    supabase: Client,
    badge_map: dict,
    student_profiles: dict,
    event_counts: dict,
    event_creators: set,
    early_birds: set,
):
    """Assign earned badges to students based on their data."""
    print("\n🎖️  Assigning badges to students...")

    total_assigned = 0
    badge_stats = {name: 0 for name in badge_map}
    earned_badges_batch = []

    # Category badge mapping
    category_badge_map = {
        "Academic": "Scholar",
        "Arts & Culture": "Culture Keeper",
        "Sports": "Sports Star",
        "Volunteering": "Helping Hands",
        "Religious": "Faithful Heart",
        "Special Interest": "Curious Mind",
        "Uniform Bodies": "Discipline & Duty",
    }

    now = datetime.now(timezone.utc)

    for student_id, profile in student_profiles.items():
        student_badges = []
        profile_id = profile["profile_id"]

        # ── Leadership Badges ──────────────────────────────────
        for detail in profile["club_details"]:
            role = detail["role"]
            if role == "president" and "Club President" in badge_map:
                student_badges.append({
                    "student_id": student_id,
                    "badge_id": badge_map["Club President"],
                    "awarded_by": None,
                    "count": 1,
                    "earned_at": (now - timedelta(days=random.randint(1, 180))).isoformat(),
                    "is_visible": True,
                    "is_showcased": random.random() > 0.3,  # 70% showcase
                })
            elif role == "vice_president" and "Vice President" in badge_map:
                student_badges.append({
                    "student_id": student_id,
                    "badge_id": badge_map["Vice President"],
                    "awarded_by": None,
                    "count": 1,
                    "earned_at": (now - timedelta(days=random.randint(1, 180))).isoformat(),
                    "is_visible": True,
                    "is_showcased": random.random() > 0.4,  # 60% showcase
                })
            elif role == "committee" and "Committee Member" in badge_map:
                student_badges.append({
                    "student_id": student_id,
                    "badge_id": badge_map["Committee Member"],
                    "awarded_by": None,
                    "count": 1,
                    "earned_at": (now - timedelta(days=random.randint(1, 180))).isoformat(),
                    "is_visible": True,
                    "is_showcased": random.random() > 0.5,  # 50% showcase
                })

        # ── Membership Badges ──────────────────────────────────
        clubs_joined = profile["clubs_joined"]

        if clubs_joined >= 1 and "First Steps" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["First Steps"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(30, 365))).isoformat(),
                "is_visible": True,
                "is_showcased": False,
            })

        if clubs_joined >= 2 and "Social Butterfly" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Social Butterfly"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(14, 300))).isoformat(),
                "is_visible": True,
                "is_showcased": random.random() > 0.6,
            })

        if clubs_joined >= 3 and "Club Enthusiast" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Club Enthusiast"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(7, 200))).isoformat(),
                "is_visible": True,
                "is_showcased": random.random() > 0.4,
            })

        # ── Category Explorer Badges ───────────────────────────
        for category in profile["categories"]:
            badge_name = category_badge_map.get(category)
            if badge_name and badge_name in badge_map:
                student_badges.append({
                    "student_id": student_id,
                    "badge_id": badge_map[badge_name],
                    "awarded_by": None,
                    "count": 1,
                    "earned_at": (now - timedelta(days=random.randint(30, 365))).isoformat(),
                    "is_visible": True,
                    "is_showcased": random.random() > 0.7,
                })

        # ── Event Badges ───────────────────────────────────────
        event_count = event_counts.get(student_id, 0)

        if event_count >= 1 and "Event Rookie" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Event Rookie"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(7, 120))).isoformat(),
                "is_visible": True,
                "is_showcased": False,
            })

        if event_count >= 3 and "Event Veteran" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Event Veteran"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(1, 60))).isoformat(),
                "is_visible": True,
                "is_showcased": random.random() > 0.5,
            })

        if event_count >= 5 and "Event Legend" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Event Legend"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(1, 30))).isoformat(),
                "is_visible": True,
                "is_showcased": True,
            })

        # ── Event Organizer Badge ──────────────────────────────
        if profile_id and profile_id in event_creators and "Event Organizer" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Event Organizer"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(1, 90))).isoformat(),
                "is_visible": True,
                "is_showcased": random.random() > 0.3,
            })

        # ── Special / Milestone Badges ─────────────────────────
        if student_id in early_birds and "Early Bird" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Early Bird"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(180, 365))).isoformat(),
                "is_visible": True,
                "is_showcased": True,
            })

        if len(profile["categories"]) >= 3 and "All-Rounder" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["All-Rounder"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(1, 120))).isoformat(),
                "is_visible": True,
                "is_showcased": random.random() > 0.3,
            })

        # Team Player: given to ~40% of active members (random selection)
        if random.random() > 0.6 and "Team Player" in badge_map:
            student_badges.append({
                "student_id": student_id,
                "badge_id": badge_map["Team Player"],
                "awarded_by": None,
                "count": 1,
                "earned_at": (now - timedelta(days=random.randint(1, 200))).isoformat(),
                "is_visible": True,
                "is_showcased": random.random() > 0.5,
            })

        earned_badges_batch.extend(student_badges)

        for sb in student_badges:
            # Find the badge name from badge_map
            for bname, bid in badge_map.items():
                if bid == sb["badge_id"]:
                    badge_stats[bname] += 1
                    break

    # ── Batch insert earned badges ─────────────────────────────
    print(f"\n  💾 Inserting {len(earned_badges_batch)} earned badges in batches...")
    batch_size = 500
    inserted = 0

    for i in range(0, len(earned_badges_batch), batch_size):
        batch = earned_badges_batch[i : i + batch_size]
        try:
            supabase.table("earned_badges").insert(batch).execute()
            inserted += len(batch)
            print(f"     ✅ Inserted batch {i // batch_size + 1} ({inserted}/{len(earned_badges_batch)})")
        except Exception as e:
            print(f"     ❌ Batch {i // batch_size + 1} failed: {str(e)[:80]}")

    # ── Print summary ──────────────────────────────────────────
    print("\n" + "=" * 55)
    print("  🏅 BADGE DISTRIBUTION SUMMARY")
    print("=" * 55)
    print(f"  {'Badge Name':<25} {'Rarity':<12} {'Awarded':<8}")
    print("  " + "-" * 51)

    for badge_def in BADGE_DEFINITIONS:
        name = badge_def["name"]
        count = badge_stats.get(name, 0)
        rarity = badge_def["rarity"]
        emoji = {"common": "⚪", "rare": "🔵", "epic": "🟣", "legendary": "🟡"}[rarity]
        print(f"  {emoji} {name:<23} {rarity:<12} {count}")

    print("  " + "-" * 51)
    print(f"  {'TOTAL':>26} {'':<12} {sum(badge_stats.values())}")
    print("=" * 55)

    return inserted


def main():
    if not SUPABASE_SERVICE_KEY:
        print("❌ Error: SUPABASE_SERVICE_KEY not set!")
        print("   Please create a .env file with:")
        print("   SUPABASE_SERVICE_KEY=your_service_role_key")
        print(f"\n   Looking for .env at: {dotenv_path}")
        print("\n   Get it from: Supabase Dashboard → Settings → API → service_role key")
        return

    key_prefix = SUPABASE_SERVICE_KEY[:20] if len(SUPABASE_SERVICE_KEY) > 20 else SUPABASE_SERVICE_KEY
    print(f"🔑 Service key loaded (prefix): {key_prefix}...")

    print("🔌 Connecting to Supabase...")
    supabase = create_client(SUPABASE_URL, SUPABASE_SERVICE_KEY)

    # Verify connection
    try:
        result = supabase.table("universities").select("name").eq("id", TAR_UMT_ID).single().execute()
        print(f"✅ Connected! University: {result.data['name']}")
    except Exception as e:
        print(f"❌ Connection failed: {e}")
        return

    # Step 1: Seed badge definitions
    badge_map = seed_badges(supabase)
    if not badge_map:
        print("❌ No badges were seeded. Aborting.")
        return

    # Step 2: Gather existing data
    memberships = get_tarumt_membership_data(supabase)
    event_counts = get_event_registration_data(supabase)
    event_creators = get_event_creators(supabase)
    early_birds = get_earliest_students(supabase, limit=100)

    # Step 3: Build student profiles from memberships
    student_profiles = build_student_profiles(memberships)
    print(f"\n  📊 Built profiles for {len(student_profiles)} unique students")

    # Step 4: Assign and insert earned badges
    total_inserted = assign_badges(
        supabase, badge_map, student_profiles,
        event_counts, event_creators, early_birds,
    )

    print(f"\n🎉 Badge seeding complete! {total_inserted} earned badges inserted.")
    print("=" * 55)
    print("  Data flow: badges → earned_badges (linked to existing students)")


if __name__ == "__main__":
    main()
