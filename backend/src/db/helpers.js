/**
 * Database query helpers for Deadspot
 */

/**
 * Generate a unique ID with optional prefix
 * @param {string} prefix - Optional prefix for the ID
 * @returns {string} Unique identifier
 */
export function generateId(prefix = '') {
  const timestamp = Date.now().toString(36);
  const random = Math.random().toString(36).substring(2, 10);
  return prefix ? `${prefix}_${timestamp}${random}` : `${timestamp}${random}`;
}

/**
 * Get current ISO timestamp
 * @returns {string} ISO formatted timestamp
 */
export function now() {
  return new Date().toISOString();
}

/**
 * Get today's date in YYYY-MM-DD format
 * @returns {string} Date string
 */
export function today() {
  return new Date().toISOString().split('T')[0];
}

/**
 * Get yesterday's date in YYYY-MM-DD format
 * @returns {string} Date string
 */
export function yesterday() {
  const date = new Date();
  date.setDate(date.getDate() - 1);
  return date.toISOString().split('T')[0];
}

/**
 * Execute a database query with error handling
 * @param {D1Database} db - D1 database instance
 * @param {string} query - SQL query
 * @param {Array} params - Query parameters
 * @returns {Promise<Object>} Query result
 */
export async function executeQuery(db, query, params = []) {
  try {
    const result = await db.prepare(query).bind(...params).run();
    return { success: true, result };
  } catch (error) {
    console.error('Database query error:', error);
    return { success: false, error: error.message };
  }
}

/**
 * Execute a SELECT query and return all rows
 * @param {D1Database} db - D1 database instance
 * @param {string} query - SQL query
 * @param {Array} params - Query parameters
 * @returns {Promise<Array>} Array of rows
 */
export async function queryAll(db, query, params = []) {
  try {
    const stmt = db.prepare(query);
    const result = await stmt.bind(...params).all();
    return result.results || [];
  } catch (error) {
    console.error('Database query error:', error);
    throw error;
  }
}

/**
 * Execute a SELECT query and return first row
 * @param {D1Database} db - D1 database instance
 * @param {string} query - SQL query
 * @param {Array} params - Query parameters
 * @returns {Promise<Object|null>} First row or null
 */
export async function queryFirst(db, query, params = []) {
  try {
    const stmt = db.prepare(query);
    const result = await stmt.bind(...params).first();
    return result;
  } catch (error) {
    console.error('Database query error:', error);
    throw error;
  }
}

/**
 * Execute an INSERT/UPDATE/DELETE and return changes
 * @param {D1Database} db - D1 database instance
 * @param {string} query - SQL query
 * @param {Array} params - Query parameters
 * @returns {Promise<Object>} Result with changes count
 */
export async function execute(db, query, params = []) {
  try {
    const stmt = db.prepare(query);
    const result = await stmt.bind(...params).run();
    return {
      success: result.success,
      changes: result.meta?.changes || 0,
      lastRowId: result.meta?.last_row_id
    };
  } catch (error) {
    console.error('Database execute error:', error);
    throw error;
  }
}

/**
 * Execute multiple statements in a batch
 * @param {D1Database} db - D1 database instance
 * @param {Array<{query: string, params: Array}>} statements - Array of statements
 * @returns {Promise<Array>} Array of results
 */
export async function batchExecute(db, statements) {
  try {
    const preparedStatements = statements.map(({ query, params = [] }) =>
      db.prepare(query).bind(...params)
    );
    const results = await db.batch(preparedStatements);
    return results;
  } catch (error) {
    console.error('Database batch error:', error);
    throw error;
  }
}

/**
 * Calculate grid coordinates for map clustering
 * @param {number} lat - Latitude
 * @param {number} lon - Longitude
 * @param {number} zoomLevel - Map zoom level (1-20)
 * @returns {{gridLat: number, gridLon: number}} Grid coordinates
 */
export function calculateGridCoords(lat, lon, zoomLevel) {
  // Grid size decreases as zoom level increases
  // At zoom 1: ~45 degree grid
  // At zoom 10: ~0.1 degree grid
  // At zoom 20: ~0.0001 degree grid
  const gridSize = 180 / Math.pow(2, zoomLevel);

  const gridLat = Math.floor(lat / gridSize) * gridSize;
  const gridLon = Math.floor(lon / gridSize) * gridSize;

  return { gridLat, gridLon };
}

/**
 * Generate grid ID from coordinates and level
 * @param {number} level - Grid level
 * @param {number} lat - Grid latitude
 * @param {number} lon - Grid longitude
 * @returns {string} Grid ID
 */
export function generateGridId(level, lat, lon) {
  return `grid_${level}_${lat.toFixed(6)}_${lon.toFixed(6)}`;
}

/**
 * Parse boolean query parameter
 * @param {string|null} value - Parameter value
 * @param {boolean} defaultValue - Default if not provided
 * @returns {boolean} Parsed boolean
 */
export function parseBool(value, defaultValue = false) {
  if (value === null || value === undefined) return defaultValue;
  return value === 'true' || value === '1';
}

/**
 * Parse integer query parameter
 * @param {string|null} value - Parameter value
 * @param {number} defaultValue - Default if not provided
 * @param {number} min - Minimum allowed value
 * @param {number} max - Maximum allowed value
 * @returns {number} Parsed integer
 */
export function parseInt(value, defaultValue = 0, min = -Infinity, max = Infinity) {
  if (value === null || value === undefined) return defaultValue;
  const parsed = Number.parseInt(value, 10);
  if (Number.isNaN(parsed)) return defaultValue;
  return Math.min(Math.max(parsed, min), max);
}

/**
 * Parse float query parameter
 * @param {string|null} value - Parameter value
 * @param {number} defaultValue - Default if not provided
 * @returns {number} Parsed float
 */
export function parseFloat(value, defaultValue = 0) {
  if (value === null || value === undefined) return defaultValue;
  const parsed = Number.parseFloat(value);
  if (Number.isNaN(parsed)) return defaultValue;
  return parsed;
}

/**
 * Build a WHERE clause from filter conditions
 * @param {Object} filters - Key-value pairs of filters
 * @returns {{clause: string, params: Array}} WHERE clause and parameters
 */
export function buildWhereClause(filters) {
  const conditions = [];
  const params = [];

  for (const [key, value] of Object.entries(filters)) {
    if (value !== null && value !== undefined && value !== '') {
      conditions.push(`${key} = ?`);
      params.push(value);
    }
  }

  const clause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
  return { clause, params };
}

/**
 * Sanitize and validate coordinates
 * @param {number} lat - Latitude
 * @param {number} lon - Longitude
 * @returns {{valid: boolean, lat: number, lon: number}} Validation result
 */
export function validateCoordinates(lat, lon) {
  const parsedLat = Number.parseFloat(lat);
  const parsedLon = Number.parseFloat(lon);

  if (Number.isNaN(parsedLat) || Number.isNaN(parsedLon)) {
    return { valid: false, lat: 0, lon: 0 };
  }

  if (parsedLat < -90 || parsedLat > 90 || parsedLon < -180 || parsedLon > 180) {
    return { valid: false, lat: parsedLat, lon: parsedLon };
  }

  return { valid: true, lat: parsedLat, lon: parsedLon };
}
