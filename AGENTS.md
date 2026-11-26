# Project Architecture Rules

- Keep direct profile reads owner/admin-scoped; use the fixed-search-path public-profile RPC for non-sensitive display fields because row policies cannot hide individual profile columns.
- Use the fixed-search-path room-membership helper in roster policies to avoid recursive row-policy checks while limiting rosters to members, room creators, and admins.