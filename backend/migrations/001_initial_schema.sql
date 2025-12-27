-- Deadspot Network Performance Tracker Database Schema
-- Migration 001: Initial Schema

-- Users table with gamification stats
CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    username TEXT NOT NULL UNIQUE,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now')),

    -- Gamification stats
    total_tests INTEGER NOT NULL DEFAULT 0,
    unique_venues INTEGER NOT NULL DEFAULT 0,
    unique_networks INTEGER NOT NULL DEFAULT 0,
    first_discoveries INTEGER NOT NULL DEFAULT 0,
    current_streak INTEGER NOT NULL DEFAULT 0,
    longest_streak INTEGER NOT NULL DEFAULT 0,
    last_test_date TEXT,

    -- Personal bests
    best_download_speed REAL,
    best_upload_speed REAL,
    best_latency REAL
);

CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);
CREATE INDEX IF NOT EXISTS idx_users_total_tests ON users(total_tests DESC);

-- Test results table with all metrics
CREATE TABLE IF NOT EXISTS test_results (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),

    -- Network info
    network_type TEXT NOT NULL, -- 'wifi', 'cellular', 'ethernet'
    network_name TEXT,
    carrier TEXT,
    connection_type TEXT, -- '5g', '4g', 'lte', etc.
    signal_strength INTEGER, -- dBm

    -- Test metrics
    download_speed REAL NOT NULL, -- Mbps
    upload_speed REAL NOT NULL, -- Mbps
    latency REAL NOT NULL, -- ms
    jitter REAL,
    packet_loss REAL,

    -- Location data
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    accuracy REAL,
    altitude REAL,

    -- Venue info (from reverse geocoding)
    venue_id TEXT,
    venue_name TEXT,
    venue_type TEXT,
    address TEXT,
    city TEXT,
    state TEXT,
    country TEXT,
    postal_code TEXT,

    -- Additional metadata
    device_model TEXT,
    os_version TEXT,
    app_version TEXT,
    test_server TEXT,
    server_location TEXT,

    -- Cloudflare metadata
    cf_colo TEXT,
    cf_country TEXT,
    cf_city TEXT,

    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_results_user_id ON test_results(user_id);
CREATE INDEX IF NOT EXISTS idx_results_created_at ON test_results(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_results_location ON test_results(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_results_venue_id ON test_results(venue_id);
CREATE INDEX IF NOT EXISTS idx_results_network_type ON test_results(network_type);
CREATE INDEX IF NOT EXISTS idx_results_network_name ON test_results(network_name);
CREATE INDEX IF NOT EXISTS idx_results_city ON test_results(city);

-- Location grid for map aggregation (pre-computed clusters)
CREATE TABLE IF NOT EXISTS location_grid (
    id TEXT PRIMARY KEY,
    grid_level INTEGER NOT NULL, -- Zoom level grouping (1-20)
    grid_lat REAL NOT NULL,
    grid_lon REAL NOT NULL,

    -- Aggregated stats
    test_count INTEGER NOT NULL DEFAULT 0,
    avg_download_speed REAL,
    avg_upload_speed REAL,
    avg_latency REAL,
    min_download_speed REAL,
    max_download_speed REAL,

    -- Network breakdown
    wifi_count INTEGER NOT NULL DEFAULT 0,
    cellular_count INTEGER NOT NULL DEFAULT 0,

    -- Time range
    first_test_at TEXT,
    last_test_at TEXT,

    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_grid_level ON location_grid(grid_level);
CREATE INDEX IF NOT EXISTS idx_grid_location ON location_grid(grid_lat, grid_lon);
CREATE UNIQUE INDEX IF NOT EXISTS idx_grid_unique ON location_grid(grid_level, grid_lat, grid_lon);

-- Venue stats for comparisons
CREATE TABLE IF NOT EXISTS venue_stats (
    venue_id TEXT PRIMARY KEY,
    venue_name TEXT NOT NULL,
    venue_type TEXT,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    address TEXT,
    city TEXT,
    state TEXT,
    country TEXT,

    -- Aggregated stats
    test_count INTEGER NOT NULL DEFAULT 0,
    unique_testers INTEGER NOT NULL DEFAULT 0,

    -- Speed stats
    avg_download_speed REAL,
    avg_upload_speed REAL,
    avg_latency REAL,
    min_download_speed REAL,
    max_download_speed REAL,
    percentile_25_download REAL,
    percentile_75_download REAL,

    -- Network breakdown
    wifi_test_count INTEGER NOT NULL DEFAULT 0,
    cellular_test_count INTEGER NOT NULL DEFAULT 0,

    -- Best networks at venue
    best_wifi_network TEXT,
    best_wifi_speed REAL,
    best_carrier TEXT,
    best_carrier_speed REAL,

    -- Time data
    first_test_at TEXT,
    last_test_at TEXT,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_venue_stats_location ON venue_stats(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_venue_stats_city ON venue_stats(city);
CREATE INDEX IF NOT EXISTS idx_venue_stats_type ON venue_stats(venue_type);

-- Test targets (servers to test against)
CREATE TABLE IF NOT EXISTS test_targets (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    url TEXT NOT NULL,
    location TEXT NOT NULL,
    latitude REAL,
    longitude REAL,
    provider TEXT,
    is_active INTEGER NOT NULL DEFAULT 1,
    priority INTEGER NOT NULL DEFAULT 100,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_targets_active ON test_targets(is_active, priority);
CREATE INDEX IF NOT EXISTS idx_targets_location ON test_targets(latitude, longitude);

-- Venue cache for reverse geocoding results
CREATE TABLE IF NOT EXISTS venue_cache (
    id TEXT PRIMARY KEY,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,

    -- Venue data from geocoding
    venue_id TEXT,
    venue_name TEXT,
    venue_type TEXT,
    address TEXT,
    city TEXT,
    state TEXT,
    country TEXT,
    postal_code TEXT,

    -- Cache metadata
    source TEXT, -- 'foursquare', 'google', 'osm', etc.
    raw_response TEXT, -- JSON blob of original response
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    expires_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_venue_cache_location ON venue_cache(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_venue_cache_expires ON venue_cache(expires_at);

-- Achievements/badges earned by users
CREATE TABLE IF NOT EXISTS user_achievements (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    achievement_type TEXT NOT NULL,
    achievement_data TEXT, -- JSON with additional context
    earned_at TEXT NOT NULL DEFAULT (datetime('now')),

    FOREIGN KEY (user_id) REFERENCES users(id),
    UNIQUE(user_id, achievement_type)
);

CREATE INDEX IF NOT EXISTS idx_achievements_user ON user_achievements(user_id);
CREATE INDEX IF NOT EXISTS idx_achievements_type ON user_achievements(achievement_type);

-- Leaderboard cache (refreshed periodically)
CREATE TABLE IF NOT EXISTS leaderboard_cache (
    id TEXT PRIMARY KEY,
    leaderboard_type TEXT NOT NULL, -- 'global', 'city', 'venue'
    scope_id TEXT, -- city name, venue_id, etc.
    user_id TEXT NOT NULL,
    username TEXT NOT NULL,
    rank INTEGER NOT NULL,
    score REAL NOT NULL,
    metadata TEXT, -- JSON with additional stats
    updated_at TEXT NOT NULL DEFAULT (datetime('now')),

    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_leaderboard_type ON leaderboard_cache(leaderboard_type, scope_id);
CREATE INDEX IF NOT EXISTS idx_leaderboard_rank ON leaderboard_cache(leaderboard_type, scope_id, rank);

-- Insert default test targets
INSERT OR IGNORE INTO test_targets (id, name, url, location, provider, priority) VALUES
    ('target_cf_global', 'Cloudflare Global', 'https://speed.cloudflare.com', 'Global', 'Cloudflare', 1),
    ('target_cf_us', 'Cloudflare US', 'https://speed.cloudflare.com', 'United States', 'Cloudflare', 10),
    ('target_cf_eu', 'Cloudflare EU', 'https://speed.cloudflare.com', 'Europe', 'Cloudflare', 10),
    ('target_cf_asia', 'Cloudflare Asia', 'https://speed.cloudflare.com', 'Asia', 'Cloudflare', 10);
