import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface AthleteProfile {
  gpa: number | null;
  graduation_year: number | null;
  position: string | null;
  secondary_position: string | null;
  state: string | null;
  city: string | null;
  sport: string | null;
  video_urls: string[] | null;
  height_inches: number | null;
  weight_lbs: number | null;
  years_experience: number | null;
  achievements: string[] | null;
  sat_score: number | null;
  act_score: number | null;
}

interface UniversityData {
  id: string;
  name: string;
  location: string;
  division: string | null;
  avg_gpa: number | null;
  tuition_cents: number | null;
  sports: string[] | null;
  state: string | null;
  region: string | null;
  scholarship_available: boolean | null;
  acceptance_rate: number | null;
  enrollment_size: number | null;
}

// Helper function to get region from state
function getRegion(state: string): string | null {
  const regions: Record<string, string[]> = {
    'Northeast': ['CT', 'ME', 'MA', 'NH', 'RI', 'VT', 'NJ', 'NY', 'PA'],
    'Southeast': ['AL', 'AR', 'FL', 'GA', 'KY', 'LA', 'MS', 'NC', 'SC', 'TN', 'VA', 'WV'],
    'Midwest': ['IL', 'IN', 'IA', 'KS', 'MI', 'MN', 'MO', 'NE', 'ND', 'OH', 'SD', 'WI'],
    'Southwest': ['AZ', 'NM', 'OK', 'TX'],
    'West': ['AK', 'CA', 'CO', 'HI', 'ID', 'MT', 'NV', 'OR', 'UT', 'WA', 'WY'],
  };
  
  const stateUpper = state.toUpperCase();
  for (const [region, states] of Object.entries(regions)) {
    if (states.includes(stateUpper) || states.some(s => stateUpper.includes(s))) {
      return region;
    }
  }
  return null;
}

function calculateCollegeFitIndex(
  athlete: AthleteProfile,
  university: UniversityData,
  showcaseCount: number = 0
) {
  const reasons: string[] = [];

  // 1. GPA Score (15%) - More granular with test scores
  let gpaScore = 50;
  if (athlete.gpa && university.avg_gpa) {
    const gpaDiff = athlete.gpa - university.avg_gpa;
    if (gpaDiff >= 0.5) {
      gpaScore = 100;
      reasons.push(`GPA ${athlete.gpa.toFixed(1)} exceeds ${university.avg_gpa.toFixed(1)} avg`);
    } else if (gpaDiff >= 0.3) {
      gpaScore = 95;
      reasons.push(`Strong academic fit`);
    } else if (gpaDiff >= 0.1) {
      gpaScore = 85;
    } else if (gpaDiff >= 0) {
      gpaScore = 80;
    } else if (gpaDiff >= -0.2) {
      gpaScore = 70;
    } else if (gpaDiff >= -0.4) {
      gpaScore = 55;
    } else {
      gpaScore = 35;
    }
    
    // Boost for strong test scores
    if (athlete.sat_score && athlete.sat_score >= 1400) {
      gpaScore = Math.min(100, gpaScore + 10);
    } else if (athlete.act_score && athlete.act_score >= 30) {
      gpaScore = Math.min(100, gpaScore + 10);
    }
  }

  // 2. Budget Score (15%) - With scholarship consideration
  let budgetScore = 70;
  if (university.tuition_cents) {
    if (university.tuition_cents < 1500000) {
      budgetScore = 100;
      reasons.push(`Very affordable tuition`);
    } else if (university.tuition_cents < 2500000) {
      budgetScore = 90;
      reasons.push(`Affordable tuition`);
    } else if (university.tuition_cents < 3500000) {
      budgetScore = 75;
    } else if (university.tuition_cents < 5000000) {
      budgetScore = 60;
    } else {
      budgetScore = 45;
    }
  }
  if (university.scholarship_available) {
    budgetScore = Math.min(100, budgetScore + 15);
    if (budgetScore >= 90) reasons.push(`Athletic scholarships available`);
  }

  // 3. Athletic/Division Score (20%) - Enhanced with position matching
  let athleticScore = 40;
  
  // Sport match is critical
  if (athlete.sport && university.sports?.includes(athlete.sport)) {
    athleticScore += 35;
    reasons.push(`Offers ${athlete.sport} program`);
  } else if (university.sports?.length) {
    athleticScore += 10;
  }
  
  // Division scoring
  if (university.division) {
    const divisionBonus: Record<string, number> = {
      'D1': 25,
      'D2': 20,
      'D3': 15,
      'NAIA': 12,
      'JUCO': 8
    };
    athleticScore += divisionBonus[university.division] || 5;
    
    if (university.division === 'D1' && athlete.achievements?.length && athlete.achievements.length >= 3) {
      reasons.push(`Elite Division 1 program`);
    }
  }
  
  athleticScore = Math.min(100, athleticScore);

  // 4. Location Score (10%) - With regional proximity
  let locationScore = 50;
  if (athlete.state && university.state) {
    if (athlete.state.toLowerCase() === university.state.toLowerCase()) {
      locationScore = 100;
      reasons.push(`In-state school (tuition benefits)`);
    } else {
      const athleteRegion = getRegion(athlete.state);
      const uniRegion = university.region || getRegion(university.state);
      if (athleteRegion && uniRegion && athleteRegion === uniRegion) {
        locationScore = 75;
        reasons.push(`Same region as home`);
      } else {
        locationScore = 55;
      }
    }
  }

  // 5. Position Demand Score (10%)
  let positionDemandScore = 65;
  if (athlete.position) {
    const highDemandPositions = ['Goalkeeper', 'GK', 'Striker', 'ST', 'Forward', 'Center Back', 'CB'];
    const mediumDemandPositions = ['Midfielder', 'CM', 'CDM', 'CAM', 'Winger', 'LW', 'RW', 'Full Back', 'LB', 'RB'];
    
    const positionUpper = athlete.position.toUpperCase();
    const isHighDemand = highDemandPositions.some(p => positionUpper.includes(p.toUpperCase()));
    const isMediumDemand = mediumDemandPositions.some(p => positionUpper.includes(p.toUpperCase()));
    
    if (isHighDemand) {
      positionDemandScore = 95;
      reasons.push(`High recruiting demand for ${athlete.position}`);
    } else if (isMediumDemand) {
      positionDemandScore = 80;
    }
    
    if (athlete.secondary_position) {
      positionDemandScore = Math.min(100, positionDemandScore + 5);
    }
  }

  // 6. Showcase Participation Score (10%)
  let showcaseScore = 25;
  if (showcaseCount > 0) {
    if (showcaseCount >= 5) {
      showcaseScore = 100;
      reasons.push(`Elite showcase participation (${showcaseCount} events)`);
    } else if (showcaseCount >= 3) {
      showcaseScore = 85;
      reasons.push(`Active showcase participant`);
    } else if (showcaseCount >= 1) {
      showcaseScore = 60;
    }
  }

  // 7. Video Completeness Score (10%)
  let videoScore = 15;
  const videoCount = athlete.video_urls?.length || 0;
  if (videoCount > 0) {
    if (videoCount >= 4) {
      videoScore = 100;
      reasons.push(`Comprehensive highlight portfolio`);
    } else if (videoCount >= 2) {
      videoScore = 80;
      reasons.push(`Strong highlight reel`);
    } else {
      videoScore = 55;
    }
  }

  // 8. Graduation Year Alignment (10%)
  let gradYearScore = 60;
  if (athlete.graduation_year) {
    const currentYear = new Date().getFullYear();
    const yearsUntilGrad = athlete.graduation_year - currentYear;
    
    if (yearsUntilGrad === 1 || yearsUntilGrad === 2) {
      gradYearScore = 100;
      reasons.push(`Prime recruiting window`);
    } else if (yearsUntilGrad === 0) {
      gradYearScore = 85;
      reasons.push(`Senior year - urgent recruiting`);
    } else if (yearsUntilGrad === 3) {
      gradYearScore = 75;
    } else if (yearsUntilGrad > 3) {
      gradYearScore = 55;
    } else {
      gradYearScore = 30;
    }
  }

  // Calculate overall with weights
  const overall = Math.round(
    (gpaScore * 0.15) +
    (budgetScore * 0.15) +
    (athleticScore * 0.20) +
    (locationScore * 0.10) +
    (positionDemandScore * 0.10) +
    (showcaseScore * 0.10) +
    (videoScore * 0.10) +
    (gradYearScore * 0.10)
  );

  return {
    overall_score: Math.min(100, Math.max(0, overall)),
    gpa_score: gpaScore,
    budget_score: budgetScore,
    athletic_score: athleticScore,
    location_score: locationScore,
    position_demand_score: positionDemandScore,
    showcase_score: showcaseScore,
    video_score: videoScore,
    grad_year_score: gradYearScore,
    fit_reasons: reasons.slice(0, 5),
  };
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    const { athleteId } = await req.json();

    if (!athleteId) {
      return new Response(
        JSON.stringify({ error: "athleteId is required" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    console.log(`Calculating fit scores for athlete: ${athleteId}`);

    // Fetch athlete profile with extended fields
    const { data: athlete, error: athleteError } = await supabase
      .from("profiles")
      .select("gpa, graduation_year, position, secondary_position, state, city, sport, video_urls, height_inches, weight_lbs, years_experience, achievements, sat_score, act_score")
      .eq("id", athleteId)
      .single();

    if (athleteError || !athlete) {
      console.error("Error fetching athlete:", athleteError);
      return new Response(
        JSON.stringify({ error: "Athlete not found" }),
        { status: 404, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    console.log("Athlete profile:", JSON.stringify(athlete));

    // Fetch showcase registrations count
    const { count: showcaseCount } = await supabase
      .from("showcase_registrations")
      .select("*", { count: "exact", head: true })
      .eq("user_id", athleteId);

    console.log(`Showcase count: ${showcaseCount}`);

    // Fetch all universities with extended fields
    const { data: universities, error: uniError } = await supabase
      .from("universities")
      .select("id, name, location, division, avg_gpa, tuition_cents, sports, state, region, scholarship_available, acceptance_rate, enrollment_size");

    if (uniError || !universities) {
      console.error("Error fetching universities:", uniError);
      return new Response(
        JSON.stringify({ error: "Failed to fetch universities" }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    console.log(`Processing ${universities.length} universities...`);

    // Calculate scores for each university
    const scores = universities.map((uni: UniversityData) => {
      const fitData = calculateCollegeFitIndex(athlete, uni, showcaseCount || 0);
      return {
        athlete_id: athleteId,
        university_id: uni.id,
        ...fitData,
        calculated_at: new Date().toISOString(),
      };
    });

    // Sort by overall score and take top 100
    const topScores = scores
      .sort((a, b) => b.overall_score - a.overall_score)
      .slice(0, 100);

    console.log(`Top score: ${topScores[0]?.overall_score}, reasons: ${topScores[0]?.fit_reasons?.join(', ')}`);

    // Delete existing scores for this athlete
    await supabase
      .from("college_fit_scores")
      .delete()
      .eq("athlete_id", athleteId);

    // Insert new scores
    const { error: insertError } = await supabase
      .from("college_fit_scores")
      .insert(topScores);

    if (insertError) {
      console.error("Error inserting scores:", insertError);
      return new Response(
        JSON.stringify({ error: "Failed to save scores" }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    console.log(`Successfully calculated ${topScores.length} fit scores`);

    return new Response(
      JSON.stringify({ 
        success: true, 
        count: topScores.length,
        topScore: topScores[0]?.overall_score,
        topUniversity: universities.find(u => u.id === topScores[0]?.university_id)?.name
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );

  } catch (error) {
    console.error("Error in calculate-fit-index:", error);
    return new Response(
      JSON.stringify({ error: error instanceof Error ? error.message : "Unknown error" }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
