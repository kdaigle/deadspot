/**
 * Download speed test endpoint
 * Streams random bytes for measuring download speed
 */

const MAX_SIZE = 100 * 1024 * 1024; // 100MB max
const CHUNK_SIZE = 64 * 1024; // 64KB chunks

/**
 * Generate a chunk of random bytes
 * @param {number} size - Size of chunk to generate
 * @returns {Uint8Array} Random bytes
 */
function generateRandomChunk(size) {
  const chunk = new Uint8Array(size);
  crypto.getRandomValues(chunk);
  return chunk;
}

/**
 * Handle download speed test request
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @param {Object} ctx - Execution context
 * @returns {Response} Streaming response with random bytes
 */
export async function handleDownload(request, env, ctx) {
  const url = new URL(request.url);
  const requestedSize = parseInt(url.searchParams.get('size') || '1048576', 10);

  // Validate and cap size
  const size = Math.min(Math.max(requestedSize, 1024), MAX_SIZE);

  // Get Cloudflare colo for response headers
  const cfRay = request.headers.get('cf-ray') || '';
  const colo = cfRay.split('-')[1] || request.cf?.colo || 'unknown';

  // Create a readable stream that generates random bytes
  let bytesSent = 0;
  const stream = new ReadableStream({
    pull(controller) {
      if (bytesSent >= size) {
        controller.close();
        return;
      }

      const remaining = size - bytesSent;
      const chunkSize = Math.min(CHUNK_SIZE, remaining);
      const chunk = generateRandomChunk(chunkSize);

      controller.enqueue(chunk);
      bytesSent += chunkSize;
    }
  });

  return new Response(stream, {
    status: 200,
    headers: {
      'Content-Type': 'application/octet-stream',
      'Content-Length': size.toString(),
      'Cache-Control': 'no-store, no-cache, must-revalidate',
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Expose-Headers': 'Content-Length, X-Server-Timing, X-CF-Colo',
      'X-Server-Timing': Date.now().toString(),
      'X-CF-Colo': colo,
      'X-Requested-Size': size.toString()
    }
  });
}

/**
 * Handle OPTIONS request for CORS
 * @returns {Response} CORS preflight response
 */
export function handleDownloadOptions() {
  return new Response(null, {
    status: 204,
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
      'Access-Control-Expose-Headers': 'Content-Length, X-Server-Timing, X-CF-Colo',
      'Access-Control-Max-Age': '86400'
    }
  });
}
