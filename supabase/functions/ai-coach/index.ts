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
    const { messages, athleteContext } = await req.json();
    const LOVABLE_API_KEY = Deno.env.get("LOVABLE_API_KEY");
    
    if (!LOVABLE_API_KEY) {
      throw new Error("LOVABLE_API_KEY is not configured");
    }

    const systemPrompt = `You are Elevate AI Coach, a personalized recruiting advisor for soccer athletes pursuing college athletic scholarships in the United States.

Your expertise includes:
- College soccer recruitment strategies and timelines
- NCAA Division I, II, III, NAIA, and NJCAA recruiting rules
- Academic requirements for college athletes (GPA, SAT/ACT, eligibility)
- Creating compelling athletic profiles and highlight reels
- Communicating effectively with college coaches
- Scholarship opportunities and financial aid for athletes
- Training tips and performance improvement
- Mental preparation and confidence building

${athleteContext ? `
ATHLETE PROFILE:
- Name: ${athleteContext.name || 'Unknown'}
- Position: ${athleteContext.position || 'Not specified'}
- Graduation Year: ${athleteContext.graduationYear || 'Not specified'}
- GPA: ${athleteContext.gpa || 'Not specified'}
- Location: ${athleteContext.city || ''}, ${athleteContext.state || ''}
- High School: ${athleteContext.highSchool || 'Not specified'}
- Club Team: ${athleteContext.clubTeam || 'Not specified'}
- Years Experience: ${athleteContext.yearsExperience || 'Not specified'}
` : ''}

Guidelines:
1. Be encouraging but realistic about recruiting prospects
2. Provide specific, actionable advice tailored to soccer recruiting
3. Reference NCAA rules accurately
4. Suggest specific timeline milestones based on graduation year
5. Help craft communication templates for reaching out to coaches
6. Keep responses concise but comprehensive
7. Always maintain a positive, motivational tone`;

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
          ...messages,
        ],
        stream: true,
      }),
    });

    if (!response.ok) {
      if (response.status === 429) {
        return new Response(JSON.stringify({ error: "Rate limit exceeded. Please try again in a moment." }), {
          status: 429,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      if (response.status === 402) {
        return new Response(JSON.stringify({ error: "AI credits exhausted. Please add credits to continue." }), {
          status: 402,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      const errorText = await response.text();
      console.error("AI gateway error:", response.status, errorText);
      return new Response(JSON.stringify({ error: "AI service temporarily unavailable" }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    return new Response(response.body, {
      headers: { ...corsHeaders, "Content-Type": "text/event-stream" },
    });
  } catch (error) {
    console.error("AI coach error:", error);
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : "Unknown error" }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
