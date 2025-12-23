const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

interface ShowcaseData {
  title: string;
  description: string | null;
  sport: string;
  location: string;
  city: string;
  state: string;
  country: string;
  start_date: string;
  end_date: string;
  price_cents: number | null;
  source_type: string;
  source_url: string | null;
  event_type: string;
  venue: string | null;
  max_participants: number | null;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { sport, state, city } = await req.json();

    if (!sport || !state) {
      return new Response(
        JSON.stringify({ success: false, error: 'Sport and state are required' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const apiKey = Deno.env.get('FIRECRAWL_API_KEY');
    if (!apiKey) {
      console.error('FIRECRAWL_API_KEY not configured');
      return new Response(
        JSON.stringify({ success: false, error: 'Firecrawl not configured' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    console.log(`Searching for ${sport} showcases in ${state}${city ? `, ${city}` : ''}`);

    // Multiple search queries to find different types of events
    const searchQueries = [
      `${sport} college showcase ${state} 2025`,
      `${sport} ID camp college recruiting ${state}`,
      `${sport} prospect camp ${state} high school`,
      `college ${sport} recruiting event ${state}`,
    ];

    const allResults: any[] = [];

    // Run searches (limit to 2 to avoid rate limits)
    for (const query of searchQueries.slice(0, 2)) {
      console.log(`Searching: ${query}`);
      
      try {
        const searchResponse = await fetch('https://api.firecrawl.dev/v1/search', {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${apiKey}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            query,
            limit: 10,
            lang: 'en',
            country: 'US',
            scrapeOptions: {
              formats: ['markdown'],
            },
          }),
        });

        if (searchResponse.ok) {
          const data = await searchResponse.json();
          if (data.data && Array.isArray(data.data)) {
            allResults.push(...data.data);
          }
        } else {
          console.error(`Search failed for query: ${query}`, await searchResponse.text());
        }
      } catch (e) {
        console.error(`Error searching for: ${query}`, e);
      }
    }

    console.log(`Found ${allResults.length} total results from searches`);

    // Deduplicate by URL
    const seenUrls = new Set<string>();
    const uniqueResults = allResults.filter(result => {
      if (!result.url || seenUrls.has(result.url)) return false;
      seenUrls.add(result.url);
      return true;
    });

    console.log(`${uniqueResults.length} unique results after deduplication`);

    // Parse results into showcase format
    const showcases: ShowcaseData[] = [];
    const currentYear = new Date().getFullYear();
    const sportLower = sport.toLowerCase();

    for (const result of uniqueResults) {
      const title = result.title || '';
      const description = result.description || null;
      const url = result.url || null;
      const titleLower = title.toLowerCase();
      const descLower = (description || '').toLowerCase();
      const combined = titleLower + ' ' + descLower;

      // Check if it's relevant to the sport and is an event
      const isSportRelevant = combined.includes(sportLower);
      const isEventRelevant = combined.includes('camp') || 
                              combined.includes('showcase') || 
                              combined.includes('id ') ||
                              combined.includes('prospect') ||
                              combined.includes('recruiting') ||
                              combined.includes('clinic') ||
                              combined.includes('tournament');

      if (!isSportRelevant && !isEventRelevant) {
        continue;
      }

      // Determine event type
      let eventType = 'showcase';
      if (combined.includes('id camp') || combined.includes('id ')) {
        eventType = 'id_camp';
      } else if (combined.includes('combine')) {
        eventType = 'combine';
      } else if (combined.includes('clinic')) {
        eventType = 'clinic';
      } else if (combined.includes('tryout')) {
        eventType = 'tryout';
      }

      // Create a showcase entry
      showcases.push({
        title: title.slice(0, 200),
        description: description?.slice(0, 500) || null,
        sport: sport,
        location: `${city || state}, ${state}`,
        city: city || state,
        state: state,
        country: 'USA',
        start_date: new Date(currentYear, 5, 15).toISOString(), // Placeholder - would need AI to extract actual dates
        end_date: new Date(currentYear, 5, 17).toISOString(),
        price_cents: null,
        source_type: 'external_scraped',
        source_url: url,
        event_type: eventType,
        venue: null,
        max_participants: null,
      });
    }

    console.log(`Parsed ${showcases.length} valid showcases`);

    return new Response(
      JSON.stringify({ 
        success: true, 
        showcases,
        searchQueries: searchQueries.slice(0, 2),
        resultsCount: uniqueResults.length
      }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  } catch (error) {
    console.error('Error scraping showcases:', error);
    const errorMessage = error instanceof Error ? error.message : 'Failed to scrape showcases';
    return new Response(
      JSON.stringify({ success: false, error: errorMessage }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
});
