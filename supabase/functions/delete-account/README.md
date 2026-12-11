Edge function `delete-account` (deployed, verify_jwt off; it checks the user's token itself).
POST with the user's access token and {"password": "..."}. It re-checks the password, then deletes the
auth user; paper_progress, user_settings and recovery_codes rows go with it (ON DELETE CASCADE).
Source is the deployed version in the Supabase dashboard (Edge Functions > delete-account).
