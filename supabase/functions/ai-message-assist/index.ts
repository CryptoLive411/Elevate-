import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { message, action } = await req.json();
    const LOVABLE_API_KEY = Deno.env.get("LOVABLE_API_KEY");

    if (!LOVABLE_API_KEY) {
      throw new Error("LOVABLE_API_KEY is not configured");
    }

    let systemPrompt = "";
    switch (action) {
      case "rewrite":
        systemPrompt = "You are a writing assistant for student athletes. Rewrite the following message to be more professional and polished while keeping the same meaning. Keep it concise and appropriate for communicating with college coaches. Return only the rewritten message, no explanations.";
        break;
      case "shorten":
        systemPrompt = "You are a writing assistant. Shorten the following message while keeping the key points. Make it concise but still friendly. Return only the shortened message, no explanations.";
        break;
      case "polite":
        systemPrompt = "You are a writing assistant. Rewrite the following message to be more polite and respectful while keeping the same meaning. Return only the rewritten message, no explanations.";
        break;
      case "confident":
        systemPrompt = "You are a writing assistant for student athletes. Rewrite the following message to sound more confident and assertive, like a top recruit. Keep it professional but show self-assurance. Return only the rewritten message, no explanations.";
        break;
      case "translate":
        systemPrompt = "You are a translator. Translate the following message to English. If it's already in English, improve its grammar and clarity. Return only the translated/improved message, no explanations.";
        break;
      default:
        throw new Error("Invalid action");
    }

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
          { role: "user", content: message },
        ],
      }),
    });

    if (!response.ok) {
      const errorText = await response.text();
      console.error("AI gateway error:", response.status, errorText);
      throw new Error("AI gateway error");
    }

    const data = await response.json();
    const result = data.choices?.[0]?.message?.content || message;

    return new Response(JSON.stringify({ result }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (error) {
    console.error("Error in ai-message-assist:", error);
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : "Unknown error" }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
