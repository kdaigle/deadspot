/**
 * Map routes for Deadspot
 * Handles map clusters and individual results for map display
 */

import {
  queryAll,
  parseInt,
  parseFloat,
  validateCoordinates
} from '../db/helpers.js';

/**
 * Get aggregated map clusters for low zoom levels
 * GET /api/map/clusters
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with clusters
 */
export async function getMapClusters(request, env) {
  try {
    const url = new URL(request.url);
    const params = url.searchParams;

    // Parse bounding box
    const minLat = parseFloat(params.get('minLat'), -90);
    const maxLat = parseFloat(params.get('maxLat'), 90);
    const minLon = parseFloat(params.get('minLon'), -180);
    const maxLon = parseFloat(params.get('maxLon'), 180);
    const zoom = parseInt(params.get('zoom'), 10, 1, 20);

    // Determine grid level based on zoom
    // Lower zoom = larger grid cells, higher zoom = smaller grid cells
    let gridLevel;
    if (zoom <= 6) {
      gridLevel = 5;
    } else if (zoom <= 12) {
      gridLevel = 10;
    } else {
      gridLevel = 15;
    }

    // Query clusters within bounds
    const clusters = await queryAll(
      env.DB,
      `SELECT
        id, grid_level, grid_lat, grid_lon,
        test_count, avg_download_speed, avg_upload_speed, avg_latency,
        min_download_speed, max_download_speed,
        wifi_count, cellular_count,
        first_test_at, last_test_at
      FROM location_grid
      WHERE grid_level = ?
        AND grid_lat >= ? AND grid_lat <= ?
        AND grid_lon >= ? AND grid_lon <= ?
      ORDER BY test_count DESC
      LIMIT 500`,
      [gridLevel, minLat, maxLat, minLon, maxLon]
    );

    const response = {
      clusters: clusters.map(c => ({
        id: c.id,
        latitude: c.grid_lat,
        longitude: c.grid_lon,
        testCount: c.test_count,
        avgDownloadSpeed: c.avg_download_speed,
        avgUploadSpeed: c.avg_upload_speed,
        avgLatency: c.avg_latency,
        minDownloadSpeed: c.min_download_speed,
        maxDownloadSpeed: c.max_download_speed,
        wifiCount: c.wifi_count,
        cellularCount: c.cellular_count,
        firstTestAt: c.first_test_at,
        lastTestAt: c.last_test_at
      })),
      metadata: {
        gridLevel,
        zoom,
        bounds: { minLat, maxLat, minLon, maxLon },
        totalClusters: clusters.length
      }
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error getting map clusters:', error);
    return jsonResponse({ error: 'Failed to get map clusters' }, 500);
  }
}

/**
 * Get individual results for high zoom levels
 * GET /api/map/results
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with individual results
 */
export async function getMapResults(request, env) {
  try {
    const url = new URL(request.url);
    const params = url.searchParams;

    // Parse bounding box
    const minLat = parseFloat(params.get('minLat'), -90);
    const maxLat = parseFloat(params.get('maxLat'), 90);
    const minLon = parseFloat(params.get('minLon'), -180);
    const maxLon = parseFloat(params.get('maxLon'), 180);

    // Optional filters
    const networkType = params.get('networkType');
    const limit = parseInt(params.get('limit'), 100, 1, 500);

    // Build query
    const conditions = [
      'latitude >= ?',
      'latitude <= ?',
      'longitude >= ?',
      'longitude <= ?'
    ];
    const queryParams = [minLat, maxLat, minLon, maxLon];

    if (networkType) {
      conditions.push('network_type = ?');
      queryParams.push(networkType);
    }

    queryParams.push(limit);

    const results = await queryAll(
      env.DB,
      `SELECT
        id, user_id, created_at,
        network_type, network_name, carrier,
        download_speed, upload_speed, latency,
        latitude, longitude,
        venue_id, venue_name, venue_type
      FROM test_results
      WHERE ${conditions.join(' AND ')}
      ORDER BY created_at DESC
      LIMIT ?`,
      queryParams
    );

    const response = {
      results: results.map(r => ({
        id: r.id,
        userId: r.user_id,
        createdAt: r.created_at,
        networkType: r.network_type,
        networkName: r.network_name,
        carrier: r.carrier,
        downloadSpeed: r.download_speed,
        uploadSpeed: r.upload_speed,
        latency: r.latency,
        latitude: r.latitude,
        longitude: r.longitude,
        venueId: r.venue_id,
        venueName: r.venue_name,
        venueType: r.venue_type
      })),
      metadata: {
        bounds: { minLat, maxLat, minLon, maxLon },
        totalResults: results.length,
        limit
      }
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error getting map results:', error);
    return jsonResponse({ error: 'Failed to get map results' }, 500);
  }
}

/**
 * Get venue stats for map popup
 * GET /api/map/venue/:venueId
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @param {string} venueId - Venue ID from URL
 * @returns {Response} JSON response with venue stats
 */
export async function getVenueStats(request, env, venueId) {
  try {
    const venue = await queryAll(
      env.DB,
      `SELECT * FROM venue_stats WHERE venue_id = ?`,
      [venueId]
    );

    if (!venue || venue.length === 0) {
      return jsonResponse({ error: 'Venue not found' }, 404);
    }

    const v = venue[0];

    // Get recent tests at this venue
    const recentTests = await queryAll(
      env.DB,
      `SELECT
        id, user_id, created_at,
        network_type, network_name,
        download_speed, upload_speed, latency
      FROM test_results
      WHERE venue_id = ?
      ORDER BY created_at DESC
      LIMIT 10`,
      [venueId]
    );

    // Get network breakdown
    const networkBreakdown = await queryAll(
      env.DB,
      `SELECT
        network_name,
        COUNT(*) as test_count,
        AVG(download_speed) as avg_download,
        AVG(upload_speed) as avg_upload,
        AVG(latency) as avg_latency
      FROM test_results
      WHERE venue_id = ? AND network_name IS NOT NULL
      GROUP BY network_name
      ORDER BY test_count DESC
      LIMIT 10`,
      [venueId]
    );

    const response = {
      venue: {
        id: v.venue_id,
        name: v.venue_name,
        type: v.venue_type,
        latitude: v.latitude,
        longitude: v.longitude,
        address: v.address,
        city: v.city,
        state: v.state,
        country: v.country
      },
      stats: {
        testCount: v.test_count,
        uniqueTesters: v.unique_testers,
        avgDownloadSpeed: v.avg_download_speed,
        avgUploadSpeed: v.avg_upload_speed,
        avgLatency: v.avg_latency,
        minDownloadSpeed: v.min_download_speed,
        maxDownloadSpeed: v.max_download_speed,
        percentile25Download: v.percentile_25_download,
        percentile75Download: v.percentile_75_download,
        wifiTestCount: v.wifi_test_count,
        cellularTestCount: v.cellular_test_count,
        bestWifiNetwork: v.best_wifi_network,
        bestWifiSpeed: v.best_wifi_speed,
        bestCarrier: v.best_carrier,
        bestCarrierSpeed: v.best_carrier_speed,
        firstTestAt: v.first_test_at,
        lastTestAt: v.last_test_at
      },
      recentTests: recentTests.map(t => ({
        id: t.id,
        userId: t.user_id,
        createdAt: t.created_at,
        networkType: t.network_type,
        networkName: t.network_name,
        downloadSpeed: t.download_speed,
        uploadSpeed: t.upload_speed,
        latency: t.latency
      })),
      networkBreakdown: networkBreakdown.map(n => ({
        networkName: n.network_name,
        testCount: n.test_count,
        avgDownload: n.avg_download,
        avgUpload: n.avg_upload,
        avgLatency: n.avg_latency
      }))
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error getting venue stats:', error);
    return jsonResponse({ error: 'Failed to get venue stats' }, 500);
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
