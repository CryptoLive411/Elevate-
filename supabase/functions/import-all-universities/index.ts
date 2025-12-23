import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const logStep = (step: string, details?: unknown) => {
  const detailsStr = details ? ` - ${JSON.stringify(details)}` : '';
  console.log(`[IMPORT-UNIVERSITIES] ${step}${detailsStr}`);
};

// Helper to get Clearbit logo URL
const getLogoUrl = (domain: string | null): string | null => {
  if (!domain) return null;
  // Clean domain
  const cleanDomain = domain.replace(/^https?:\/\//, '').replace(/^www\./, '').split('/')[0];
  return `https://logo.clearbit.com/${cleanDomain}`;
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  // Use service role for admin operations - no auth required
  const supabaseAdmin = createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    { auth: { autoRefreshToken: false, persistSession: false } }
  );

  try {
    logStep("Starting university import");

    const SCORECARD_API_KEY = Deno.env.get("COLLEGE_SCORECARD_API_KEY");
    if (!SCORECARD_API_KEY) {
      throw new Error("COLLEGE_SCORECARD_API_KEY not configured");
    }

    // Get request parameters
    const { page = 0, perPage = 100, divisionFilter = null } = await req.json().catch(() => ({}));
    
    // Fields to fetch from College Scorecard API
    const fields = [
      "id",
      "school.name",
      "school.city",
      "school.state",
      "school.zip",
      "school.school_url",
      "school.region_id",
      "school.locale",
      "school.carnegie_basic",
      "school.ownership", // 1=public, 2=private nonprofit, 3=private for-profit
      "school.minority_serving.historically_black",
      "school.men_only",
      "school.women_only",
      "school.religious_affiliation",
      "latest.student.size",
      "latest.admissions.admission_rate.overall",
      "latest.admissions.sat_scores.average.overall",
      "latest.admissions.act_scores.midpoint.cumulative",
      "latest.cost.tuition.in_state",
      "latest.cost.tuition.out_of_state",
      "latest.cost.roomboard.oncampus",
      "latest.aid.median_debt.completers.overall",
      "latest.academics.program_percentage.education",
      "latest.academics.program_percentage.health",
      "latest.academics.program_percentage.business_marketing",
    ].join(",");

    // Fetch from College Scorecard API - get schools with athletic programs
    const url = `https://api.data.gov/ed/collegescorecard/v1/schools.json?api_key=${SCORECARD_API_KEY}&fields=${fields}&per_page=${perPage}&page=${page}&school.degrees_awarded.predominant=2,3&school.operating=1`;
    
    logStep("Fetching from College Scorecard", { page, perPage });
    
    const response = await fetch(url);
    if (!response.ok) {
      throw new Error(`Scorecard API error: ${response.status}`);
    }
    
    const data = await response.json();
    const schools = data.results || [];
    const totalResults = data.metadata?.total || 0;
    
    logStep("Fetched schools", { count: schools.length, total: totalResults });

    // Map NCAA regions to divisions (approximate)
    const getDivision = (carnegieBasic: number | null, studentSize: number | null): string => {
      // Carnegie classification helps determine division level
      // 15 = Doctoral/Research Universities
      // 16-17 = Master's Colleges and Universities
      // 18-21 = Baccalaureate Colleges
      
      if (!carnegieBasic) return "Unknown";
      
      if (carnegieBasic >= 15 && carnegieBasic <= 17) {
        return studentSize && studentSize > 15000 ? "Division I" : "Division I";
      } else if (carnegieBasic >= 18 && carnegieBasic <= 21) {
        if (studentSize && studentSize > 5000) return "Division II";
        return "Division III";
      } else if (carnegieBasic >= 22 && carnegieBasic <= 23) {
        return "NAIA";
      }
      
      // Default based on size
      if (studentSize && studentSize > 10000) return "Division I";
      if (studentSize && studentSize > 3000) return "Division II";
      return "Division III";
    };

    // Get state name from abbreviation
    const stateNames: Record<string, string> = {
      AL: "Alabama", AK: "Alaska", AZ: "Arizona", AR: "Arkansas", CA: "California",
      CO: "Colorado", CT: "Connecticut", DE: "Delaware", FL: "Florida", GA: "Georgia",
      HI: "Hawaii", ID: "Idaho", IL: "Illinois", IN: "Indiana", IA: "Iowa",
      KS: "Kansas", KY: "Kentucky", LA: "Louisiana", ME: "Maine", MD: "Maryland",
      MA: "Massachusetts", MI: "Michigan", MN: "Minnesota", MS: "Mississippi", MO: "Missouri",
      MT: "Montana", NE: "Nebraska", NV: "Nevada", NH: "New Hampshire", NJ: "New Jersey",
      NM: "New Mexico", NY: "New York", NC: "North Carolina", ND: "North Dakota", OH: "Ohio",
      OK: "Oklahoma", OR: "Oregon", PA: "Pennsylvania", RI: "Rhode Island", SC: "South Carolina",
      SD: "South Dakota", TN: "Tennessee", TX: "Texas", UT: "Utah", VT: "Vermont",
      VA: "Virginia", WA: "Washington", WV: "West Virginia", WI: "Wisconsin", WY: "Wyoming",
      DC: "District of Columbia", PR: "Puerto Rico"
    };

    // Transform and upsert universities
    const universities = schools.map((school: any) => {
      const stateAbbr = school["school.state"];
      const city = school["school.city"];
      const division = getDivision(school["school.carnegie_basic"], school["latest.student.size"]);
      const website = school["school.school_url"];
      const inStateTuition = school["latest.cost.tuition.in_state"];
      
      return {
        scorecard_id: school.id?.toString(),
        name: school["school.name"],
        location: city ? `${city}, ${stateAbbr}` : stateAbbr, // Combine city and state
        state: stateNames[stateAbbr] || stateAbbr,
        state_abbr: stateAbbr,
        division: division,
        conference: null, // Would need separate NCAA data
        website_url: website ? (website.startsWith("http") ? website : `https://${website}`) : null,
        logo_url: getLogoUrl(website),
        enrollment_size: school["latest.student.size"],
        acceptance_rate: school["latest.admissions.admission_rate.overall"] 
          ? Math.round(school["latest.admissions.admission_rate.overall"] * 100) 
          : null,
        avg_sat: school["latest.admissions.sat_scores.average.overall"],
        avg_act: school["latest.admissions.act_scores.midpoint.cumulative"],
        tuition_cents: inStateTuition ? inStateTuition * 100 : null, // Convert to cents
        room_and_board: school["latest.cost.roomboard.oncampus"],
        is_public: school["school.ownership"] === 1,
        is_hbcu: school["school.minority_serving.historically_black"] === 1,
        has_soccer_program: true, // Assume all have soccer for now
        school_type: school["school.ownership"] === 1 ? "Public" : "Private",
      };
    });

    // Upsert in batches
    const batchSize = 50;
    let inserted = 0;
    let updated = 0;
    let errors = 0;

    for (let i = 0; i < universities.length; i += batchSize) {
      const batch = universities.slice(i, i + batchSize);
      
      const { data: upsertData, error } = await supabaseAdmin
        .from("universities")
        .upsert(batch, { 
          onConflict: "name,state",
          ignoreDuplicates: false 
        })
        .select();

      if (error) {
        logStep("Batch error", { batch: i / batchSize, error: error.message });
        errors += batch.length;
      } else {
        inserted += upsertData?.length || 0;
      }
    }

    logStep("Import complete", { inserted, updated, errors, page, totalPages: Math.ceil(totalResults / perPage) });

    return new Response(
      JSON.stringify({
        success: true,
        imported: inserted,
        errors,
        page,
        perPage,
        totalResults,
        totalPages: Math.ceil(totalResults / perPage),
        hasMore: (page + 1) * perPage < totalResults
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
