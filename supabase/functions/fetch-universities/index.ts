import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// College Scorecard API - Use custom key for higher rate limits (1000/hour vs 30/hour for DEMO_KEY)
const SCORECARD_API = "https://api.data.gov/ed/collegescorecard/v1/schools.json";

interface ScorecardSchool {
  id: number;
  school: {
    name: string;
    city: string;
    state: string;
    school_url: string;
    region_id: number;
    ownership: number;
  };
  latest: {
    admissions: {
      admission_rate: { overall: number | null };
    };
    student: {
      size: number | null;
    };
    cost: {
      tuition: { in_state: number | null; out_of_state: number | null };
    };
  };
}

const REGION_MAP: Record<number, string> = {
  1: "New England",
  2: "Mid East",
  3: "Great Lakes",
  4: "Plains",
  5: "Southeast",
  6: "Southwest",
  7: "Rocky Mountains",
  8: "Far West",
  9: "Outlying Areas",
};

const STATE_TO_REGION: Record<string, string> = {
  CT: "New England", MA: "New England", ME: "New England", NH: "New England", RI: "New England", VT: "New England",
  DC: "Mid East", DE: "Mid East", MD: "Mid East", NJ: "Mid East", NY: "Mid East", PA: "Mid East",
  IL: "Great Lakes", IN: "Great Lakes", MI: "Great Lakes", OH: "Great Lakes", WI: "Great Lakes",
  IA: "Plains", KS: "Plains", MN: "Plains", MO: "Plains", NE: "Plains", ND: "Plains", SD: "Plains",
  AL: "Southeast", AR: "Southeast", FL: "Southeast", GA: "Southeast", KY: "Southeast", LA: "Southeast",
  MS: "Southeast", NC: "Southeast", SC: "Southeast", TN: "Southeast", VA: "Southeast", WV: "Southeast",
  AZ: "Southwest", NM: "Southwest", OK: "Southwest", TX: "Southwest",
  CO: "Rocky Mountains", ID: "Rocky Mountains", MT: "Rocky Mountains", UT: "Rocky Mountains", WY: "Rocky Mountains",
  AK: "Far West", CA: "Far West", HI: "Far West", NV: "Far West", OR: "Far West", WA: "Far West",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { bulkImport = false, startPage = 0, maxPages = 100 } = await req.json();
    
    // Use custom API key for higher rate limits (1000/hour)
    const SCORECARD_KEY = Deno.env.get("COLLEGE_SCORECARD_API_KEY") || "DEMO_KEY";
    
    const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
    const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

    let totalImported = 0;
    let currentPage = startPage;
    let hasMore = true;
    const perPage = 100; // Max allowed by API
    const errors: string[] = [];
    let retryCount = 0;
    const maxRetries = 3;

    console.log(`Starting ${bulkImport ? 'bulk' : 'single page'} import from page ${startPage} with API key: ${SCORECARD_KEY === "DEMO_KEY" ? "DEMO_KEY (rate limited)" : "Custom key"}...`);

    while (hasMore && currentPage < startPage + maxPages) {
      try {
        const params = new URLSearchParams({
          api_key: SCORECARD_KEY,
          fields: "id,school.name,school.city,school.state,school.school_url,school.region_id,school.ownership,latest.admissions.admission_rate.overall,latest.student.size,latest.cost.tuition.in_state,latest.cost.tuition.out_of_state",
          per_page: perPage.toString(),
          page: currentPage.toString(),
        });

        console.log(`Fetching page ${currentPage}...`);
        const response = await fetch(`${SCORECARD_API}?${params}`);
        
        if (!response.ok) {
          if (response.status === 429) {
            retryCount++;
            if (retryCount > maxRetries) {
              console.log(`Max retries reached on page ${currentPage}, moving to next`);
              currentPage++;
              retryCount = 0;
              continue;
            }
            // With custom API key, we can retry faster (500ms instead of 2s)
            const waitTime = SCORECARD_KEY === "DEMO_KEY" ? 2000 : 500;
            console.log(`Rate limited, waiting ${waitTime}ms (retry ${retryCount}/${maxRetries})...`);
            await new Promise(resolve => setTimeout(resolve, waitTime));
            continue;
          }
          throw new Error(`API error: ${response.status}`);
        }

        retryCount = 0; // Reset on success
        const data = await response.json();
        const schools = data.results || [];
        
        if (schools.length === 0) {
          hasMore = false;
          break;
        }

        // Transform schools
        const universities = schools
          .filter((school: ScorecardSchool) => 
            school?.school?.name && 
            school?.school?.city && 
            school?.school?.state
          )
          .map((school: ScorecardSchool) => {
            const state = school.school.state;
            const region = REGION_MAP[school.school.region_id] || STATE_TO_REGION[state] || "Unknown";
            const ownership = school.school.ownership;
            
            return {
              name: school.school.name.trim(),
              location: `${school.school.city}, ${state}`,
              state: state,
              region: region,
              website_url: school.school.school_url ? 
                (school.school.school_url.startsWith('http') ? school.school.school_url : `https://${school.school.school_url}`) : null,
              enrollment_size: school.latest?.student?.size || null,
              acceptance_rate: school.latest?.admissions?.admission_rate?.overall 
                ? Math.round(school.latest.admissions.admission_rate.overall * 100) 
                : null,
              tuition_cents: school.latest?.cost?.tuition?.out_of_state 
                ? school.latest.cost.tuition.out_of_state * 100 
                : (school.latest?.cost?.tuition?.in_state ? school.latest.cost.tuition.in_state * 100 : null),
              school_type: ownership === 1 ? "public" : "private",
              scholarship_available: true,
              sports: ["Soccer"],
            };
          });

        if (universities.length > 0) {
          const names = universities.map((u: any) => u.name);
          
          const { data: existing } = await supabase
            .from("universities")
            .select("name")
            .in("name", names);
          
          const existingNames = new Set((existing || []).map((e: any) => e.name));
          const newUniversities = universities.filter((u: any) => !existingNames.has(u.name));

          if (newUniversities.length > 0) {
            const { error: insertError } = await supabase
              .from("universities")
              .insert(newUniversities);

            if (insertError) {
              console.error(`Insert error on page ${currentPage}:`, insertError.message);
              errors.push(`Page ${currentPage}: ${insertError.message}`);
            } else {
              totalImported += newUniversities.length;
              console.log(`Page ${currentPage}: imported ${newUniversities.length} new universities (${universities.length - newUniversities.length} duplicates skipped)`);
            }
          } else {
            console.log(`Page ${currentPage}: all ${universities.length} universities already exist`);
          }
        }

        hasMore = schools.length === perPage;
        currentPage++;

        // Minimal delay with custom key (50ms), longer with DEMO_KEY (200ms)
        if (hasMore && bulkImport) {
          const delay = SCORECARD_KEY === "DEMO_KEY" ? 200 : 50;
          await new Promise(resolve => setTimeout(resolve, delay));
        }

        if (!bulkImport) {
          break;
        }
      } catch (pageError) {
        console.error(`Error on page ${currentPage}:`, pageError);
        errors.push(`Page ${currentPage}: ${pageError instanceof Error ? pageError.message : 'Unknown error'}`);
        currentPage++;
      }
    }

    const { count } = await supabase
      .from("universities")
      .select("*", { count: "exact", head: true });

    return new Response(JSON.stringify({ 
      success: true, 
      imported: totalImported,
      totalInDatabase: count || 0,
      pagesProcessed: currentPage - startPage,
      hasMore,
      nextPage: hasMore ? currentPage : null,
      errors: errors.length > 0 ? errors : undefined,
    }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("Fetch universities error:", error);
    return new Response(JSON.stringify({ 
      error: error instanceof Error ? error.message : "Unknown error" 
    }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
