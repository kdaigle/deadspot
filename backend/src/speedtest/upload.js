/**
 * Upload speed test endpoint
 * Receives bytes and returns timing information
 */

const MAX_UPLOAD_SIZE = 100 * 1024 * 1024; // 100MB max

/**
 * Handle upload speed test request
 * @param {Request} request - Incoming request
 * @param {Object} env - Environment bindings
 * @param {Object} ctx - Execution context
 * @returns {Response} JSON response with timing info
 */
export async function handleUpload(request, env, ctx) {
  const startTime = Date.now();

  // Get Cloudflare colo for response headers
  const cfRay = request.headers.get('cf-ray') || '';
  const colo = cfRay.split('-')[1] || request.cf?.colo || 'unknown';

  // Check content length header
  const contentLength = parseInt(request.headers.get('content-length') || '0', 10);
  if (contentLength > MAX_UPLOAD_SIZE) {
    return new Response(
      JSON.stringify({
        error: 'Upload too large',
        maxSize: MAX_UPLOAD_SIZE,
        requestedSize: contentLength
      }),
      {
        status: 413,
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*'
        }
      }
    );
  }

  // Read the entire body to measure upload
  let bytesReceived = 0;
  try {
    const reader = request.body?.getReader();
    if (reader) {
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        bytesReceived += value.length;

        // Safety check for oversized uploads
        if (bytesReceived > MAX_UPLOAD_SIZE) {
          reader.cancel();
          return new Response(
            JSON.stringify({
              error: 'Upload too large',
              maxSize: MAX_UPLOAD_SIZE
            }),
            {
              status: 413,
              headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
              }
            }
          );
        }
      }
    }
  } catch (error) {
    return new Response(
      JSON.stringify({
        error: 'Failed to read upload',
        message: error.message
      }),
      {
        status: 400,
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*'
        }
      }
    );
  }

  const endTime = Date.now();
  const duration = endTime - startTime;

  const response = {
    bytesReceived,
    startTime,
    endTime,
    duration,
    colo,
    country: request.cf?.country || 'unknown',
    city: request.cf?.city || 'unknown'
  };

  return new Response(JSON.stringify(response), {
    status: 200,
    headers: {
      'Content-Type': 'application/json',
      'Cache-Control': 'no-store, no-cache, must-revalidate',
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Expose-Headers': 'X-Server-Timing, X-CF-Colo, X-Bytes-Received',
      'X-Server-Timing': startTime.toString(),
      'X-CF-Colo': colo,
      'X-Bytes-Received': bytesReceived.toString()
    }
  });
}

/**
 * Handle OPTIONS request for CORS
 * @returns {Response} CORS preflight response
 */
export function handleUploadOptions() {
  return new Response(null, {
    status: 204,
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Content-Length',
      'Access-Control-Expose-Headers': 'X-Server-Timing, X-CF-Colo, X-Bytes-Received',
      'Access-Control-Max-Age': '86400'
    }
  });
}
