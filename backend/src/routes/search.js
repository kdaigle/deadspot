/**
 * Search routes for Deadspot
 * Handles search by venue, network, or location
 */

import { queryAll, parseInt } from '../db/helpers.js';

/**
 * Search venues, networks, and locations
 * GET /api/search
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with search results
 */
export async function search(request, env) {
  try {
    const url = new URL(request.url);
    const params = url.searchParams;

    const query = params.get('q') || '';
    const type = params.get('type'); // 'venue', 'network', 'location', or null for all
    const networkType = params.get('networkType'); // 'wifi', 'cellular'
    const limit = parseInt(params.get('limit'), 20, 1, 100);

    if (query.length < 2) {
      return jsonResponse({ error: 'Search query must be at least 2 characters' }, 400);
    }

    const searchPattern = `%${query}%`;
    const results = {
      venues: [],
      networks: [],
      locations: []
    };

    // Search venues
    if (!type || type === 'venue') {
      const venues = await queryAll(
        env.DB,
        `SELECT
          venue_id, venue_name, venue_type,
          latitude, longitude, address, city, state, country,
          test_count, avg_download_speed, avg_upload_speed, avg_latency
        FROM venue_stats
        WHERE venue_name LIKE ? OR address LIKE ?
        ORDER BY test_count DESC
        LIMIT ?`,
        [searchPattern, searchPattern, limit]
      );

      results.venues = venues.map(v => ({
        id: v.venue_id,
        name: v.venue_name,
        type: v.venue_type,
        latitude: v.latitude,
        longitude: v.longitude,
        address: v.address,
        city: v.city,
        state: v.state,
        country: v.country,
        testCount: v.test_count,
        avgDownloadSpeed: v.avg_download_speed,
        avgUploadSpeed: v.avg_upload_speed,
        avgLatency: v.avg_latency
      }));
    }

    // Search networks
    if (!type || type === 'network') {
      let networkQuery = `
        SELECT
          network_name,
          network_type,
          COUNT(*) as test_count,
          AVG(download_speed) as avg_download_speed,
          AVG(upload_speed) as avg_upload_speed,
          AVG(latency) as avg_latency
        FROM test_results
        WHERE network_name LIKE ?
      `;
      const networkParams = [searchPattern];

      if (networkType) {
        networkQuery += ' AND network_type = ?';
        networkParams.push(networkType);
      }

      networkQuery += `
        GROUP BY network_name, network_type
        ORDER BY test_count DESC
        LIMIT ?
      `;
      networkParams.push(limit);

      const networks = await queryAll(env.DB, networkQuery, networkParams);

      results.networks = networks.map(n => ({
        name: n.network_name,
        type: n.network_type,
        testCount: n.test_count,
        avgDownloadSpeed: n.avg_download_speed,
        avgUploadSpeed: n.avg_upload_speed,
        avgLatency: n.avg_latency
      }));
    }

    // Search locations (cities)
    if (!type || type === 'location') {
      const locations = await queryAll(
        env.DB,
        `SELECT
          city, state, country,
          COUNT(*) as test_count,
          AVG(download_speed) as avg_download_speed,
          AVG(upload_speed) as avg_upload_speed,
          AVG(latency) as avg_latency,
          AVG(latitude) as latitude,
          AVG(longitude) as longitude
        FROM test_results
        WHERE city LIKE ? OR state LIKE ?
        GROUP BY city, state, country
        ORDER BY test_count DESC
        LIMIT ?`,
        [searchPattern, searchPattern, limit]
      );

      results.locations = locations.map(l => ({
        city: l.city,
        state: l.state,
        country: l.country,
        latitude: l.latitude,
        longitude: l.longitude,
        testCount: l.test_count,
        avgDownloadSpeed: l.avg_download_speed,
        avgUploadSpeed: l.avg_upload_speed,
        avgLatency: l.avg_latency
      }));
    }

    const totalResults = results.venues.length + results.networks.length + results.locations.length;

    const response = {
      query,
      results,
      metadata: {
        totalResults,
        venueCount: results.venues.length,
        networkCount: results.networks.length,
        locationCount: results.locations.length,
        limit
      }
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error searching:', error);
    return jsonResponse({ error: 'Search failed' }, 500);
  }
}

/**
 * Get autocomplete suggestions
 * GET /api/search/autocomplete
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with suggestions
 */
export async function autocomplete(request, env) {
  try {
    const url = new URL(request.url);
    const params = url.searchParams;

    const query = params.get('q') || '';
    const limit = parseInt(params.get('limit'), 10, 1, 20);

    if (query.length < 1) {
      return jsonResponse({ suggestions: [] });
    }

    const searchPattern = `${query}%`;

    // Get venue name suggestions
    const venues = await queryAll(
      env.DB,
      `SELECT DISTINCT venue_name
       FROM venue_stats
       WHERE venue_name LIKE ?
       ORDER BY test_count DESC
       LIMIT ?`,
      [searchPattern, limit]
    );

    // Get network name suggestions
    const networks = await queryAll(
      env.DB,
      `SELECT DISTINCT network_name
       FROM test_results
       WHERE network_name LIKE ?
       ORDER BY network_name
       LIMIT ?`,
      [searchPattern, limit]
    );

    // Get city suggestions
    const cities = await queryAll(
      env.DB,
      `SELECT DISTINCT city, state
       FROM test_results
       WHERE city LIKE ?
       ORDER BY city
       LIMIT ?`,
      [searchPattern, limit]
    );

    const suggestions = [
      ...venues.map(v => ({ type: 'venue', value: v.venue_name })),
      ...networks.map(n => ({ type: 'network', value: n.network_name })),
      ...cities.map(c => ({ type: 'location', value: c.state ? `${c.city}, ${c.state}` : c.city }))
    ].slice(0, limit);

    return jsonResponse({ suggestions });
  } catch (error) {
    console.error('Error getting autocomplete:', error);
    return jsonResponse({ error: 'Autocomplete failed' }, 500);
  }
}

/**
 * Helper to create JSON response
 */
function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
      'X-RateLimit-Limit': '100',
      'X-RateLimit-Remaining': '99',
      'X-RateLimit-Reset': Math.floor(Date.now() / 1000) + 3600
    }
  });
}
