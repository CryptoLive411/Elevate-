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
    const { profile } = await req.json();
    const LOVABLE_API_KEY = Deno.env.get("LOVABLE_API_KEY");
    
    if (!LOVABLE_API_KEY) {
      throw new Error("LOVABLE_API_KEY is not configured");
    }

    const formatHeight = (inches: number | null) => {
      if (!inches) return "N/A";
      const feet = Math.floor(inches / 12);
      const remainingInches = inches % 12;
      return `${feet}'${remainingInches}"`;
    };

    const profileSummary = `
Name: ${profile.full_name || "N/A"}
Position: ${profile.position || "N/A"}
Sport: ${profile.sport || "Soccer"}
Graduation Year: ${profile.graduation_year || "N/A"}
GPA: ${profile.gpa || "N/A"}
High School: ${profile.high_school || "N/A"}
Club Team: ${profile.club_team || "N/A"}
Location: ${[profile.city, profile.state, profile.country].filter(Boolean).join(", ") || "N/A"}
Height: ${formatHeight(profile.height_inches)}
Weight: ${profile.weight_lbs ? `${profile.weight_lbs} lbs` : "N/A"}
Years of Experience: ${profile.years_experience || "N/A"}
Dominant Foot: ${profile.dominant_hand || "N/A"}
Bio: ${profile.bio || "N/A"}
    `.trim();

    const systemPrompt = `You are an expert college athletic recruiting consultant. Generate a professional, compelling athletic resume/introduction letter that an athlete can send to college coaches. The resume should:

1. Start with a strong, personalized greeting
2. Highlight the athlete's key stats and achievements
3. Express genuine interest in college soccer programs
4. Include relevant academic information (GPA, graduation year)
5. Mention athletic attributes and experience
6. Be professional but personable
7. Be concise (around 200-300 words)
8. End with a call to action for the coach

Format it as a ready-to-send message that can be copied and emailed directly to coaches.`;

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
          { role: "user", content: `Generate an athletic recruiting resume/introduction letter based on this athlete profile:\n\n${profileSummary}` },
        ],
      }),
    });

    if (!response.ok) {
      const errorText = await response.text();
      console.error("AI gateway error:", response.status, errorText);
      throw new Error("Failed to generate resume");
    }

    const data = await response.json();
    const resume = data.choices?.[0]?.message?.content || "";

    return new Response(JSON.stringify({ resume }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("Error generating resume:", error);
    const errorMessage = error instanceof Error ? error.message : "Failed to generate resume";
    return new Response(
      JSON.stringify({ error: errorMessage }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
