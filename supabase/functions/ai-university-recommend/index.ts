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
    const { userId } = await req.json();
    const LOVABLE_API_KEY = Deno.env.get("LOVABLE_API_KEY");
    const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
    const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    
    if (!LOVABLE_API_KEY) {
      throw new Error("LOVABLE_API_KEY is not configured");
    }

    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

    // Fetch athlete profile
    const { data: profile, error: profileError } = await supabase
      .from("profiles")
      .select("*")
      .eq("id", userId)
      .single();

    if (profileError || !profile) {
      return new Response(JSON.stringify({ error: "Profile not found" }), {
        status: 404,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Fetch all universities
    const { data: universities, error: uniError } = await supabase
      .from("universities")
      .select("*");

    if (uniError || !universities) {
      throw new Error("Failed to fetch universities");
    }

    const systemPrompt = `You are an expert college athletic recruiting advisor. Analyze the athlete profile and university list to recommend the best matches.

ATHLETE PROFILE:
- GPA: ${profile.gpa || "Unknown"}
- Graduation Year: ${profile.graduation_year || "Unknown"}
- Position: ${profile.position || "Not specified"}
- State: ${profile.state || "Unknown"}
- Sport: ${profile.sport || "Soccer"}
- Height: ${profile.height_inches ? `${Math.floor(profile.height_inches / 12)}'${profile.height_inches % 12}"` : "Unknown"}
- Years Experience: ${profile.years_experience || "Unknown"}

UNIVERSITIES (format: id | name | division | avg_gpa | tuition_cents | state):
${universities.slice(0, 50).map(u => `${u.id} | ${u.name} | ${u.division} | ${u.avg_gpa} | ${u.tuition_cents} | ${u.state}`).join("\n")}

Based on academic fit, athletic division preferences, location, and budget considerations, select the TOP 15 best-matching universities for this athlete.

Return a JSON array with this exact format:
[
  {
    "university_id": "uuid",
    "match_score": 95,
    "academic_score": 90,
    "athletic_score": 95,
    "budget_score": 85,
    "location_score": 80,
    "reasons": ["Great academic fit", "Strong D1 program", "In-state tuition available"]
  }
]

Only return the JSON array, no other text.`;

    const response = await fetch("https://ai.gateway.lovable.dev/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${LOVABLE_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "google/gemini-2.5-flash",
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: "Generate recommendations now." },
        ],
      }),
    });

    if (!response.ok) {
      if (response.status === 429) {
        return new Response(JSON.stringify({ error: "Rate limit exceeded. Please try again later." }), {
          status: 429,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      if (response.status === 402) {
        return new Response(JSON.stringify({ error: "AI credits exhausted. Please add credits." }), {
          status: 402,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      throw new Error("AI service error");
    }

    const aiData = await response.json();
    const content = aiData.choices?.[0]?.message?.content || "[]";
    
    // Parse the AI response
    let recommendations;
    try {
      // Extract JSON from the response (handle markdown code blocks)
      const jsonMatch = content.match(/\[[\s\S]*\]/);
      recommendations = jsonMatch ? JSON.parse(jsonMatch[0]) : [];
    } catch (e) {
      console.error("Failed to parse AI response:", content);
      recommendations = [];
    }

    // Store recommendations in the database
    if (recommendations.length > 0) {
      // Clear old recommendations
      await supabase
        .from("ai_university_recommendations")
        .delete()
        .eq("user_id", userId);

      // Insert new recommendations
      const inserts = recommendations.map((rec: any) => ({
        user_id: userId,
        university_id: rec.university_id,
        match_score: rec.match_score,
        academic_score: rec.academic_score,
        athletic_score: rec.athletic_score,
        budget_score: rec.budget_score,
        location_score: rec.location_score,
        reasons: rec.reasons,
      }));

      const { error: insertError } = await supabase
        .from("ai_university_recommendations")
        .insert(inserts);

      if (insertError) {
        console.error("Failed to insert recommendations:", insertError);
      }
    }

    return new Response(JSON.stringify({ 
      success: true, 
      count: recommendations.length,
      recommendations 
    }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("AI recommendation error:", error);
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : "Unknown error" }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
