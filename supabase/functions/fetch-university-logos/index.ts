import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Known logo URLs for major universities (direct links to reliable CDN sources)
const knownLogos: Record<string, string> = {
  // ACC
  "Duke University": "https://upload.wikimedia.org/wikipedia/commons/thumb/0/04/Duke_Blue_Devils_logo.svg/200px-Duke_Blue_Devils_logo.svg.png",
  "University of North Carolina": "https://upload.wikimedia.org/wikipedia/commons/thumb/d/d7/North_Carolina_Tar_Heels_logo.svg/200px-North_Carolina_Tar_Heels_logo.svg.png",
  "Wake Forest University": "https://upload.wikimedia.org/wikipedia/commons/thumb/3/33/Wake_Forest_Demon_Deacons_logo.svg/200px-Wake_Forest_Demon_Deacons_logo.svg.png",
  "University of Virginia": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/47/Virginia_Cavaliers_logo.svg/200px-Virginia_Cavaliers_logo.svg.png",
  "University of Notre Dame": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f9/Notre_Dame_Fighting_Irish_logo.svg/200px-Notre_Dame_Fighting_Irish_logo.svg.png",
  "Boston College": "https://upload.wikimedia.org/wikipedia/commons/thumb/9/9c/Boston_College_Eagles_logo.svg/200px-Boston_College_Eagles_logo.svg.png",
  "Syracuse University": "https://upload.wikimedia.org/wikipedia/commons/thumb/3/35/Syracuse_Orange_logo.svg/200px-Syracuse_Orange_logo.svg.png",
  "University of Pittsburgh": "https://upload.wikimedia.org/wikipedia/commons/thumb/9/9e/Pittsburgh_Panthers_logo.svg/200px-Pittsburgh_Panthers_logo.svg.png",
  "University of Louisville": "https://upload.wikimedia.org/wikipedia/commons/thumb/d/dc/Louisville_Cardinals_logo.svg/200px-Louisville_Cardinals_logo.svg.png",
  "Florida State University": "https://upload.wikimedia.org/wikipedia/en/thumb/d/d5/Florida_State_Seminoles_logo.svg/200px-Florida_State_Seminoles_logo.svg.png",
  "University of Miami": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e9/Miami_Hurricanes_logo.svg/200px-Miami_Hurricanes_logo.svg.png",
  "Georgia Tech": "https://upload.wikimedia.org/wikipedia/commons/thumb/6/6c/Georgia_Tech_Yellow_Jackets_logo.svg/200px-Georgia_Tech_Yellow_Jackets_logo.svg.png",
  "Clemson University": "https://upload.wikimedia.org/wikipedia/commons/thumb/7/72/Clemson_Tigers_logo.svg/200px-Clemson_Tigers_logo.svg.png",
  "NC State": "https://upload.wikimedia.org/wikipedia/commons/thumb/c/cd/NC_State_Wolfpack_logo.svg/200px-NC_State_Wolfpack_logo.svg.png",
  
  // Big Ten
  "University of Michigan": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/fb/Michigan_Wolverines_logo.svg/200px-Michigan_Wolverines_logo.svg.png",
  "Ohio State University": "https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Ohio_State_Buckeyes_logo.svg/200px-Ohio_State_Buckeyes_logo.svg.png",
  "Penn State University": "https://upload.wikimedia.org/wikipedia/en/thumb/3/3a/Penn_State_Nittany_Lions_logo.svg/200px-Penn_State_Nittany_Lions_logo.svg.png",
  "University of Wisconsin": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e5/Wisconsin_Badgers_logo.svg/200px-Wisconsin_Badgers_logo.svg.png",
  "Indiana University": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/47/Indiana_Hoosiers_logo.svg/200px-Indiana_Hoosiers_logo.svg.png",
  "Purdue University": "https://upload.wikimedia.org/wikipedia/commons/thumb/3/35/Purdue_Boilermakers_logo.svg/200px-Purdue_Boilermakers_logo.svg.png",
  "Michigan State University": "https://upload.wikimedia.org/wikipedia/en/thumb/a/a7/Michigan_State_Athletics_logo.svg/200px-Michigan_State_Athletics_logo.svg.png",
  "University of Minnesota": "https://upload.wikimedia.org/wikipedia/commons/thumb/6/6a/Minnesota_Golden_Gophers_logo.svg/200px-Minnesota_Golden_Gophers_logo.svg.png",
  "University of Iowa": "https://upload.wikimedia.org/wikipedia/commons/thumb/8/81/Iowa_Hawkeyes_Logo.svg/200px-Iowa_Hawkeyes_Logo.svg.png",
  "Northwestern University": "https://upload.wikimedia.org/wikipedia/commons/thumb/7/7c/Northwestern_Wildcats_logo.svg/200px-Northwestern_Wildcats_logo.svg.png",
  "University of Illinois": "https://upload.wikimedia.org/wikipedia/commons/thumb/9/91/Illinois_Fighting_Illini_logo.svg/200px-Illinois_Fighting_Illini_logo.svg.png",
  "University of Nebraska": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e5/Nebraska_Cornhuskers_logo.svg/200px-Nebraska_Cornhuskers_logo.svg.png",
  "University of Maryland": "https://upload.wikimedia.org/wikipedia/commons/thumb/a/a6/Maryland_Terrapins_logo.svg/200px-Maryland_Terrapins_logo.svg.png",
  "Rutgers University": "https://upload.wikimedia.org/wikipedia/commons/thumb/b/b6/Rutgers_Scarlet_Knights_logo.svg/200px-Rutgers_Scarlet_Knights_logo.svg.png",
  
  // SEC
  "University of Alabama": "https://upload.wikimedia.org/wikipedia/commons/thumb/1/1b/Alabama_Crimson_Tide_logo.svg/200px-Alabama_Crimson_Tide_logo.svg.png",
  "University of Georgia": "https://upload.wikimedia.org/wikipedia/commons/thumb/8/80/Georgia_Bulldogs_logo.svg/200px-Georgia_Bulldogs_logo.svg.png",
  "University of Florida": "https://upload.wikimedia.org/wikipedia/en/thumb/1/14/Florida_Gators_gator_logo.svg/200px-Florida_Gators_gator_logo.svg.png",
  "LSU": "https://upload.wikimedia.org/wikipedia/commons/thumb/8/8a/LSU_Tigers_logo.svg/200px-LSU_Tigers_logo.svg.png",
  "Auburn University": "https://upload.wikimedia.org/wikipedia/commons/thumb/1/15/Auburn_Tigers_logo.svg/200px-Auburn_Tigers_logo.svg.png",
  "University of Tennessee": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e3/Tennessee_Volunteers_logo.svg/200px-Tennessee_Volunteers_logo.svg.png",
  "Texas A&M University": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/ee/Texas_A%26M_University_logo.svg/200px-Texas_A%26M_University_logo.svg.png",
  "University of Kentucky": "https://upload.wikimedia.org/wikipedia/commons/thumb/5/5e/Kentucky_Wildcats_logo.svg/200px-Kentucky_Wildcats_logo.svg.png",
  "University of Arkansas": "https://upload.wikimedia.org/wikipedia/commons/thumb/7/7a/Arkansas_Razorbacks_logo.svg/200px-Arkansas_Razorbacks_logo.svg.png",
  "University of South Carolina": "https://upload.wikimedia.org/wikipedia/commons/thumb/3/34/South_Carolina_Gamecocks_logo.svg/200px-South_Carolina_Gamecocks_logo.svg.png",
  "Ole Miss": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f1/Ole_Miss_Rebels_logo.svg/200px-Ole_Miss_Rebels_logo.svg.png",
  "Mississippi State University": "https://upload.wikimedia.org/wikipedia/en/thumb/5/52/Mississippi_State_Bulldogs_logo.svg/200px-Mississippi_State_Bulldogs_logo.svg.png",
  "Vanderbilt University": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/48/Vanderbilt_Commodores_logo.svg/200px-Vanderbilt_Commodores_logo.svg.png",
  "University of Missouri": "https://upload.wikimedia.org/wikipedia/commons/thumb/2/2c/Missouri_Tigers_logo.svg/200px-Missouri_Tigers_logo.svg.png",
  
  // Pac-12 / Big 12
  "Stanford University": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4b/Stanford_Cardinal_logo.svg/200px-Stanford_Cardinal_logo.svg.png",
  "University of Oregon": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4e/Oregon_Ducks_logo.svg/200px-Oregon_Ducks_logo.svg.png",
  "UCLA": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/ef/UCLA_Bruins_logo.svg/200px-UCLA_Bruins_logo.svg.png",
  "USC": "https://upload.wikimedia.org/wikipedia/commons/thumb/9/94/USC_Trojans_logo.svg/200px-USC_Trojans_logo.svg.png",
  "University of Southern California": "https://upload.wikimedia.org/wikipedia/commons/thumb/9/94/USC_Trojans_logo.svg/200px-USC_Trojans_logo.svg.png",
  "University of Washington": "https://upload.wikimedia.org/wikipedia/commons/thumb/1/17/Washington_Huskies_logo.svg/200px-Washington_Huskies_logo.svg.png",
  "University of Colorado": "https://upload.wikimedia.org/wikipedia/commons/thumb/c/c5/Colorado_Buffaloes_logo.svg/200px-Colorado_Buffaloes_logo.svg.png",
  "University of Arizona": "https://upload.wikimedia.org/wikipedia/commons/thumb/3/34/Arizona_Wildcats_logo.svg/200px-Arizona_Wildcats_logo.svg.png",
  "Arizona State University": "https://upload.wikimedia.org/wikipedia/en/thumb/f/f3/Arizona_State_Sun_Devils_logo.svg/200px-Arizona_State_Sun_Devils_logo.svg.png",
  "Cal Poly SLO": "https://upload.wikimedia.org/wikipedia/en/thumb/d/d9/Cal_Poly_Mustangs_logo.svg/200px-Cal_Poly_Mustangs_logo.svg.png",
  "University of Utah": "https://upload.wikimedia.org/wikipedia/commons/thumb/b/be/Utah_Utes_-_U_logo.svg/200px-Utah_Utes_-_U_logo.svg.png",
  "University of Texas": "https://upload.wikimedia.org/wikipedia/commons/thumb/8/8d/Texas_Longhorns_logo.svg/200px-Texas_Longhorns_logo.svg.png",
  "University of Oklahoma": "https://upload.wikimedia.org/wikipedia/commons/thumb/0/02/Oklahoma_Sooners_logo.svg/200px-Oklahoma_Sooners_logo.svg.png",
  "Baylor University": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f4/Baylor_Bears_logo.svg/200px-Baylor_Bears_logo.svg.png",
  "TCU": "https://upload.wikimedia.org/wikipedia/commons/thumb/7/71/TCU_Horned_Frogs_logo.svg/200px-TCU_Horned_Frogs_logo.svg.png",
  "Texas Tech University": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4e/Texas_Tech_Red_Raiders_logo.svg/200px-Texas_Tech_Red_Raiders_logo.svg.png",
  "Oklahoma State University": "https://upload.wikimedia.org/wikipedia/en/thumb/5/5c/Oklahoma_State_University_logo.svg/200px-Oklahoma_State_University_logo.svg.png",
  "Kansas State University": "https://upload.wikimedia.org/wikipedia/commons/thumb/9/90/Kansas_State_Wildcats_logo.svg/200px-Kansas_State_Wildcats_logo.svg.png",
  "University of Kansas": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4a/Kansas_Jayhawks_logo.svg/200px-Kansas_Jayhawks_logo.svg.png",
  "Iowa State University": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f9/Iowa_State_Cyclones_logo.svg/200px-Iowa_State_Cyclones_logo.svg.png",
  "West Virginia University": "https://upload.wikimedia.org/wikipedia/commons/thumb/1/1e/West_Virginia_Mountaineers_logo.svg/200px-West_Virginia_Mountaineers_logo.svg.png",
  
  // Notable Soccer Programs
  "University of Portland": "https://upload.wikimedia.org/wikipedia/en/thumb/1/11/Portland_Pilots_logo.svg/200px-Portland_Pilots_logo.svg.png",
  "Seattle University": "https://upload.wikimedia.org/wikipedia/en/thumb/6/6e/Seattle_Redhawks_logo.svg/200px-Seattle_Redhawks_logo.svg.png",
  "Santa Clara University": "https://upload.wikimedia.org/wikipedia/en/thumb/5/5a/Santa_Clara_Broncos_logo.svg/200px-Santa_Clara_Broncos_logo.svg.png",
  "Gonzaga University": "https://upload.wikimedia.org/wikipedia/en/thumb/b/bd/Gonzaga_Bulldogs_logo.svg/200px-Gonzaga_Bulldogs_logo.svg.png",
  "Georgetown University": "https://upload.wikimedia.org/wikipedia/commons/thumb/c/c4/Georgetown_Hoyas_logo.svg/200px-Georgetown_Hoyas_logo.svg.png",
  "Marquette University": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e8/Marquette_Golden_Eagles_logo.svg/200px-Marquette_Golden_Eagles_logo.svg.png",
  "Creighton University": "https://upload.wikimedia.org/wikipedia/en/thumb/4/49/Creighton_Bluejays_logo.svg/200px-Creighton_Bluejays_logo.svg.png",
  "Villanova University": "https://upload.wikimedia.org/wikipedia/en/thumb/0/02/Villanova_Wildcats_logo.svg/200px-Villanova_Wildcats_logo.svg.png",
  "Xavier University": "https://upload.wikimedia.org/wikipedia/commons/thumb/a/aa/Xavier_Musketeers_logo.svg/200px-Xavier_Musketeers_logo.svg.png",
  "Butler University": "https://upload.wikimedia.org/wikipedia/commons/thumb/1/17/Butler_Bulldogs_logo.svg/200px-Butler_Bulldogs_logo.svg.png",
  "University of Connecticut": "https://upload.wikimedia.org/wikipedia/en/thumb/b/b0/UConn_Huskies_logo.svg/200px-UConn_Huskies_logo.svg.png",
  "Providence College": "https://upload.wikimedia.org/wikipedia/en/thumb/6/69/Providence_Friars_logo.svg/200px-Providence_Friars_logo.svg.png",
  "Seton Hall University": "https://upload.wikimedia.org/wikipedia/en/thumb/f/f5/Seton_Hall_Pirates_logo.svg/200px-Seton_Hall_Pirates_logo.svg.png",
  "St. John's University": "https://upload.wikimedia.org/wikipedia/commons/thumb/6/6a/St._John%27s_Red_Storm_logo.svg/200px-St._John%27s_Red_Storm_logo.svg.png",
  "DePaul University": "https://upload.wikimedia.org/wikipedia/en/thumb/e/e5/DePaul_Blue_Demons_logo.svg/200px-DePaul_Blue_Demons_logo.svg.png",
  
  // Ivy League
  "Harvard University": "https://upload.wikimedia.org/wikipedia/commons/thumb/d/d0/Harvard_Crimson_logo.svg/200px-Harvard_Crimson_logo.svg.png",
  "Yale University": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/fd/Yale_Bulldogs_logo.svg/200px-Yale_Bulldogs_logo.svg.png",
  "Princeton University": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/42/Princeton_Tigers_logo.svg/200px-Princeton_Tigers_logo.svg.png",
  "Columbia University": "https://upload.wikimedia.org/wikipedia/commons/thumb/9/9d/Columbia_Lions_logo.svg/200px-Columbia_Lions_logo.svg.png",
  "Brown University": "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e0/Brown_Bears_logo.svg/200px-Brown_Bears_logo.svg.png",
  "Cornell University": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/47/Cornell_Big_Red_logo.svg/200px-Cornell_Big_Red_logo.svg.png",
  "Dartmouth College": "https://upload.wikimedia.org/wikipedia/commons/thumb/3/3d/Dartmouth_Big_Green_logo.svg/200px-Dartmouth_Big_Green_logo.svg.png",
  "University of Pennsylvania": "https://upload.wikimedia.org/wikipedia/commons/thumb/d/d8/Penn_Quakers_logo.svg/200px-Penn_Quakers_logo.svg.png",
  
  // Other Notable Programs
  "Messiah University": "https://upload.wikimedia.org/wikipedia/en/thumb/c/c9/Messiah_College_Falcons_logo.svg/200px-Messiah_College_Falcons_logo.svg.png",
  "Tufts University": "https://upload.wikimedia.org/wikipedia/en/thumb/c/c7/Tufts_Jumbos_logo.svg/200px-Tufts_Jumbos_logo.svg.png",
  "University of California": "https://upload.wikimedia.org/wikipedia/commons/thumb/8/82/California_Golden_Bears_logo.svg/200px-California_Golden_Bears_logo.svg.png",
  "UC Berkeley": "https://upload.wikimedia.org/wikipedia/commons/thumb/8/82/California_Golden_Bears_logo.svg/200px-California_Golden_Bears_logo.svg.png",
  "University of California, Berkeley": "https://upload.wikimedia.org/wikipedia/commons/thumb/8/82/California_Golden_Bears_logo.svg/200px-California_Golden_Bears_logo.svg.png",
  "UC Davis": "https://upload.wikimedia.org/wikipedia/commons/thumb/d/d1/UC_Davis_Aggies_logo.svg/200px-UC_Davis_Aggies_logo.svg.png",
  "UC Irvine": "https://upload.wikimedia.org/wikipedia/commons/thumb/5/5f/UCI_Anteaters_logo.svg/200px-UCI_Anteaters_logo.svg.png",
  "UC Santa Barbara": "https://upload.wikimedia.org/wikipedia/commons/thumb/0/09/UC_Santa_Barbara_Gauchos_logo.svg/200px-UC_Santa_Barbara_Gauchos_logo.svg.png",
  "San Diego State University": "https://upload.wikimedia.org/wikipedia/commons/thumb/a/a1/San_Diego_State_Aztecs_logo.svg/200px-San_Diego_State_Aztecs_logo.svg.png",
  "Fresno State": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4f/Fresno_State_Bulldogs_logo.svg/200px-Fresno_State_Bulldogs_logo.svg.png",
  "Boise State University": "https://upload.wikimedia.org/wikipedia/en/thumb/8/8e/Boise_State_Broncos_logo.svg/200px-Boise_State_Broncos_logo.svg.png",
  "University of Nevada, Las Vegas": "https://upload.wikimedia.org/wikipedia/en/thumb/b/b8/UNLV_Rebels_primary_logo.svg/200px-UNLV_Rebels_primary_logo.svg.png",
  "UNLV": "https://upload.wikimedia.org/wikipedia/en/thumb/b/b8/UNLV_Rebels_primary_logo.svg/200px-UNLV_Rebels_primary_logo.svg.png",
  "Air Force": "https://upload.wikimedia.org/wikipedia/commons/thumb/b/bf/Air_Force_Falcons_logo.svg/200px-Air_Force_Falcons_logo.svg.png",
  "Army": "https://upload.wikimedia.org/wikipedia/commons/thumb/5/5e/Army_Black_Knights_logo.svg/200px-Army_Black_Knights_logo.svg.png",
  "Navy": "https://upload.wikimedia.org/wikipedia/commons/thumb/0/00/Navy_Midshipmen_logo.svg/200px-Navy_Midshipmen_logo.svg.png",
  "University of Memphis": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f9/Memphis_Tigers_logo.svg/200px-Memphis_Tigers_logo.svg.png",
  "University of Cincinnati": "https://upload.wikimedia.org/wikipedia/commons/thumb/f/fd/Cincinnati_Bearcats_logo.svg/200px-Cincinnati_Bearcats_logo.svg.png",
  "University of Houston": "https://upload.wikimedia.org/wikipedia/commons/thumb/c/cd/Houston_Cougars_logo.svg/200px-Houston_Cougars_logo.svg.png",
  "SMU": "https://upload.wikimedia.org/wikipedia/commons/thumb/5/5b/SMU_Mustangs_logo.svg/200px-SMU_Mustangs_logo.svg.png",
  "Southern Methodist University": "https://upload.wikimedia.org/wikipedia/commons/thumb/5/5b/SMU_Mustangs_logo.svg/200px-SMU_Mustangs_logo.svg.png",
  "UCF": "https://upload.wikimedia.org/wikipedia/en/thumb/a/a1/UCF_Knights_logo.svg/200px-UCF_Knights_logo.svg.png",
  "University of Central Florida": "https://upload.wikimedia.org/wikipedia/en/thumb/a/a1/UCF_Knights_logo.svg/200px-UCF_Knights_logo.svg.png",
  "University of South Florida": "https://upload.wikimedia.org/wikipedia/commons/thumb/4/44/South_Florida_Bulls_logo.svg/200px-South_Florida_Bulls_logo.svg.png",
  "Tulane University": "https://upload.wikimedia.org/wikipedia/en/thumb/4/45/Tulane_Green_Wave_logo.svg/200px-Tulane_Green_Wave_logo.svg.png",
  "East Carolina University": "https://upload.wikimedia.org/wikipedia/commons/thumb/7/7b/East_Carolina_Pirates_logo.svg/200px-East_Carolina_Pirates_logo.svg.png",
  "Temple University": "https://upload.wikimedia.org/wikipedia/commons/thumb/d/d4/Temple_T_logo.svg/200px-Temple_T_logo.svg.png",
  "Virginia Tech": "https://upload.wikimedia.org/wikipedia/commons/thumb/6/60/Virginia_Tech_Hokies_logo.svg/200px-Virginia_Tech_Hokies_logo.svg.png",
  "North Carolina State University": "https://upload.wikimedia.org/wikipedia/commons/thumb/c/cd/NC_State_Wolfpack_logo.svg/200px-NC_State_Wolfpack_logo.svg.png",
  "University of Denver": "https://upload.wikimedia.org/wikipedia/en/thumb/f/fb/Denver_Pioneers_logo.svg/200px-Denver_Pioneers_logo.svg.png",
  "Wake Forest": "https://upload.wikimedia.org/wikipedia/commons/thumb/3/33/Wake_Forest_Demon_Deacons_logo.svg/200px-Wake_Forest_Demon_Deacons_logo.svg.png",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // Fetch universities without logos
    const { data: universities, error: fetchError } = await supabase
      .from("universities")
      .select("id, name, website_url")
      .is("logo_url", null)
      .limit(100);

    if (fetchError) {
      console.error("Error fetching universities:", fetchError);
      throw fetchError;
    }

    console.log(`Found ${universities?.length || 0} universities without logos`);

    let updated = 0;
    let failed = 0;

    for (const uni of universities || []) {
      try {
        let logoUrl: string | null = null;
        
        // First check our known logos mapping
        if (knownLogos[uni.name]) {
          logoUrl = knownLogos[uni.name];
          console.log(`Found known logo for ${uni.name}`);
        } else {
          // Try partial matches for known logos
          const matchedName = Object.keys(knownLogos).find(
            known => uni.name.toLowerCase().includes(known.toLowerCase().replace('university of ', '').split(' ')[0]) ||
                     known.toLowerCase().includes(uni.name.toLowerCase().replace('university of ', '').split(' ')[0])
          );
          
          if (matchedName) {
            logoUrl = knownLogos[matchedName];
            console.log(`Found partial match logo for ${uni.name} via ${matchedName}`);
          } else {
            // Fallback to Clearbit for unknown universities
            let domain = "";
            
            if (uni.website_url) {
              try {
                const url = new URL(uni.website_url.startsWith("http") ? uni.website_url : `https://${uni.website_url}`);
                domain = url.hostname.replace("www.", "");
              } catch {
                // URL parsing failed
              }
            }
            
            if (!domain) {
              const nameLower = uni.name.toLowerCase();
              if (nameLower.includes("university of ")) {
                const state = nameLower.replace("university of ", "").split(" ")[0];
                domain = `${state}.edu`;
              } else if (nameLower.includes(" university")) {
                const name = nameLower.replace(" university", "").replace(/\s+/g, "");
                domain = `${name}.edu`;
              } else {
                domain = nameLower.replace(/\s+/g, "") + ".edu";
              }
            }

            const clearbitUrl = `https://logo.clearbit.com/${domain}`;
            const logoResponse = await fetch(clearbitUrl, { method: "HEAD" });
            
            if (logoResponse.ok) {
              logoUrl = clearbitUrl;
              console.log(`Found Clearbit logo for ${uni.name} at ${domain}`);
            }
          }
        }
        
        if (logoUrl) {
          const { error: updateError } = await supabase
            .from("universities")
            .update({ logo_url: logoUrl })
            .eq("id", uni.id);

          if (updateError) {
            console.error(`Error updating ${uni.name}:`, updateError);
            failed++;
          } else {
            console.log(`Updated logo for ${uni.name}`);
            updated++;
          }
        } else {
          console.log(`No logo found for ${uni.name}`);
          failed++;
        }

        // Small delay to be nice to external APIs
        await new Promise(resolve => setTimeout(resolve, 50));
        
      } catch (err) {
        console.error(`Error processing ${uni.name}:`, err);
        failed++;
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        message: `Updated ${updated} logos, ${failed} failed`,
        updated,
        failed,
        total: universities?.length || 0,
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );

  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : "Unknown error";
    console.error("Error in fetch-university-logos:", error);
    return new Response(
      JSON.stringify({ success: false, error: errorMessage }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
