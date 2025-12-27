/**
 * Test results routes for Deadspot
 * Handles result submission and queries
 */

import {
  generateId,
  now,
  today,
  yesterday,
  queryFirst,
  queryAll,
  execute,
  batchExecute,
  calculateGridCoords,
  generateGridId,
  parseInt,
  parseFloat,
  validateCoordinates
} from '../db/helpers.js';

/**
 * Submit a new test result
 * POST /api/results
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with result and achievements
 */
export async function submitResult(request, env) {
  try {
    const body = await request.json();

    // Validate required fields
    const requiredFields = ['userId', 'downloadSpeed', 'uploadSpeed', 'latency', 'latitude', 'longitude', 'networkType'];
    for (const field of requiredFields) {
      if (body[field] === undefined || body[field] === null) {
        return jsonResponse({ error: `Missing required field: ${field}` }, 400);
      }
    }

    // Validate coordinates
    const coords = validateCoordinates(body.latitude, body.longitude);
    if (!coords.valid) {
      return jsonResponse({ error: 'Invalid coordinates' }, 400);
    }

    // Validate network type
    const validNetworkTypes = ['wifi', 'cellular', 'ethernet'];
    if (!validNetworkTypes.includes(body.networkType)) {
      return jsonResponse({ error: 'Invalid network type' }, 400);
    }

    // Verify user exists
    const user = await queryFirst(env.DB, 'SELECT * FROM users WHERE id = ?', [body.userId]);
    if (!user) {
      return jsonResponse({ error: 'User not found' }, 404);
    }

    // Generate result ID and timestamp
    const resultId = generateId('result');
    const timestamp = now();
    const todayDate = today();

    // Extract CF metadata from request
    const cfRay = request.headers.get('cf-ray') || '';
    const cfColo = cfRay.split('-')[1] || request.cf?.colo || null;
    const cfCountry = request.cf?.country || null;
    const cfCity = request.cf?.city || null;

    // Insert test result
    await execute(
      env.DB,
      `INSERT INTO test_results (
        id, user_id, created_at,
        network_type, network_name, carrier, connection_type, signal_strength,
        download_speed, upload_speed, latency, jitter, packet_loss,
        latitude, longitude, accuracy, altitude,
        venue_id, venue_name, venue_type, address, city, state, country, postal_code,
        device_model, os_version, app_version, test_server, server_location,
        cf_colo, cf_country, cf_city
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        resultId, body.userId, timestamp,
        body.networkType, body.networkName || null, body.carrier || null,
        body.connectionType || null, body.signalStrength || null,
        body.downloadSpeed, body.uploadSpeed, body.latency,
        body.jitter || null, body.packetLoss || null,
        coords.lat, coords.lon, body.accuracy || null, body.altitude || null,
        body.venueId || null, body.venueName || null, body.venueType || null,
        body.address || null, body.city || null, body.state || null,
        body.country || null, body.postalCode || null,
        body.deviceModel || null, body.osVersion || null, body.appVersion || null,
        body.testServer || null, body.serverLocation || null,
        cfColo, cfCountry, cfCity
      ]
    );

    // Check for achievements and update stats
    const achievements = [];

    // Check if first at venue
    if (body.venueId) {
      const existingVenueTest = await queryFirst(
        env.DB,
        'SELECT id FROM test_results WHERE venue_id = ? AND user_id != ? LIMIT 1',
        [body.venueId, body.userId]
      );

      const userPreviousVenueTest = await queryFirst(
        env.DB,
        'SELECT id FROM test_results WHERE venue_id = ? AND user_id = ? AND id != ?',
        [body.venueId, body.userId, resultId]
      );

      if (!existingVenueTest && !userPreviousVenueTest) {
        achievements.push({
          type: 'first_at_venue',
          data: { venueId: body.venueId, venueName: body.venueName }
        });
      }
    }

    // Check for personal bests
    if (!user.best_download_speed || body.downloadSpeed > user.best_download_speed) {
      achievements.push({
        type: 'personal_best_download',
        data: { speed: body.downloadSpeed, previousBest: user.best_download_speed }
      });
    }

    if (!user.best_upload_speed || body.uploadSpeed > user.best_upload_speed) {
      achievements.push({
        type: 'personal_best_upload',
        data: { speed: body.uploadSpeed, previousBest: user.best_upload_speed }
      });
    }

    if (!user.best_latency || body.latency < user.best_latency) {
      achievements.push({
        type: 'personal_best_latency',
        data: { latency: body.latency, previousBest: user.best_latency }
      });
    }

    // Calculate streak
    let newStreak = 1;
    const lastTestDate = user.last_test_date;
    if (lastTestDate === todayDate) {
      newStreak = user.current_streak; // Already tested today
    } else if (lastTestDate === yesterday()) {
      newStreak = user.current_streak + 1; // Continue streak
    }
    // Otherwise streak resets to 1

    const longestStreak = Math.max(user.longest_streak, newStreak);

    // Check for streak achievements
    if (newStreak > user.current_streak) {
      if (newStreak === 7) {
        achievements.push({ type: 'streak_week', data: { streak: 7 } });
      } else if (newStreak === 30) {
        achievements.push({ type: 'streak_month', data: { streak: 30 } });
      } else if (newStreak === 100) {
        achievements.push({ type: 'streak_100', data: { streak: 100 } });
      }
    }

    // Count unique venues and networks for this user
    const uniqueVenues = await queryFirst(
      env.DB,
      'SELECT COUNT(DISTINCT venue_id) as count FROM test_results WHERE user_id = ? AND venue_id IS NOT NULL',
      [body.userId]
    );

    const uniqueNetworks = await queryFirst(
      env.DB,
      'SELECT COUNT(DISTINCT network_name) as count FROM test_results WHERE user_id = ? AND network_name IS NOT NULL',
      [body.userId]
    );

    // Update user stats
    await execute(
      env.DB,
      `UPDATE users SET
        total_tests = total_tests + 1,
        unique_venues = ?,
        unique_networks = ?,
        first_discoveries = first_discoveries + ?,
        current_streak = ?,
        longest_streak = ?,
        last_test_date = ?,
        best_download_speed = CASE WHEN ? > COALESCE(best_download_speed, 0) THEN ? ELSE best_download_speed END,
        best_upload_speed = CASE WHEN ? > COALESCE(best_upload_speed, 0) THEN ? ELSE best_upload_speed END,
        best_latency = CASE WHEN best_latency IS NULL OR ? < best_latency THEN ? ELSE best_latency END,
        updated_at = ?
      WHERE id = ?`,
      [
        uniqueVenues?.count || 0,
        uniqueNetworks?.count || 0,
        achievements.some(a => a.type === 'first_at_venue') ? 1 : 0,
        newStreak,
        longestStreak,
        todayDate,
        body.downloadSpeed, body.downloadSpeed,
        body.uploadSpeed, body.uploadSpeed,
        body.latency, body.latency,
        timestamp,
        body.userId
      ]
    );

    // Store achievements
    for (const achievement of achievements) {
      await execute(
        env.DB,
        `INSERT OR IGNORE INTO user_achievements (id, user_id, achievement_type, achievement_data, earned_at)
         VALUES (?, ?, ?, ?, ?)`,
        [generateId('ach'), body.userId, achievement.type, JSON.stringify(achievement.data), timestamp]
      );
    }

    // Update location grid for map clustering
    await updateLocationGrid(env.DB, coords.lat, coords.lon, body);

    // Update venue stats if venue provided
    if (body.venueId) {
      await updateVenueStats(env.DB, body);
    }

    const response = {
      id: resultId,
      createdAt: timestamp,
      achievements: achievements,
      stats: {
        totalTests: user.total_tests + 1,
        currentStreak: newStreak,
        longestStreak: longestStreak
      }
    };

    return jsonResponse(response, 201);
  } catch (error) {
    console.error('Error submitting result:', error);
    return jsonResponse({ error: 'Failed to submit result' }, 500);
  }
}

/**
 * Query test results with filters
 * GET /api/results
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with results
 */
export async function queryResults(request, env) {
  try {
    const url = new URL(request.url);
    const params = url.searchParams;

    // Parse query parameters
    const userId = params.get('userId');
    const venueId = params.get('venueId');
    const networkType = params.get('networkType');
    const networkName = params.get('networkName');
    const city = params.get('city');
    const limit = parseInt(params.get('limit'), 50, 1, 100);
    const offset = parseInt(params.get('offset'), 0, 0, 10000);

    // Build query
    const conditions = [];
    const queryParams = [];

    if (userId) {
      conditions.push('user_id = ?');
      queryParams.push(userId);
    }

    if (venueId) {
      conditions.push('venue_id = ?');
      queryParams.push(venueId);
    }

    if (networkType) {
      conditions.push('network_type = ?');
      queryParams.push(networkType);
    }

    if (networkName) {
      conditions.push('network_name = ?');
      queryParams.push(networkName);
    }

    if (city) {
      conditions.push('city = ?');
      queryParams.push(city);
    }

    const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const query = `
      SELECT id, user_id, created_at,
             network_type, network_name, carrier, connection_type, signal_strength,
             download_speed, upload_speed, latency, jitter, packet_loss,
             latitude, longitude, venue_id, venue_name, venue_type, city, state, country
      FROM test_results
      ${whereClause}
      ORDER BY created_at DESC
      LIMIT ? OFFSET ?
    `;

    queryParams.push(limit, offset);

    const results = await queryAll(env.DB, query, queryParams);

    // Get total count
    const countQuery = `SELECT COUNT(*) as total FROM test_results ${whereClause}`;
    const countParams = queryParams.slice(0, -2); // Remove limit and offset
    const countResult = await queryFirst(env.DB, countQuery, countParams);

    const response = {
      results: results.map(r => ({
        id: r.id,
        userId: r.user_id,
        createdAt: r.created_at,
        networkType: r.network_type,
        networkName: r.network_name,
        carrier: r.carrier,
        connectionType: r.connection_type,
        signalStrength: r.signal_strength,
        downloadSpeed: r.download_speed,
        uploadSpeed: r.upload_speed,
        latency: r.latency,
        jitter: r.jitter,
        packetLoss: r.packet_loss,
        latitude: r.latitude,
        longitude: r.longitude,
        venueId: r.venue_id,
        venueName: r.venue_name,
        venueType: r.venue_type,
        city: r.city,
        state: r.state,
        country: r.country
      })),
      pagination: {
        total: countResult?.total || 0,
        limit,
        offset,
        hasMore: offset + results.length < (countResult?.total || 0)
      }
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error querying results:', error);
    return jsonResponse({ error: 'Failed to query results' }, 500);
  }
}

/**
 * Update location grid for map clustering
 */
async function updateLocationGrid(db, lat, lon, data) {
  // Update multiple zoom levels (5, 10, 15)
  const zoomLevels = [5, 10, 15];

  for (const level of zoomLevels) {
    const { gridLat, gridLon } = calculateGridCoords(lat, lon, level);
    const gridId = generateGridId(level, gridLat, gridLon);
    const timestamp = now();

    // Upsert grid cell
    await execute(
      db,
      `INSERT INTO location_grid (
        id, grid_level, grid_lat, grid_lon,
        test_count, avg_download_speed, avg_upload_speed, avg_latency,
        min_download_speed, max_download_speed,
        wifi_count, cellular_count,
        first_test_at, last_test_at, updated_at
      ) VALUES (?, ?, ?, ?, 1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(grid_level, grid_lat, grid_lon) DO UPDATE SET
        test_count = test_count + 1,
        avg_download_speed = (avg_download_speed * test_count + ?) / (test_count + 1),
        avg_upload_speed = (avg_upload_speed * test_count + ?) / (test_count + 1),
        avg_latency = (avg_latency * test_count + ?) / (test_count + 1),
        min_download_speed = MIN(min_download_speed, ?),
        max_download_speed = MAX(max_download_speed, ?),
        wifi_count = wifi_count + ?,
        cellular_count = cellular_count + ?,
        last_test_at = ?,
        updated_at = ?`,
      [
        gridId, level, gridLat, gridLon,
        data.downloadSpeed, data.uploadSpeed, data.latency,
        data.downloadSpeed, data.downloadSpeed,
        data.networkType === 'wifi' ? 1 : 0,
        data.networkType === 'cellular' ? 1 : 0,
        timestamp, timestamp, timestamp,
        data.downloadSpeed, data.uploadSpeed, data.latency,
        data.downloadSpeed, data.downloadSpeed,
        data.networkType === 'wifi' ? 1 : 0,
        data.networkType === 'cellular' ? 1 : 0,
        timestamp, timestamp
      ]
    );
  }
}

/**
 * Update venue stats
 */
async function updateVenueStats(db, data) {
  const timestamp = now();

  await execute(
    db,
    `INSERT INTO venue_stats (
      venue_id, venue_name, venue_type, latitude, longitude,
      address, city, state, country,
      test_count, unique_testers,
      avg_download_speed, avg_upload_speed, avg_latency,
      min_download_speed, max_download_speed,
      wifi_test_count, cellular_test_count,
      first_test_at, last_test_at, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ON CONFLICT(venue_id) DO UPDATE SET
      test_count = test_count + 1,
      avg_download_speed = (avg_download_speed * test_count + ?) / (test_count + 1),
      avg_upload_speed = (avg_upload_speed * test_count + ?) / (test_count + 1),
      avg_latency = (avg_latency * test_count + ?) / (test_count + 1),
      min_download_speed = MIN(min_download_speed, ?),
      max_download_speed = MAX(max_download_speed, ?),
      wifi_test_count = wifi_test_count + ?,
      cellular_test_count = cellular_test_count + ?,
      last_test_at = ?,
      updated_at = ?`,
    [
      data.venueId, data.venueName, data.venueType, data.latitude, data.longitude,
      data.address, data.city, data.state, data.country,
      data.downloadSpeed, data.uploadSpeed, data.latency,
      data.downloadSpeed, data.downloadSpeed,
      data.networkType === 'wifi' ? 1 : 0,
      data.networkType === 'cellular' ? 1 : 0,
      timestamp, timestamp, timestamp,
      data.downloadSpeed, data.uploadSpeed, data.latency,
      data.downloadSpeed, data.downloadSpeed,
      data.networkType === 'wifi' ? 1 : 0,
      data.networkType === 'cellular' ? 1 : 0,
      timestamp, timestamp
    ]
  );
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
