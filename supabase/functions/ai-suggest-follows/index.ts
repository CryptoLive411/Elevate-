import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { userId, profile } = await req.json();
    
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, supabaseKey);

    // Get users the current user is already following
    const { data: following } = await supabase
      .from("followers")
      .select("following_id")
      .eq("follower_id", userId);

    const followingIds = following?.map(f => f.following_id) || [];

    // Build AI-powered query based on profile attributes
    let query = supabase
      .from("profiles")
      .select("id, full_name, username, avatar_url, position, sport, graduation_year, city, state, bio, club_team")
      .neq("id", userId)
      .limit(20);

    // Don't suggest already followed users
    if (followingIds.length > 0) {
      query = query.not("id", "in", `(${followingIds.join(",")})`);
    }

    const { data: candidates, error } = await query;
    if (error) throw error;

    // AI-style scoring algorithm based on multiple factors
    const scored = (candidates || []).map(candidate => {
      let score = 0;
      let reasons: string[] = [];

      // Same sport (highest priority)
      if (profile?.sport && candidate.sport === profile.sport) {
        score += 5;
        reasons.push("Same sport");
      }

      // Same position
      if (profile?.position && candidate.position === profile.position) {
        score += 4;
        reasons.push("Same position");
      }

      // Same graduation year
      if (profile?.graduation_year && candidate.graduation_year === profile.graduation_year) {
        score += 3;
        reasons.push("Same class");
      }

      // Same state (nearby)
      if (profile?.state && candidate.state === profile.state) {
        score += 2;
        reasons.push("Nearby");
      }

      // Same city (very nearby)
      if (profile?.city && candidate.city === profile.city) {
        score += 3;
        reasons.push("Same city");
      }

      // Same club team
      if (profile?.club_team && candidate.club_team === profile.club_team) {
        score += 4;
        reasons.push("Same club");
      }

      // Has profile picture (more active user)
      if (candidate.avatar_url) {
        score += 1;
      }

      // Has bio (more complete profile)
      if (candidate.bio) {
        score += 1;
      }

      return {
        ...candidate,
        score,
        match_reason: reasons[0] || "Athlete",
      };
    });

    // Sort by score and take top suggestions
    const topSuggestions = scored
      .filter(s => s.score > 0)
      .sort((a, b) => b.score - a.score)
      .slice(0, 10);

    return new Response(JSON.stringify({ suggestions: topSuggestions }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("AI suggest follows error:", error);
    const errorMessage = error instanceof Error ? error.message : "Unknown error";
    return new Response(
      JSON.stringify({ error: errorMessage }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
