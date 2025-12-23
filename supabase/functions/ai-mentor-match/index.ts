import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { athleteProfile, mentors } = await req.json();

    const LOVABLE_API_KEY = Deno.env.get("LOVABLE_API_KEY");
    if (!LOVABLE_API_KEY) {
      throw new Error("LOVABLE_API_KEY is not configured");
    }

    const systemPrompt = `You are an AI assistant that matches athletes with the best mentors for their needs.
Analyze the athlete's profile and available mentors, then recommend the top 5 best matches.

For each recommendation, provide:
1. mentor_id (the user_id of the mentor)
2. score (0-100 match percentage)
3. reasons (array of 2-3 specific reasons why this mentor is a good fit)

Consider:
- Athlete's position and sport
- Graduation year (closer to college = focus on recruitment mentors)
- Mentor's specialty, experience, and ratings
- Service categories that match athlete's needs

Return valid JSON only: {"recommendations": [{"mentor_id": "...", "score": 85, "reasons": ["reason1", "reason2"]}]}`;

    const userPrompt = `Athlete Profile:
- Position: ${athleteProfile.position || "Not specified"}
- Sport: ${athleteProfile.sport || "Soccer"}
- Graduation Year: ${athleteProfile.graduation_year || "Not specified"}
- GPA: ${athleteProfile.gpa || "Not specified"}
- Location: ${athleteProfile.city || ""}, ${athleteProfile.state || ""}

Available Mentors:
${mentors.map((m: any) => `
- ID: ${m.user_id}
  Name: ${m.name || "Unknown"}
  Specialty: ${m.specialty || "General"}
  Headline: ${m.headline || ""}
  Experience: ${m.years_experience || 0} years
  Rating: ${m.rating_average || 0} (${m.total_sessions || 0} sessions)
  Services: ${m.services?.map((s: any) => `${s.category}: ${s.title} ($${s.price})`).join(", ") || "None"}
`).join("\n")}

Recommend the top 5 mentors for this athlete.`;

    const response = await fetch("https://ai.gateway.lovable.dev/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${LOVABLE_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "google/gemini-2.5-flash",
        messages: [
          { role: "system", content: systemPrompt },
          { role: "user", content: userPrompt },
        ],
      }),
    });

    if (!response.ok) {
      const errorText = await response.text();
      console.error("AI Gateway error:", response.status, errorText);
      throw new Error(`AI Gateway error: ${response.status}`);
    }

    const data = await response.json();
    const content = data.choices?.[0]?.message?.content || "";

    // Parse JSON from response
    const jsonMatch = content.match(/\{[\s\S]*\}/);
    if (!jsonMatch) {
      throw new Error("Could not parse AI response");
    }

    const recommendations = JSON.parse(jsonMatch[0]);

    return new Response(JSON.stringify(recommendations), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("AI Mentor Match error:", error);
    const errorMessage = error instanceof Error ? error.message : "Unknown error";
    return new Response(
      JSON.stringify({ error: errorMessage, recommendations: [] }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
