/**
 * Test targets routes for Deadspot
 * Handles test target list endpoints
 */

import { queryAll, queryFirst, execute, generateId, now } from '../db/helpers.js';

/**
 * Get list of available test targets
 * GET /api/targets
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with targets
 */
export async function getTargets(request, env) {
  try {
    const url = new URL(request.url);
    const params = url.searchParams;

    // Optional: filter by location proximity
    const lat = params.get('lat');
    const lon = params.get('lon');

    let targets;

    if (lat && lon) {
      // Get targets sorted by distance (approximate using lat/lon difference)
      targets = await queryAll(
        env.DB,
        `SELECT
          id, name, url, location, latitude, longitude, provider, priority
        FROM test_targets
        WHERE is_active = 1
        ORDER BY
          CASE
            WHEN latitude IS NOT NULL AND longitude IS NOT NULL
            THEN ABS(latitude - ?) + ABS(longitude - ?)
            ELSE priority
          END,
          priority ASC
        LIMIT 20`,
        [parseFloat(lat), parseFloat(lon)]
      );
    } else {
      // Get all active targets sorted by priority
      targets = await queryAll(
        env.DB,
        `SELECT
          id, name, url, location, latitude, longitude, provider, priority
        FROM test_targets
        WHERE is_active = 1
        ORDER BY priority ASC
        LIMIT 20`,
        []
      );
    }

    const response = {
      targets: targets.map(t => ({
        id: t.id,
        name: t.name,
        url: t.url,
        location: t.location,
        latitude: t.latitude,
        longitude: t.longitude,
        provider: t.provider,
        priority: t.priority
      })),
      metadata: {
        totalTargets: targets.length,
        requestLocation: lat && lon ? { latitude: parseFloat(lat), longitude: parseFloat(lon) } : null
      }
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error getting targets:', error);
    return jsonResponse({ error: 'Failed to get targets' }, 500);
  }
}

/**
 * Get a specific test target
 * GET /api/targets/:targetId
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @param {string} targetId - Target ID from URL
 * @returns {Response} JSON response with target
 */
export async function getTarget(request, env, targetId) {
  try {
    const target = await queryFirst(
      env.DB,
      `SELECT
        id, name, url, location, latitude, longitude, provider, priority, is_active
      FROM test_targets
      WHERE id = ?`,
      [targetId]
    );

    if (!target) {
      return jsonResponse({ error: 'Target not found' }, 404);
    }

    const response = {
      id: target.id,
      name: target.name,
      url: target.url,
      location: target.location,
      latitude: target.latitude,
      longitude: target.longitude,
      provider: target.provider,
      priority: target.priority,
      isActive: target.is_active === 1
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error getting target:', error);
    return jsonResponse({ error: 'Failed to get target' }, 500);
  }
}

/**
 * Create a new test target (admin only - no auth implemented yet)
 * POST /api/targets
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with created target
 */
export async function createTarget(request, env) {
  try {
    const body = await request.json();

    // Validate required fields
    if (!body.name || !body.url || !body.location) {
      return jsonResponse({
        error: 'Missing required fields: name, url, location'
      }, 400);
    }

    const targetId = generateId('target');
    const timestamp = now();

    await execute(
      env.DB,
      `INSERT INTO test_targets (
        id, name, url, location, latitude, longitude, provider, is_active, priority, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        targetId,
        body.name,
        body.url,
        body.location,
        body.latitude || null,
        body.longitude || null,
        body.provider || null,
        body.isActive !== false ? 1 : 0,
        body.priority || 100,
        timestamp,
        timestamp
      ]
    );

    const response = {
      id: targetId,
      name: body.name,
      url: body.url,
      location: body.location,
      latitude: body.latitude || null,
      longitude: body.longitude || null,
      provider: body.provider || null,
      isActive: body.isActive !== false,
      priority: body.priority || 100,
      createdAt: timestamp
    };

    return jsonResponse(response, 201);
  } catch (error) {
    console.error('Error creating target:', error);
    return jsonResponse({ error: 'Failed to create target' }, 500);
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
