/**
 * User routes for Deadspot
 * Handles user creation and stats endpoints
 */

import { generateId, now, queryFirst, queryAll, execute } from '../db/helpers.js';

/**
 * Create a new user
 * POST /api/users
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @returns {Response} JSON response with created user
 */
export async function createUser(request, env) {
  try {
    const body = await request.json();
    const { username } = body;

    // Validate username
    if (!username || typeof username !== 'string') {
      return jsonResponse({ error: 'Username is required' }, 400);
    }

    const trimmedUsername = username.trim();
    if (trimmedUsername.length < 3 || trimmedUsername.length > 30) {
      return jsonResponse({ error: 'Username must be between 3 and 30 characters' }, 400);
    }

    // Check for valid characters (alphanumeric, underscores, hyphens)
    if (!/^[a-zA-Z0-9_-]+$/.test(trimmedUsername)) {
      return jsonResponse({
        error: 'Username can only contain letters, numbers, underscores, and hyphens'
      }, 400);
    }

    // Check if username already exists
    const existing = await queryFirst(
      env.DB,
      'SELECT id FROM users WHERE username = ?',
      [trimmedUsername.toLowerCase()]
    );

    if (existing) {
      return jsonResponse({ error: 'Username already taken' }, 409);
    }

    // Create new user
    const userId = generateId('user');
    const timestamp = now();

    await execute(
      env.DB,
      `INSERT INTO users (id, username, created_at, updated_at)
       VALUES (?, ?, ?, ?)`,
      [userId, trimmedUsername.toLowerCase(), timestamp, timestamp]
    );

    const user = {
      id: userId,
      username: trimmedUsername.toLowerCase(),
      createdAt: timestamp,
      stats: {
        totalTests: 0,
        uniqueVenues: 0,
        uniqueNetworks: 0,
        firstDiscoveries: 0,
        currentStreak: 0,
        longestStreak: 0
      }
    };

    return jsonResponse(user, 201);
  } catch (error) {
    console.error('Error creating user:', error);
    return jsonResponse({ error: 'Failed to create user' }, 500);
  }
}

/**
 * Get user stats with gamification data
 * GET /api/users/:userId/stats
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @param {string} userId - User ID from URL
 * @returns {Response} JSON response with user stats
 */
export async function getUserStats(request, env, userId) {
  try {
    // Get user data
    const user = await queryFirst(
      env.DB,
      `SELECT * FROM users WHERE id = ?`,
      [userId]
    );

    if (!user) {
      return jsonResponse({ error: 'User not found' }, 404);
    }

    // Get recent achievements
    const achievements = await queryAll(
      env.DB,
      `SELECT achievement_type, achievement_data, earned_at
       FROM user_achievements
       WHERE user_id = ?
       ORDER BY earned_at DESC
       LIMIT 10`,
      [userId]
    );

    // Get recent test results for activity
    const recentTests = await queryAll(
      env.DB,
      `SELECT id, download_speed, upload_speed, latency, network_type, venue_name, created_at
       FROM test_results
       WHERE user_id = ?
       ORDER BY created_at DESC
       LIMIT 5`,
      [userId]
    );

    // Get rank information
    const rankInfo = await queryFirst(
      env.DB,
      `SELECT COUNT(*) + 1 as rank
       FROM users
       WHERE total_tests > (SELECT total_tests FROM users WHERE id = ?)`,
      [userId]
    );

    const response = {
      user: {
        id: user.id,
        username: user.username,
        createdAt: user.created_at
      },
      stats: {
        totalTests: user.total_tests,
        uniqueVenues: user.unique_venues,
        uniqueNetworks: user.unique_networks,
        firstDiscoveries: user.first_discoveries,
        currentStreak: user.current_streak,
        longestStreak: user.longest_streak,
        lastTestDate: user.last_test_date
      },
      personalBests: {
        downloadSpeed: user.best_download_speed,
        uploadSpeed: user.best_upload_speed,
        latency: user.best_latency
      },
      rank: rankInfo?.rank || 1,
      achievements: achievements.map(a => ({
        type: a.achievement_type,
        data: a.achievement_data ? JSON.parse(a.achievement_data) : null,
        earnedAt: a.earned_at
      })),
      recentTests: recentTests.map(t => ({
        id: t.id,
        downloadSpeed: t.download_speed,
        uploadSpeed: t.upload_speed,
        latency: t.latency,
        networkType: t.network_type,
        venueName: t.venue_name,
        createdAt: t.created_at
      }))
    };

    return jsonResponse(response);
  } catch (error) {
    console.error('Error getting user stats:', error);
    return jsonResponse({ error: 'Failed to get user stats' }, 500);
  }
}

/**
 * Helper to create JSON response
 * @param {Object} data - Response data
 * @param {number} status - HTTP status code
 * @returns {Response} JSON response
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
