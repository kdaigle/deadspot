/**
 * Deadspot Backend Worker
 * Main entry point for Cloudflare Workers
 *
 * API Documentation:
 * - Speed Test: /speedtest/download, /speedtest/upload, /speedtest/ping
 * - Users: /api/v1/users, /api/v1/users/:userId/stats
 * - Results: /api/v1/results
 * - Map: /api/v1/map/clusters, /api/v1/map/results, /api/v1/map/venue/:venueId
 * - Search: /api/v1/search, /api/v1/search/autocomplete
 * - Targets: /api/v1/targets, /api/v1/targets/:targetId
 */

// Speed test handlers
import { handleDownload, handleDownloadOptions } from './speedtest/download.js';
import { handleUpload, handleUploadOptions } from './speedtest/upload.js';
import { handlePing, handlePingOptions } from './speedtest/ping.js';

// API route handlers
import { createUser, getUserStats } from './routes/users.js';
import { submitResult, queryResults } from './routes/results.js';
import { getMapClusters, getMapResults, getVenueStats } from './routes/map.js';
import { search, autocomplete } from './routes/search.js';
import { getTargets, getTarget, createTarget } from './routes/targets.js';

/**
 * CORS headers for all responses
 */
const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Content-Length, Authorization',
  'Access-Control-Max-Age': '86400'
};

/**
 * Create a JSON response with standard headers
 * @param {Object} data - Response data
 * @param {number} status - HTTP status code
 * @returns {Response} JSON response
 */
function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json',
      ...CORS_HEADERS
    }
  });
}

/**
 * Create an error response
 * @param {string} message - Error message
 * @param {string} code - Error code
 * @param {number} status - HTTP status code
 * @returns {Response} JSON error response
 */
function errorResponse(message, code, status = 500) {
  return jsonResponse({ error: message, code }, status);
}

/**
 * Handle CORS preflight requests
 * @returns {Response} CORS preflight response
 */
function handleCorsPreFlight() {
  return new Response(null, {
    status: 204,
    headers: CORS_HEADERS
  });
}

/**
 * Match a URL path against a pattern with parameters
 * @param {string} path - URL path to match
 * @param {string} pattern - Pattern with :param placeholders
 * @returns {Object|null} Matched parameters or null
 */
function matchRoute(path, pattern) {
  const pathParts = path.split('/').filter(Boolean);
  const patternParts = pattern.split('/').filter(Boolean);

  if (pathParts.length !== patternParts.length) {
    return null;
  }

  const params = {};

  for (let i = 0; i < patternParts.length; i++) {
    if (patternParts[i].startsWith(':')) {
      // Parameter placeholder
      params[patternParts[i].slice(1)] = pathParts[i];
    } else if (patternParts[i] !== pathParts[i]) {
      // Literal mismatch
      return null;
    }
  }

  return params;
}

/**
 * API documentation
 */
const API_DOCUMENTATION = {
  name: 'Deadspot Network Performance Tracker API',
  version: '1.0.0',
  description: 'API for tracking and analyzing network performance across locations',
  endpoints: {
    speedtest: {
      'GET /speedtest/download': 'Download speed test - streams random bytes for measuring download speed. Query params: size (bytes, default 1MB, max 100MB)',
      'POST /speedtest/upload': 'Upload speed test - receives bytes and returns timing information',
      'GET /speedtest/ping': 'Ping/latency test - returns server timestamp and Cloudflare colo information'
    },
    users: {
      'POST /api/v1/users': 'Create a new user. Body: { username: string }',
      'GET /api/v1/users/:userId/stats': 'Get user statistics and achievements'
    },
    results: {
      'POST /api/v1/results': 'Submit a new test result. Body: { userId, downloadSpeed, uploadSpeed, latency, latitude, longitude, networkType, ... }',
      'GET /api/v1/results': 'Query test results. Query params: userId, venueId, networkType, networkName, city, limit, offset'
    },
    map: {
      'GET /api/v1/map/clusters': 'Get aggregated map clusters. Query params: minLat, maxLat, minLon, maxLon, zoom',
      'GET /api/v1/map/results': 'Get individual results for map display. Query params: minLat, maxLat, minLon, maxLon, networkType, limit',
      'GET /api/v1/map/venue/:venueId': 'Get venue statistics and recent tests'
    },
    search: {
      'GET /api/v1/search': 'Search venues, networks, and locations. Query params: q (required, min 2 chars), type (venue|network|location), networkType, limit',
      'GET /api/v1/search/autocomplete': 'Get autocomplete suggestions. Query params: q (required), limit'
    },
    targets: {
      'GET /api/v1/targets': 'Get list of available test targets. Query params: lat, lon (for proximity sorting)',
      'GET /api/v1/targets/:targetId': 'Get a specific test target',
      'POST /api/v1/targets': 'Create a new test target (admin). Body: { name, url, location, ... }'
    },
    system: {
      'GET /': 'API documentation',
      'GET /health': 'Health check endpoint'
    }
  }
};

/**
 * Main request handler
 */
export default {
  /**
   * Handle incoming requests
   * @param {Request} request - Incoming request
   * @param {Object} env - Environment bindings
   * @param {Object} ctx - Execution context
   * @returns {Promise<Response>} Response
   */
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    const path = url.pathname;
    const method = request.method;

    try {
      // Handle CORS preflight for all routes
      if (method === 'OPTIONS') {
        // Check for speed test specific OPTIONS handlers
        if (path === '/speedtest/download') {
          return handleDownloadOptions();
        }
        if (path === '/speedtest/upload') {
          return handleUploadOptions();
        }
        if (path === '/speedtest/ping') {
          return handlePingOptions();
        }
        // Generic CORS preflight for API routes
        return handleCorsPreFlight();
      }

      // ==========================================
      // Root and Health endpoints
      // ==========================================
      if (path === '/' && method === 'GET') {
        return jsonResponse(API_DOCUMENTATION);
      }

      if (path === '/health' && method === 'GET') {
        return jsonResponse({
          status: 'healthy',
          timestamp: new Date().toISOString(),
          environment: env.ENVIRONMENT || 'production',
          version: '1.0.0'
        });
      }

      // ==========================================
      // Speed Test endpoints
      // ==========================================
      if (path === '/speedtest/download' && method === 'GET') {
        return handleDownload(request, env, ctx);
      }

      if (path === '/speedtest/upload' && method === 'POST') {
        return handleUpload(request, env, ctx);
      }

      if (path === '/speedtest/ping' && method === 'GET') {
        return handlePing(request, env, ctx);
      }

      // ==========================================
      // API v1 Routes
      // ==========================================

      // --- Users ---
      if (path === '/api/v1/users' && method === 'POST') {
        return createUser(request, env);
      }

      const userStatsMatch = matchRoute(path, '/api/v1/users/:userId/stats');
      if (userStatsMatch && method === 'GET') {
        return getUserStats(request, env, userStatsMatch.userId);
      }

      // --- Results ---
      if (path === '/api/v1/results' && method === 'POST') {
        return submitResult(request, env);
      }

      if (path === '/api/v1/results' && method === 'GET') {
        return queryResults(request, env);
      }

      // --- Map ---
      if (path === '/api/v1/map/clusters' && method === 'GET') {
        return getMapClusters(request, env);
      }

      if (path === '/api/v1/map/results' && method === 'GET') {
        return getMapResults(request, env);
      }

      const venueMatch = matchRoute(path, '/api/v1/map/venue/:venueId');
      if (venueMatch && method === 'GET') {
        return getVenueStats(request, env, venueMatch.venueId);
      }

      // --- Search ---
      if (path === '/api/v1/search' && method === 'GET') {
        return search(request, env);
      }

      if (path === '/api/v1/search/autocomplete' && method === 'GET') {
        return autocomplete(request, env);
      }

      // --- Targets ---
      if (path === '/api/v1/targets' && method === 'GET') {
        return getTargets(request, env);
      }

      if (path === '/api/v1/targets' && method === 'POST') {
        return createTarget(request, env);
      }

      const targetMatch = matchRoute(path, '/api/v1/targets/:targetId');
      if (targetMatch && method === 'GET') {
        return getTarget(request, env, targetMatch.targetId);
      }

      // ==========================================
      // 404 - Not Found
      // ==========================================
      return errorResponse('Endpoint not found', 'NOT_FOUND', 404);

    } catch (error) {
      console.error('Unhandled error:', error);
      return errorResponse('Internal server error', 'INTERNAL_ERROR', 500);
    }
  }
};
