import { serve } from "https://deno.land/std@0.190.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const logStep = (step: string, details?: unknown) => {
  const detailsStr = details ? ` - ${JSON.stringify(details)}` : '';
  console.log(`[DELETE-USER-ACCOUNT] ${step}${detailsStr}`);
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    logStep("Function started");

    // Create admin client with service role key
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
      { auth: { autoRefreshToken: false, persistSession: false } }
    );

    // Verify user authentication
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) throw new Error("No authorization header provided");

    const token = authHeader.replace("Bearer ", "");
    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? ""
    );
    
    const { data: { user }, error: authError } = await supabaseClient.auth.getUser(token);
    if (authError || !user) throw new Error("User not authenticated");
    
    const userId = user.id;
    logStep("User authenticated", { userId });

    // Delete user data from all related tables
    // Order matters due to foreign key constraints
    
    const tablesToDelete = [
      // Messages & Communication
      { table: "messages", column: "sender_id" },
      { table: "threads", column: "user_a_id" },
      { table: "threads", column: "user_b_id" },
      
      // Social
      { table: "follows", column: "follower_id" },
      { table: "follows", column: "following_id" },
      { table: "post_likes", column: "user_id" },
      { table: "post_comments", column: "author_id" },
      { table: "posts", column: "author_id" },
      { table: "reel_views", column: "user_id" },
      
      // Athlete data
      { table: "athlete_saved_schools", column: "user_id" },
      { table: "athlete_college_pipeline", column: "athlete_id" },
      { table: "athlete_offers", column: "athlete_id" },
      { table: "athlete_achievements", column: "user_id" },
      { table: "athlete_rewards", column: "user_id" },
      { table: "athlete_wellness_entries", column: "athlete_id" },
      { table: "college_fit_scores", column: "athlete_id" },
      
      // Coach data
      { table: "coach_profiles", column: "user_id" },
      { table: "coach_athlete_saves", column: "coach_id" },
      { table: "coach_athlete_swipes", column: "coach_id" },
      { table: "coach_recruiting_pipeline", column: "coach_id" },
      { table: "coach_scouting_notes", column: "coach_id" },
      { table: "coach_message_templates", column: "coach_id" },
      { table: "coach_athlete_lists", column: "coach_id" },
      { table: "coach_availability", column: "coach_id" },
      { table: "coach_earnings", column: "coach_id" },
      { table: "coach_activity_log", column: "coach_id" },
      
      // Mentor data
      { table: "mentor_profiles", column: "user_id" },
      { table: "mentor_reviews", column: "mentor_id" },
      { table: "mentor_reviews", column: "reviewer_id" },
      { table: "mentor_availability", column: "mentor_id" },
      { table: "mentor_packages", column: "mentor_id" },
      { table: "mentor_session_notes", column: "mentor_id" },
      
      // Bookings & Payments
      { table: "bookings", column: "buyer_id" },
      { table: "bookings", column: "mentor_id" },
      { table: "showcase_registrations", column: "user_id" },
      
      // Parent data
      { table: "parent_profiles", column: "user_id" },
      { table: "parent_athlete_links", column: "parent_user_id" },
      { table: "parent_athlete_links", column: "athlete_user_id" },
      { table: "parent_documents", column: "parent_user_id" },
      { table: "parent_tasks", column: "parent_user_id" },
      { table: "approval_requests", column: "athlete_id" },
      
      // Academy data
      { table: "academy_athletes", column: "athlete_id" },
      { table: "academy_staff", column: "user_id" },
      
      // Notifications
      { table: "notifications", column: "user_id" },
      { table: "notifications", column: "actor_id" },
      
      // AI & Misc
      { table: "ai_chat_history", column: "user_id" },
      { table: "ai_resumes", column: "user_id" },
      { table: "ai_university_recommendations", column: "user_id" },
      { table: "subscriptions", column: "user_id" },
      { table: "activity_log", column: "actor_user_id" },
      
      // User roles (before profiles)
      { table: "user_roles", column: "user_id" },
      
      // Profile (last due to FK refs)
      { table: "profiles", column: "id" },
    ];

    let deletedCounts: Record<string, number> = {};
    
    for (const { table, column } of tablesToDelete) {
      try {
        const { data, error } = await supabaseAdmin
          .from(table)
          .delete()
          .eq(column, userId)
          .select();
        
        if (error) {
          // Log but continue - some tables might not have data
          logStep(`Warning deleting from ${table}`, { error: error.message });
        } else {
          deletedCounts[table] = (deletedCounts[table] || 0) + (data?.length || 0);
        }
      } catch (e) {
        logStep(`Error deleting from ${table}`, { error: e });
      }
    }

    logStep("Data deleted from tables", deletedCounts);

    // Delete the user from auth.users using admin API
    const { error: deleteUserError } = await supabaseAdmin.auth.admin.deleteUser(userId);
    
    if (deleteUserError) {
      logStep("Error deleting auth user", { error: deleteUserError.message });
      throw new Error(`Failed to delete user account: ${deleteUserError.message}`);
    }

    logStep("User account fully deleted", { userId });

    return new Response(
      JSON.stringify({ 
        success: true, 
        message: "Account and all associated data have been permanently deleted",
        deletedCounts 
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 200 }
    );
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error);
    logStep("ERROR", { message: errorMessage });
    return new Response(
      JSON.stringify({ success: false, error: errorMessage }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 500 }
    );
  }
});
