import { supabase } from "@/lib/supabase";

export interface PublicProfile {
  user_id: string;
  full_name: string | null;
  display_id: string | null;
  avatar_url: string | null;
}

interface PublicProfileQuery {
  p_user_ids: string[] | null;
  p_search: string | null;
  p_limit: number;
}

const getPublicProfilesRpc = (supabase as unknown as {
  rpc: (
    functionName: "get_public_profiles",
    args: PublicProfileQuery,
  ) => PromiseLike<{
    data: PublicProfile[] | null;
    error: { message: string } | null;
  }>;
}).rpc;

export async function getPublicProfiles({
  userIds,
  search,
  limit,
}: {
  userIds?: string[];
  search?: string;
  limit?: number;
}): Promise<PublicProfile[]> {
  if (userIds && userIds.length === 0) return [];

  const { data, error } = await getPublicProfilesRpc("get_public_profiles", {
    p_user_ids: userIds ?? null,
    p_search: search?.trim() || null,
    p_limit: limit ?? (userIds ? userIds.length : 100),
  });

  if (error) {
    console.warn("[publicProfiles] profile lookup failed:", error.message);
    return [];
  }

  return data ?? [];
}

export async function getPublicProfile(userId: string): Promise<PublicProfile | null> {
  const [profile] = await getPublicProfiles({ userIds: [userId], limit: 1 });
  return profile ?? null;
}