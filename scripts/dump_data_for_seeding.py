#!/usr/bin/env python3
"""
Dumps existing TARUMT clubs, events, and members to a text file.
The output is used as context for an AI to generate realistic post/comment seed data.

Requirements:
    pip install supabase python-dotenv

Usage:
    python dump_data_for_seeding.py
    (outputs to seed_context.txt in same directory)
"""
import os
import json
from dotenv import load_dotenv
from supabase import create_client

script_dir = os.path.dirname(os.path.abspath(__file__))
load_dotenv(os.path.join(script_dir, '.env'))

SUPABASE_URL = os.getenv("SUPABASE_URL", "https://jynbmqyqkxvopwjfpjxb.supabase.co")
SUPABASE_SERVICE_KEY = os.getenv("SUPABASE_SERVICE_KEY")
TAR_UMT_ID = "8bae6786-cc56-4b7c-8e48-12527bfac86c"


def main():
    if not SUPABASE_SERVICE_KEY:
        print("❌ Set SUPABASE_SERVICE_KEY in scripts/.env")
        return

    sb = create_client(SUPABASE_URL, SUPABASE_SERVICE_KEY)
    out = []

    # ── 1. Clubs ──────────────────────────────────────────────
    print("📡 Fetching clubs...")
    clubs = sb.table("club").select(
        "id, name, category, description, owner_id, status"
    ).eq("university_id", TAR_UMT_ID).eq("status", "active").execute().data

    out.append("=" * 60)
    out.append("CLUBS (id | name | category | description snippet)")
    out.append("=" * 60)
    for c in clubs:
        desc = (c["description"] or "")[:80].replace("\n", " ")
        out.append(f'{c["id"]} | {c["name"]} | {c["category"]} | {desc}')

    # ── 2. Events ─────────────────────────────────────────────
    print("📡 Fetching events...")
    events = sb.table("event").select(
        "id, title, club_id, start_time, end_time, description, status"
    ).eq("university_id", TAR_UMT_ID).execute().data

    out.append("")
    out.append("=" * 60)
    out.append("EVENTS (id | title | club_id | start_time | status)")
    out.append("=" * 60)
    for e in events:
        out.append(f'{e["id"]} | {e["title"]} | {e["club_id"]} | {e.get("start_time", "")} | {e.get("status", "")}')

    # ── 3. Memberships (leaders only for posts_by_id) ─────────
    print("📡 Fetching leaders (president/VP/committee)...")
    leaders = sb.table("club_memberships").select(
        "student_id, profile_id, club_id, role"
    ).eq("status", "active").in_(
        "role", ["president", "vice_president", "committee"]
    ).execute().data

    # Also get some regular members for comments
    print("📡 Fetching regular members (sample)...")
    members = sb.table("club_memberships").select(
        "student_id, profile_id, club_id, role"
    ).eq("status", "active").eq("role", "member").limit(300).execute().data

    out.append("")
    out.append("=" * 60)
    out.append("LEADERS - for posts_by_id (student_id | profile_id | club_id | role)")
    out.append("=" * 60)
    for m in leaders:
        out.append(f'{m["student_id"]} | {m["profile_id"]} | {m["club_id"]} | {m["role"]}')

    out.append("")
    out.append("=" * 60)
    out.append("MEMBERS SAMPLE - for comment authors (student_id | profile_id | club_id | role)")
    out.append("=" * 60)
    for m in members:
        out.append(f'{m["student_id"]} | {m["profile_id"]} | {m["club_id"]} | {m["role"]}')

    # ── Write output ──────────────────────────────────────────
    output_path = os.path.join(script_dir, "seed_context.txt")
    with open(output_path, "w") as f:
        f.write("\n".join(out))

    print(f"\n✅ Dumped to {output_path}")
    print(f"   {len(clubs)} clubs, {len(events)} events, {len(leaders)} leaders, {len(members)} members")


if __name__ == "__main__":
    main()
