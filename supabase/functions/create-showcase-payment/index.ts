import { serve } from "https://deno.land/std@0.190.0/http/server.ts";
import Stripe from "https://esm.sh/stripe@14.21.0";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? ""
    );

    const authHeader = req.headers.get("Authorization")!;
    const token = authHeader.replace("Bearer ", "");
    const { data: { user } } = await supabaseClient.auth.getUser(token);
    
    if (!user?.email) {
      throw new Error("User not authenticated");
    }

    const { showcaseId, priceAmount, showcaseTitle, athleteEmail, waiverData } = await req.json();

    console.log("Creating showcase payment:", { showcaseId, priceAmount, showcaseTitle });

    const stripe = new Stripe(Deno.env.get("STRIPE_SECRET_KEY") || "", {
      apiVersion: "2023-10-16",
    });

    // Check for existing Stripe customer
    const customers = await stripe.customers.list({ email: athleteEmail || user.email, limit: 1 });
    let customerId = customers.data.length > 0 ? customers.data[0].id : undefined;

    // Generate QR code for registration
    const qrCode = `ELEVATE-${showcaseId}-${user.id}-${Date.now()}`;

    // Create checkout session
    const session = await stripe.checkout.sessions.create({
      customer: customerId,
      customer_email: customerId ? undefined : athleteEmail || user.email,
      line_items: [
        {
          price_data: {
            currency: "usd",
            product_data: {
              name: showcaseTitle,
              description: "Showcase Event Registration",
            },
            unit_amount: priceAmount,
          },
          quantity: 1,
        },
      ],
      mode: "payment",
      success_url: `${req.headers.get("origin")}/showcases?success=true&showcase=${showcaseId}`,
      cancel_url: `${req.headers.get("origin")}/showcases?canceled=true`,
      metadata: {
        showcaseId,
        userId: user.id,
        qrCode,
        waiverSigned: waiverData?.liability ? "true" : "false",
        photoRelease: waiverData?.photoRelease ? "true" : "false",
      },
    });

    // Create pending registration
    const { error: regError } = await supabaseClient
      .from("showcase_registrations")
      .insert({
        showcase_id: showcaseId,
        user_id: user.id,
        status: "pending",
        payment_status: "pending",
        stripe_payment_intent: session.id,
        waiver_signed: waiverData?.liability || false,
        photo_release_signed: waiverData?.photoRelease || false,
        medical_info_provided: waiverData?.medicalInfo || false,
        qr_code: qrCode,
      });

    if (regError) {
      console.error("Registration insert error:", regError);
    }

    console.log("Checkout session created:", session.id);

    return new Response(
      JSON.stringify({ url: session.url }),
      { 
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      }
    );
  } catch (error: any) {
    console.error("Error creating showcase payment:", error);
    return new Response(
      JSON.stringify({ error: error.message || "Unknown error" }),
      { 
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 500,
      }
    );
  }
});
