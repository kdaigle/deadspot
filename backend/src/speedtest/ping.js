/**
 * Ping/Latency measurement endpoint
 * Returns server timestamp and Cloudflare colo information
 */

/**
 * Handle ping request
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @param {Object} ctx - Execution context
 * @returns {Response} JSON response with timing info
 */
export async function handlePing(request, env, ctx) {
  const serverTimestamp = Date.now();

  // Extract Cloudflare headers
  const cfRay = request.headers.get('cf-ray') || '';
  const colo = cfRay.split('-')[1] || request.cf?.colo || 'unknown';

  const response = {
    timestamp: serverTimestamp,
    colo: colo,
    country: request.cf?.country || 'unknown',
    city: request.cf?.city || 'unknown',
    region: request.cf?.region || 'unknown',
    timezone: request.cf?.timezone || 'unknown'
  };

  return new Response(JSON.stringify(response), {
    status: 200,
    headers: {
      'Content-Type': 'application/json',
      'Cache-Control': 'no-store, no-cache, must-revalidate',
      'Access-Control-Allow-Origin': '*',
      'X-Server-Timestamp': serverTimestamp.toString(),
      'X-CF-Colo': colo
    }
  });
}

/**
 * Handle OPTIONS request for CORS
 * @returns {Response} CORS preflight response
 */
export function handlePingOptions() {
  return new Response(null, {
    status: 204,
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
      'Access-Control-Max-Age': '86400'
    }
  });
}
