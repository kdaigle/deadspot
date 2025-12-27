# Network Performance Tracker - Technical Specification

## Overview

A cross-platform mobile application that enables users to measure and crowdsource real-world network performance data. Users run speed tests, latency tests to specific services, and submit results tied to their location. All results are browsable on a map interface.

---

## Table of Contents

1. [Product Requirements](#1-product-requirements)
2. [Technical Architecture](#2-technical-architecture)
3. [Mobile Application](#3-mobile-application)
4. [Backend Services](#4-backend-services)
5. [Speed Test Implementation](#5-speed-test-implementation)
6. [Target-Specific Latency Testing](#6-target-specific-latency-testing)
7. [Network Information Collection](#7-network-information-collection)
8. [Location Services](#8-location-services)
9. [User Identity System](#9-user-identity-system)
10. [Data Model](#10-data-model)
11. [Map Interface](#11-map-interface)
12. [API Specification](#12-api-specification)
13. [Cost Projections](#13-cost-projections)
14. [Development Phases](#14-development-phases)

---

## 1. Product Requirements

### 1.1 Core Features

| Feature | Description | Priority |
|---------|-------------|----------|
| Speed Test | Measure download speed, upload speed, latency, and jitter | P0 |
| Target Latency Test | Measure latency to specific services (cloud gaming, video conferencing) | P0 |
| Network Detection | Automatically identify network type, carrier/SSID, and generation | P0 |
| Location Resolution | Capture coordinates and resolve to venue names | P0 |
| Result Submission | Store test results with all metadata | P0 |
| Map Browser | View all crowdsourced results on an interactive map | P0 |
| Search | Find results by venue, network, or location | P1 |
| User Identity | Auto-generated usernames and avatars | P1 |
| Custom Targets | User-defined latency test endpoints | P2 |

### 1.2 Platform Support

- **Platform**: iOS (iPhone, iPad)
- **Framework**: Flutter (enables future Android expansion if needed)
- **Android**: Not in scope for initial release; architecture supports future expansion

### 1.3 Design Philosophy

**Inspiration**: Foursquare/Swarm — playful, social, collectible

The app should NOT feel like a serious network diagnostic tool. It should feel like a game where you're collecting network "check-ins" at locations. Users should want to run tests because it's fun, not because they need to troubleshoot.

**Key UX Principles**:
- **Delightful animations**: Satisfying speed gauge animations, celebratory results
- **Collectible feel**: "You've tested 12 hotels!" not "12 test results recorded"
- **Light gamification**: Streaks, badges, personal bests
- **Social proof**: See how your network compares to others at this venue
- **Personality**: Playful copy, fun username/avatar system, emoji use

### 1.4 User Flow

```
1. User opens app → Fun greeting with their avatar
2. Home screen shows: "Ready to test?" with big, inviting button
3. App auto-detects network → Displayed playfully ("You're on Marriott_Guest 📶")
4. User selects optional targets (cloud gaming, video calls) via fun toggles
5. User taps "GO!" button (prominent, satisfying)
6. Animated speed test runs with engaging visuals
7. Results appear with celebration/personality:
   - "🚀 Blazing fast!" or "🐌 Oof, that's rough"
   - Comparison: "Faster than 73% of tests here!"
8. Location detected → "Looks like you're at Marriott Downtown"
9. User taps "Drop a Pin" to submit (like a Foursquare check-in)
10. Confirmation with stats: "Your 47th test! 🎯"
11. Optional: View map to see all your "pins"
```

### 1.5 Gamification Elements (Light Touch)

| Element | Description | Implementation |
|---------|-------------|----------------|
| **Test Streak** | Consecutive days with at least one test | "🔥 5 day streak!" |
| **Venue Collector** | Unique venues tested | "You've tested 23 different spots!" |
| **Personal Bests** | Fastest download, lowest latency | "New record! 📈" |
| **First Finder** | First to test a venue | "First one here! 🏆" badge on venue |
| **Network Explorer** | Different network types tested | "WiFi 6 unlocked!" |
| **City Coverage** | Percentage of city tested | Progress bar on city view |

**What we're NOT doing** (to keep it light):
- No leaderboards competing against others
- No points/currency systems
- No unlockable features behind gamification
- No push notifications nagging to test

---

## 2. Technical Architecture

### 2.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     MOBILE APP (Flutter)                        │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐          │
│  │  Speed   │ │ Latency  │ │ Network  │ │ Location │          │
│  │  Test    │ │  Test    │ │  Info    │ │ Service  │          │
│  └──────────┘ └──────────┘ └──────────┘ └──────────┘          │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    CLOUDFLARE EDGE                              │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐             │
│  │   Workers   │  │     D1      │  │     R2      │             │
│  │  (API +     │  │  (SQLite    │  │  (Assets)   │             │
│  │ Speed Test) │  │  Database)  │  │             │             │
│  └─────────────┘  └─────────────┘  └─────────────┘             │
└─────────────────────────────────────────────────────────────────┘
                              │
              ┌───────────────┼───────────────┐
              ▼               ▼               ▼
      ┌─────────────┐ ┌─────────────┐ ┌─────────────┐
      │   Mapbox    │ │  DiceBear   │ │   Target    │
      │ (Geocoding) │ │  (Avatars)  │ │  Endpoints  │
      └─────────────┘ └─────────────┘ └─────────────┘
```

### 2.2 Technology Choices

| Component | Technology | Rationale |
|-----------|------------|-----------|
| Mobile Framework | Flutter | Single codebase, good native performance for network operations |
| Backend Compute | Cloudflare Workers | No cold starts, global edge distribution, cost-effective |
| Database | Cloudflare D1 | SQLite at edge, excellent read performance, generous free tier |
| Geocoding (Primary) | Apple/Google on-device | Free, no API calls |
| Geocoding (Fallback) | Mapbox | Good POI coverage, reasonable pricing |
| Avatars | DiceBear | Free, deterministic generation |
| Maps | Mapbox GL | Cost-effective, good clustering support |

### 2.3 Why Cloudflare Over Traditional Cloud

1. **Speed tests measure real network performance**: Workers run at 300+ edge locations, so tests measure the user's actual network, not distance to a single datacenter.
2. **No cold starts**: Workers execute in <1ms, critical for latency measurements.
3. **No egress fees**: Speed test data transfer costs nothing.
4. **Global read replicas**: D1 serves reads from edge locations near users.
5. **Cost**: Free tier covers ~100K requests/day.

---

## 3. Mobile Application

### 3.1 Project Structure

```
lib/
├── main.dart
├── models/
│   ├── test_result.dart
│   ├── test_target.dart
│   ├── network_info.dart
│   ├── location_result.dart
│   ├── user.dart
│   └── user_stats.dart
├── services/
│   ├── speed_test_service.dart
│   ├── latency_test_service.dart
│   ├── network_info_service.dart
│   ├── location_service.dart
│   ├── api_service.dart
│   ├── user_service.dart
│   └── gamification_service.dart
├── screens/
│   ├── home_screen.dart
│   ├── test_screen.dart
│   ├── results_screen.dart
│   ├── celebration_screen.dart
│   ├── map_screen.dart
│   ├── profile_screen.dart
│   ├── search_screen.dart
│   └── custom_target_screen.dart
├── widgets/
│   ├── speed_gauge.dart
│   ├── animated_go_button.dart
│   ├── result_celebration.dart
│   ├── streak_badge.dart
│   ├── venue_card.dart
│   ├── latency_card.dart
│   ├── network_badge.dart
│   └── target_selector.dart
├── animations/
│   ├── confetti.dart
│   ├── pulse_animation.dart
│   └── count_up_animation.dart
└── platform/
    ├── network_info_channel.dart
    └── geocoder_channel.dart

ios/
├── Runner/
│   ├── NetworkInfoPlugin.swift
│   └── GeocoderPlugin.swift
```

### 3.2 Required Permissions

**iOS (Info.plist)**:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Your location helps us map network performance in your area</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Background location allows automatic network testing</string>
```

### 3.3 Dependencies

```yaml
# pubspec.yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Networking
  http: ^1.1.0
  
  # Location & Maps
  geolocator: ^10.0.0
  flutter_map: ^6.0.0
  flutter_map_marker_cluster: ^1.3.0
  latlong2: ^0.9.0
  
  # Storage
  shared_preferences: ^2.2.0
  
  # UI & Animations
  flutter_svg: ^2.0.0
  lottie: ^2.7.0                    # For playful animations
  confetti_widget: ^0.4.0           # Celebration effects
  animated_text_kit: ^4.2.0         # Fun text animations
  flutter_animate: ^4.3.0           # Easy animation chains
  
  # State & Utils
  provider: ^6.0.0
  uuid: ^4.0.0
```

---

## 4. Backend Services

### 4.1 Cloudflare Worker Endpoints

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/download` | GET | Speed test download stream |
| `/upload` | POST | Speed test upload receiver |
| `/ping` | GET | Latency measurement |
| `/api/users` | POST | Create new user |
| `/api/results` | POST | Submit test result |
| `/api/results` | GET | Query results |
| `/api/map/clusters` | GET | Get map data |
| `/api/search` | GET | Search results |
| `/api/targets` | GET | Get test target list |

### 4.2 Worker Configuration

```toml
# wrangler.toml
name = "network-tracker"
main = "src/index.js"
compatibility_date = "2024-01-01"

[[d1_databases]]
binding = "DB"
database_name = "network-tracker-db"
database_id = "<your-database-id>"

[vars]
MAPBOX_TOKEN = "<your-mapbox-token>"
```

### 4.3 Rate Limiting

| Endpoint | Limit | Window |
|----------|-------|--------|
| `/download` | 10 requests | per minute per IP |
| `/upload` | 10 requests | per minute per IP |
| `/api/results` POST | 30 requests | per minute per user |
| `/api/*` GET | 100 requests | per minute per IP |

---

## 5. Speed Test Implementation

### 5.1 Test Methodology

**Download Test**:
1. Client requests byte stream from `/download?size=<bytes>`
2. Server streams random bytes
3. Client measures `bytes_received / time_elapsed`
4. Adaptive sizing: start with 1MB, increase to 25MB for fast connections

**Upload Test**:
1. Client generates random bytes locally
2. Client POSTs to `/upload`
3. Server acknowledges with byte count and timing
4. Calculate `bytes_sent / time_elapsed`
5. Adaptive sizing: 0.5MB to 10MB based on connection speed

**Latency Test**:
1. Client sends GET to `/ping`
2. Server responds immediately with timestamp
3. Client measures round-trip time
4. Repeat 20 times, calculate median

**Jitter Calculation**:
```
jitter = average(|latency[n] - latency[n-1]|) for all consecutive samples
```

### 5.2 Server Implementation

```javascript
// Speed test endpoints (Cloudflare Worker)

// Download endpoint
if (url.pathname === '/download') {
  const size = Math.min(
    parseInt(url.searchParams.get('size') || '10000000'),
    100000000 // 100MB cap
  );
  
  const stream = new ReadableStream({
    start(controller) {
      let sent = 0;
      const chunkSize = 65536; // 64KB chunks
      
      function pushChunk() {
        if (sent >= size) {
          controller.close();
          return;
        }
        const chunk = new Uint8Array(Math.min(chunkSize, size - sent));
        crypto.getRandomValues(chunk);
        controller.enqueue(chunk);
        sent += chunk.length;
        setTimeout(pushChunk, 0);
      }
      pushChunk();
    }
  });
  
  return new Response(stream, {
    headers: {
      'Content-Type': 'application/octet-stream',
      'Content-Length': size.toString(),
      'Cache-Control': 'no-store'
    }
  });
}

// Upload endpoint
if (url.pathname === '/upload' && request.method === 'POST') {
  const startTime = Date.now();
  let bytesReceived = 0;
  
  const reader = request.body.getReader();
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    bytesReceived += value.length;
  }
  
  return Response.json({
    bytesReceived,
    durationMs: Date.now() - startTime,
    serverTime: startTime
  });
}

// Ping endpoint
if (url.pathname === '/ping') {
  return Response.json({
    serverTime: Date.now(),
    colo: request.cf?.colo // Cloudflare datacenter code
  }, {
    headers: { 'Cache-Control': 'no-store' }
  });
}
```

### 5.3 Client Implementation

```dart
class SpeedTestService {
  static const String baseUrl = 'https://speedtest.yourdomain.com';
  
  Future<SpeedTestResult> runFullTest({
    Function(String stage, double progress)? onProgress,
  }) async {
    // 1. Latency test (20 samples)
    final latencyResult = await _measureLatency();
    
    // 2. Download test (adaptive: 1MB, 5MB, 25MB)
    final downloadMbps = await _measureDownload(onProgress);
    
    // 3. Upload test (adaptive: 0.5MB, 2MB, 10MB)
    final uploadMbps = await _measureUpload(onProgress);
    
    return SpeedTestResult(
      downloadMbps: downloadMbps,
      uploadMbps: uploadMbps,
      latencyMs: latencyResult.median,
      jitterMs: latencyResult.jitter,
      serverLocation: latencyResult.serverLocation,
      timestamp: DateTime.now(),
    );
  }
}
```

---

## 6. Target-Specific Latency Testing

### 6.1 Purpose

Measure latency to specific services users care about, not just generic internet speed. Cloud gaming requires <40ms latency; a user might have 15ms to Cloudflare edge but 80ms to GeForce NOW servers.

### 6.2 Built-in Test Targets

| ID | Name | Category | Endpoints | Latency Thresholds |
|----|------|----------|-----------|-------------------|
| `cloudflare` | General Internet | General | 1.1.1.1, cloudflare.com | Excellent <30ms, Good <60ms |
| `geforcenow` | GeForce NOW | Cloud Gaming | Regional servers | Excellent <20ms, Good <40ms |
| `xcloud` | Xbox Cloud Gaming | Cloud Gaming | xboxlive.com endpoints | Excellent <20ms, Good <40ms |
| `luna` | Amazon Luna | Cloud Gaming | luna.amazon.com | Excellent <20ms, Good <40ms |
| `zoom` | Zoom | Video Conferencing | zoom.us | Excellent <50ms, Good <100ms |
| `meet` | Google Meet | Video Conferencing | meet.google.com | Excellent <50ms, Good <100ms |
| `teams` | Microsoft Teams | Video Conferencing | teams.microsoft.com | Excellent <50ms, Good <100ms |
| `discord` | Discord | Communication | discord.com | Excellent <50ms, Good <100ms |
| `steam` | Steam | Gaming | steam.com | Excellent <50ms, Good <100ms |
| `github` | GitHub | Development | github.com, api.github.com | Excellent <100ms, Good <200ms |

### 6.3 Test Method

**TCP Connection Timing** (not ICMP ping, which is restricted on mobile):

```dart
Future<LatencyResult> measureTcpLatency(String host, int port) async {
  final latencies = <double>[];
  
  // Resolve DNS once (exclude from timing)
  final addresses = await InternetAddress.lookup(host);
  final ip = addresses.first.address;
  
  // Take 20 samples
  for (int i = 0; i < 20; i++) {
    final stopwatch = Stopwatch()..start();
    
    final socket = await Socket.connect(ip, port, timeout: Duration(seconds: 5));
    
    stopwatch.stop();
    latencies.add(stopwatch.elapsedMicroseconds / 1000.0);
    
    await socket.close();
    await Future.delayed(Duration(milliseconds: 100));
  }
  
  return LatencyResult(
    samples: latencies,
    median: _calculateMedian(latencies),
    jitter: _calculateJitter(latencies),
  );
}
```

### 6.4 Multi-Endpoint Testing

For services with regional servers, test all endpoints and report the best:

```dart
Future<MultiEndpointResult> measureBestEndpoint(List<String> endpoints) async {
  final results = await Future.wait(
    endpoints.map((e) => measureTcpLatency(e, 443))
  );
  
  // Return the endpoint with lowest median latency
  return results.reduce((a, b) => a.median < b.median ? a : b);
}
```

### 6.5 Custom Targets

Users can add custom endpoints:

**Input formats accepted**:
- Hostname: `game-server.example.com`
- IP address: `192.168.1.1`
- Host:port: `game-server.example.com:27015`
- URL: `https://api.example.com`

**Validation**: Attempt TCP connection before saving. Reject if unreachable.

### 6.6 Dynamic Target Updates

Fetch target list from API to update without app releases:

```
GET /api/targets

Response:
{
  "version": "2024.1",
  "targets": [
    {
      "id": "geforcenow",
      "name": "GeForce NOW",
      "category": "Cloud Gaming",
      "endpoints": ["us-west.geforcenow.com", "us-east.geforcenow.com"],
      "port": 443,
      "thresholds": {"excellent": 20, "good": 40, "fair": 80}
    }
  ]
}
```

Cache locally for offline use. Refresh hourly.

---

## 7. Network Information Collection

### 7.1 Data to Collect

| Field | WiFi | Cellular | Source |
|-------|------|----------|--------|
| Connection Type | "wifi" | "cellular" | Both platforms |
| Network Name | SSID | Carrier Name | Platform API |
| Network Generation | WiFi 4/5/6 | 2G/3G/4G/5G | Platform API |
| Signal Strength | RSSI (if available) | dBm (if available) | Platform API |
| Frequency | 2.4GHz / 5GHz | Band (if available) | Platform API |

### 7.2 iOS Implementation

```swift
// NetworkInfoPlugin.swift
import CoreTelephony
import SystemConfiguration.CaptiveNetwork

func getNetworkInfo() -> [String: Any?] {
  var info: [String: Any?] = [:]
  
  // Detect connection type
  let isWifi = !isUsingCellular()
  info["connectionType"] = isWifi ? "wifi" : "cellular"
  
  if isWifi {
    // WiFi info (requires location permission on iOS 13+)
    if let interfaces = CNCopySupportedInterfaces() as? [String],
       let interface = interfaces.first,
       let networkInfo = CNCopyCurrentNetworkInfo(interface as CFString) as? [String: Any] {
      info["wifiSSID"] = networkInfo[kCNNetworkInfoKeySSID as String]
    }
    // WiFi generation not directly available; infer from speed
    info["wifiGeneration"] = "unknown"
  } else {
    // Cellular info
    let networkInfo = CTTelephonyNetworkInfo()
    if let carrier = networkInfo.serviceSubscriberCellularProviders?.values.first {
      info["carrierName"] = carrier.carrierName
    }
    if let radioTech = networkInfo.serviceCurrentRadioAccessTechnology?.values.first {
      info["cellularGeneration"] = mapRadioTech(radioTech)
    }
  }
  
  return info
}

func mapRadioTech(_ tech: String) -> String {
  switch tech {
  case CTRadioAccessTechnologyNRNSA, CTRadioAccessTechnologyNR: return "5G"
  case CTRadioAccessTechnologyLTE: return "4G LTE"
  case CTRadioAccessTechnologyWCDMA, CTRadioAccessTechnologyHSDPA: return "3G"
  case CTRadioAccessTechnologyEdge, CTRadioAccessTechnologyGPRS: return "2G"
  default: return "Unknown"
  }
}
```

---

## 8. Location Services

### 8.1 Location Resolution Strategy

```
┌─────────────────────────────────────────────────────┐
│              Location Resolution Flow               │
└─────────────────────────────────────────────────────┘
                        │
                        ▼
          ┌─────────────────────────┐
          │ 1. Get GPS coordinates  │
          └─────────────────────────┘
                        │
                        ▼
          ┌─────────────────────────┐
          │ 2. Check venue cache    │────── Hit ─────► Return
          │    (within 100m)        │
          └─────────────────────────┘
                        │ Miss
                        ▼
          ┌─────────────────────────┐
          │ 3. Device geocoder      │────── Good POI ─► Cache & Return
          │    (Apple/Google)       │
          └─────────────────────────┘
                        │ No POI name
                        ▼
          ┌─────────────────────────┐
          │ 4. Mapbox API           │────── Cache & Return
          │    (paid fallback)      │
          └─────────────────────────┘
```

### 8.2 Data Collected

| Field | Description | Source |
|-------|-------------|--------|
| latitude | GPS latitude | Device |
| longitude | GPS longitude | Device |
| venueName | POI name (e.g., "Marriott Downtown") | Geocoder |
| venueCategory | POI type (e.g., "Hotel") | Geocoder |
| address | Street address | Geocoder |
| city | City name | Geocoder |
| country | Country name | Geocoder |

### 8.3 Device Geocoding

**iOS** (CLGeocoder):
```swift
let geocoder = CLGeocoder()
let placemarks = try await geocoder.reverseGeocodeLocation(location)
// Returns: name, thoroughfare, locality, country, areasOfInterest
```

**Android** (Geocoder):
```kotlin
val geocoder = Geocoder(context)
val addresses = geocoder.getFromLocation(lat, lng, 1)
// Returns: featureName, thoroughfare, locality, countryName
```

**Cost**: Free, unlimited.

**Limitation**: POI coverage is inconsistent. Hotels and airports work well; smaller businesses may not resolve.

### 8.4 Mapbox Fallback

```
GET https://api.mapbox.com/geocoding/v5/mapbox.places/{lng},{lat}.json
    ?types=poi
    &limit=1
    &access_token={token}
```

**Cost**: 100K requests/month free, then $0.50/1K.

### 8.5 Venue Caching

Cache Mapbox results in D1 to avoid repeat API calls:

```sql
CREATE TABLE venue_cache (
  latitude REAL,
  longitude REAL,
  venue_name TEXT,
  venue_category TEXT,
  address TEXT,
  city TEXT,
  country TEXT,
  cached_at TIMESTAMP,
  PRIMARY KEY (latitude, longitude)
);
```

**Cache lookup**: Find cached venues within 100m of current coordinates.

**Expected savings**: 60-80% reduction in Mapbox API calls in populated areas.

---

## 9. User Identity System

### 9.1 Username Generation

Auto-generate fun, memorable usernames:

```
Pattern: {Adjective}{Noun}{Number}

Adjectives: Swift, Blazing, Turbo, Quantum, Cosmic, Electric,
            Sonic, Hyper, Mega, Ultra, Super, Rapid, Lightning,
            Thunder, Stellar, Atomic, Cyber, Neon, Pixel, Digital

Nouns: Panda, Phoenix, Dragon, Falcon, Tiger, Wolf, Shark,
       Eagle, Cheetah, Dolphin, Hawk, Lion, Panther, Cobra,
       Raven, Bear, Fox, Owl, Rocket, Comet, Meteor, Pulsar

Number: 1-999

Examples: SwiftPanda742, CosmicFalcon88, TurboShark203
```

### 9.2 Avatar Generation

Use DiceBear API for deterministic avatar generation:

```
https://api.dicebear.com/7.x/bottts/svg?seed={username}
```

**Style**: `bottts` (robot avatars)

**Cost**: Free.

**Implementation**: Generate URL from username; no storage required.

### 9.3 User Storage

```sql
CREATE TABLE users (
  id TEXT PRIMARY KEY,          -- UUID
  username TEXT UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  last_active TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  total_tests INTEGER DEFAULT 0,
  
  -- Gamification stats
  unique_venues INTEGER DEFAULT 0,
  current_streak INTEGER DEFAULT 0,
  longest_streak INTEGER DEFAULT 0,
  last_test_date DATE,
  best_download_mbps REAL,
  best_upload_mbps REAL,
  best_latency_ms REAL,
  first_finder_count INTEGER DEFAULT 0  -- Venues where user was first tester
);
```

Store user ID locally on device. No authentication required.

### 9.4 Playful Copy Examples

**Greetings** (rotate randomly):
- "Hey SwiftPanda742! Ready to drop a pin? 📍"
- "Welcome back, speed demon! 🚀"
- "SwiftPanda742 is in the house! Let's test some networks."

**Network Detection**:
- "Ooh, you're on Marriott_Guest. Let's see what they're working with! 📶"
- "5G spotted! This should be good... 🔥"
- "WiFi 6 detected. Fancy! ✨"

**Results - Fast**:
- "WHOOOOSH! 🚀 That's blazing fast!"
- "Now we're cooking! 🔥"
- "Your network is absolutely crushing it!"

**Results - Slow**:
- "Oof. That's... not great. 🐌"
- "Well, at least the venue is nice? 😅"
- "Might want to find a coffee shop..."

**Results - Comparison**:
- "Faster than 73% of tests here! You found a good spot."
- "Hmm, others got better speeds here. Maybe try near the lobby?"

**Achievements**:
- "🎯 Test #50! You're a network mapping machine!"
- "🔥 5 day streak! Keep it going!"
- "🏆 First one to test this spot! You're a pioneer."
- "🗺️ New city unlocked: Chicago!"

---

## 10. Data Model

### 10.1 Database Schema

```sql
-- Users
CREATE TABLE users (
  id TEXT PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  last_active TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  total_tests INTEGER DEFAULT 0,
  
  -- Gamification
  unique_venues INTEGER DEFAULT 0,
  unique_cities INTEGER DEFAULT 0,
  current_streak INTEGER DEFAULT 0,
  longest_streak INTEGER DEFAULT 0,
  last_test_date DATE,
  best_download_mbps REAL,
  best_upload_mbps REAL,
  best_latency_ms REAL,
  first_finder_count INTEGER DEFAULT 0
);

-- Test Results
CREATE TABLE test_results (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  
  -- Speed test metrics
  download_mbps REAL NOT NULL,
  upload_mbps REAL NOT NULL,
  latency_ms REAL NOT NULL,
  jitter_ms REAL NOT NULL,
  
  -- Network information
  connection_type TEXT NOT NULL,      -- 'wifi' or 'cellular'
  network_name TEXT,                  -- SSID or carrier name
  network_generation TEXT,            -- 'WiFi 5', '5G', etc.
  
  -- Location
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  venue_name TEXT,
  venue_category TEXT,
  city TEXT,
  country TEXT,
  
  -- Target-specific latency (JSON)
  target_latencies TEXT,              -- {"geforcenow": 45.2, "zoom": 32.1}
  
  -- Gamification
  is_first_at_venue INTEGER DEFAULT 0,  -- 1 if user was first to test here
  is_personal_best INTEGER DEFAULT 0,   -- 1 if this was a personal best
  
  -- Metadata
  device_model TEXT,
  os_version TEXT,
  app_version TEXT,
  server_location TEXT,               -- Cloudflare colo code
  
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  
  FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Location Grid (for efficient map queries)
CREATE TABLE location_grid (
  grid_cell TEXT PRIMARY KEY,         -- "40.71:-74.00" (0.01 degree precision)
  test_count INTEGER DEFAULT 0,
  avg_download REAL,
  avg_upload REAL,
  avg_latency REAL,
  first_tester_id TEXT,               -- User who first tested this cell
  first_tested_at TIMESTAMP,
  last_updated TIMESTAMP
);

-- Venue Stats (for comparisons and "first finder")
CREATE TABLE venue_stats (
  venue_key TEXT PRIMARY KEY,         -- normalized venue name + city
  venue_name TEXT NOT NULL,
  city TEXT,
  country TEXT,
  test_count INTEGER DEFAULT 0,
  avg_download REAL,
  avg_upload REAL,
  avg_latency REAL,
  first_tester_id TEXT,
  first_tested_at TIMESTAMP,
  last_updated TIMESTAMP
);

-- Test Targets (updateable without app release)
CREATE TABLE test_targets (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  description TEXT,
  endpoints TEXT NOT NULL,            -- JSON array
  port INTEGER DEFAULT 443,
  thresholds TEXT,                    -- JSON: {"excellent": 20, "good": 40}
  icon_url TEXT,
  active INTEGER DEFAULT 1,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Venue Cache (reduce Mapbox API calls)
CREATE TABLE venue_cache (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  venue_name TEXT,
  venue_category TEXT,
  address TEXT,
  city TEXT,
  country TEXT,
  cached_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX idx_results_location ON test_results(latitude, longitude);
CREATE INDEX idx_results_user ON test_results(user_id);
CREATE INDEX idx_results_created ON test_results(created_at);
CREATE INDEX idx_results_network ON test_results(connection_type, network_name);
CREATE INDEX idx_results_venue ON test_results(venue_name);
CREATE INDEX idx_venue_cache_coords ON venue_cache(latitude, longitude);
CREATE INDEX idx_venue_stats_city ON venue_stats(city);
```

### 10.2 Test Result JSON Structure

```json
{
  "id": "uuid-v4",
  "userId": "uuid-v4",
  "downloadMbps": 94.5,
  "uploadMbps": 12.3,
  "latencyMs": 18.2,
  "jitterMs": 2.1,
  "connectionType": "wifi",
  "networkName": "Marriott_Guest",
  "networkGeneration": "WiFi 5",
  "latitude": 37.7749,
  "longitude": -122.4194,
  "venueName": "San Francisco Marriott Marquis",
  "venueCategory": "Hotel",
  "city": "San Francisco",
  "country": "United States",
  "targetLatencies": {
    "cloudflare": 12.4,
    "geforcenow": 38.7,
    "zoom": 24.1
  },
  "deviceModel": "iPhone 15 Pro",
  "osVersion": "iOS 17.2",
  "appVersion": "1.0.0",
  "serverLocation": "SJC",
  "createdAt": "2024-01-15T10:30:00Z"
}
```

---

## 11. Map Interface

### 11.1 Features

| Feature | Description |
|---------|-------------|
| Clustered markers | Group nearby results at low zoom levels |
| Color coding | Green (fast) to red (slow) based on download speed |
| Marker icons | WiFi or cellular icon based on connection type |
| Tap to view | Show result details in bottom sheet |
| Filter by network | WiFi only, cellular only, or all |
| Search | Find by venue name, city, or network |

### 11.2 Clustering Strategy

| Zoom Level | Display Mode |
|------------|--------------|
| 1-8 | Country/region aggregates from location_grid |
| 9-11 | City-level clusters |
| 12-14 | Neighborhood clusters |
| 15+ | Individual markers |

### 11.3 Color Scale

| Download Speed | Color | Hex |
|----------------|-------|-----|
| ≥100 Mbps | Green | #22C55E |
| 50-99 Mbps | Light Green | #84CC16 |
| 25-49 Mbps | Yellow | #EAB308 |
| 10-24 Mbps | Orange | #F97316 |
| <10 Mbps | Red | #EF4444 |

### 11.4 Map Provider

**Mapbox GL** via `flutter_map` package.

Tile URL:
```
https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/{z}/{x}/{y}@2x?access_token={token}
```

---

## 11A. UI/UX Specification

### 11A.1 Visual Design Direction

**Personality**: Playful, modern, slightly cheeky — not corporate or utilitarian

**Color Palette**:
| Usage | Color | Hex |
|-------|-------|-----|
| Primary action | Electric Blue | #3B82F6 |
| Success/Fast | Vibrant Green | #22C55E |
| Warning/Medium | Warm Yellow | #EAB308 |
| Error/Slow | Coral Red | #EF4444 |
| Background | Near Black | #0F172A |
| Surface | Dark Slate | #1E293B |
| Text Primary | White | #FFFFFF |
| Text Secondary | Slate | #94A3B8 |

**Typography**:
- Headlines: SF Pro Rounded (or Inter with rounded alternates)
- Body: SF Pro Text
- Numbers/Stats: SF Mono or tabular figures

**Iconography**: Rounded, friendly icons. Use emoji liberally in copy.

### 11A.2 Key Screen Specifications

**Home Screen**:
```
┌─────────────────────────────────┐
│  [Avatar]  Hey SwiftPanda742!   │
│            Ready to test? 🚀    │
│                                 │
│  ┌─────────────────────────────┐│
│  │  📶 Marriott_Guest          ││
│  │  WiFi 5 · Strong signal     ││
│  └─────────────────────────────┘│
│                                 │
│  Test these too? (optional)     │
│  ┌──────┐ ┌──────┐ ┌──────┐    │
│  │ 🎮   │ │ 📹   │ │ 💬   │    │
│  │Gaming│ │Video │ │Discord│   │
│  └──────┘ └──────┘ └──────┘    │
│                                 │
│         ╔═══════════╗           │
│         ║    GO!    ║           │
│         ╚═══════════╝           │
│                                 │
│  🔥 5 day streak!    📍 47 pins │
└─────────────────────────────────┘
```

**Test Running Screen**:
```
┌─────────────────────────────────┐
│                                 │
│      ┌─────────────────┐        │
│      │                 │        │
│      │   ◉ 94.5       │        │
│      │     Mbps        │        │
│      │                 │        │
│      └─────────────────┘        │
│         Downloading...          │
│                                 │
│  ████████████░░░░░░░  62%      │
│                                 │
│                                 │
└─────────────────────────────────┘
```
- Speed gauge animates smoothly
- Numbers count up satisfyingly
- Progress bar has subtle pulse

**Results Screen**:
```
┌─────────────────────────────────┐
│        🚀 BLAZING FAST!         │
│                                 │
│  ┌─────────┐ ┌─────────┐       │
│  │ ↓ 94.5  │ │ ↑ 12.3  │       │
│  │  Mbps   │ │  Mbps   │       │
│  │Download │ │ Upload  │       │
│  └─────────┘ └─────────┘       │
│                                 │
│  ┌─────────┐ ┌─────────┐       │
│  │  18 ms  │ │  2 ms   │       │
│  │ Latency │ │ Jitter  │       │
│  └─────────┘ └─────────┘       │
│                                 │
│  Faster than 73% of tests here! │
│                                 │
│  📍 Marriott Downtown           │
│  San Francisco                  │
│                                 │
│  ┌─────────────────────────────┐│
│  │     📍 Drop a Pin           ││
│  └─────────────────────────────┘│
│                                 │
│         [Test Again]            │
└─────────────────────────────────┘
```

**Celebration Overlay** (on achievements):
```
┌─────────────────────────────────┐
│    ✨  ✨  ✨  ✨  ✨  ✨  ✨    │
│                                 │
│         🏆 NEW BADGE!           │
│                                 │
│      ┌───────────────┐          │
│      │   🔥 5 Day    │          │
│      │    Streak!    │          │
│      └───────────────┘          │
│                                 │
│    You're on fire! Keep it up.  │
│                                 │
│         [ Awesome! ]            │
│                                 │
└─────────────────────────────────┘
```
- Confetti animation on badge earn
- Haptic feedback on iOS

### 11A.3 Animation Specifications

| Element | Animation | Duration | Easing |
|---------|-----------|----------|--------|
| GO button press | Scale down to 0.95, subtle haptic | 100ms | easeOut |
| GO button release | Scale up to 1.0, start test | 150ms | spring |
| Speed gauge needle | Smooth rotation to value | 800ms | easeOutCubic |
| Number count-up | Increment from 0 to final | 600ms | easeOut |
| Result card appear | Fade in + slide up | 300ms | easeOut |
| Confetti burst | Particle explosion | 2000ms | physics-based |
| Badge popup | Scale from 0 + bounce | 400ms | spring(0.6) |
| Pin drop on map | Fall from top + bounce | 500ms | bounceOut |

### 11A.4 Haptic Feedback (iOS)

| Event | Haptic Type |
|-------|-------------|
| GO button tap | .medium impact |
| Test complete | .success notification |
| Personal best | .success notification |
| Badge earned | .success notification |
| Error | .error notification |
| Pin dropped | .light impact |

### 11A.5 Sound Design (Optional, Off by Default)

Consider subtle, optional sound effects:
- Test start: Soft "whoosh"
- Test complete: Satisfying "ding"
- Personal best: Celebratory chime
- Badge earned: Achievement sound

Users can enable in settings. Keep sounds short (<1 second) and pleasant.

---

## 12. API Specification

### 12.1 Create User

```
POST /api/users

Request:
{
  "username": "SwiftPanda742"
}

Response:
{
  "id": "uuid-v4",
  "username": "SwiftPanda742",
  "createdAt": "2024-01-15T10:30:00Z"
}
```

### 12.2 Submit Test Result

```
POST /api/results

Request:
{
  "userId": "uuid-v4",
  "downloadMbps": 94.5,
  "uploadMbps": 12.3,
  "latencyMs": 18.2,
  "jitterMs": 2.1,
  "connectionType": "wifi",
  "networkName": "Marriott_Guest",
  "networkGeneration": "WiFi 5",
  "latitude": 37.7749,
  "longitude": -122.4194,
  "venueName": "San Francisco Marriott Marquis",
  "venueCategory": "Hotel",
  "city": "San Francisco",
  "country": "United States",
  "targetLatencies": {
    "cloudflare": 12.4,
    "geforcenow": 38.7
  },
  "deviceModel": "iPhone 15 Pro",
  "osVersion": "iOS 17.2",
  "appVersion": "1.0.0",
  "serverLocation": "SJC"
}

Response:
{
  "id": "uuid-v4",
  "success": true
}
```

### 12.3 Get Map Clusters

```
GET /api/map/clusters?north=38&south=37&east=-122&west=-123&zoom=10

Response:
{
  "clusters": [
    {
      "gridCell": "37.77:-122.42",
      "testCount": 142,
      "avgDownload": 67.3,
      "avgUpload": 15.2,
      "avgLatency": 22.4
    }
  ]
}
```

### 12.4 Get Map Results (High Zoom)

```
GET /api/map/results?north=37.78&south=37.77&east=-122.41&west=-122.42

Response:
{
  "results": [
    {
      "id": "uuid-v4",
      "latitude": 37.7749,
      "longitude": -122.4194,
      "downloadMbps": 94.5,
      "uploadMbps": 12.3,
      "latencyMs": 18.2,
      "networkName": "Marriott_Guest",
      "networkGeneration": "WiFi 5",
      "venueName": "San Francisco Marriott Marquis",
      "createdAt": "2024-01-15T10:30:00Z"
    }
  ]
}
```

### 12.5 Search Results

```
GET /api/search?q=marriott&networkType=wifi&limit=50

Response:
{
  "results": [
    { ... }
  ]
}
```

### 12.6 Get Test Targets

```
GET /api/targets

Response:
{
  "version": "2024.1",
  "targets": [
    {
      "id": "geforcenow",
      "name": "GeForce NOW",
      "category": "Cloud Gaming",
      "description": "NVIDIA cloud gaming service",
      "endpoints": ["us-west.geforcenow.com", "us-east.geforcenow.com"],
      "port": 443,
      "thresholds": {"excellent": 20, "good": 40, "fair": 80},
      "iconUrl": null
    }
  ]
}
```

### 12.7 Get User Stats

```
GET /api/users/{userId}/stats

Response:
{
  "userId": "uuid-v4",
  "username": "SwiftPanda742",
  "totalTests": 47,
  "uniqueVenues": 23,
  "uniqueCities": 5,
  "currentStreak": 5,
  "longestStreak": 12,
  "firstFinderCount": 3,
  "personalBests": {
    "downloadMbps": 487.2,
    "uploadMbps": 94.1,
    "latencyMs": 8.3
  },
  "recentBadges": [
    {"type": "streak", "value": 5, "earnedAt": "2024-01-15T10:30:00Z"},
    {"type": "firstFinder", "venue": "Blue Bottle Coffee", "earnedAt": "2024-01-14T09:15:00Z"}
  ]
}
```

### 12.8 Get Venue Comparison

```
GET /api/venues/{venueKey}/stats

Response:
{
  "venueName": "San Francisco Marriott Marquis",
  "city": "San Francisco",
  "testCount": 142,
  "avgDownload": 67.3,
  "avgUpload": 15.2,
  "avgLatency": 22.4,
  "firstTester": {
    "username": "CosmicFalcon88",
    "testedAt": "2023-11-20T14:30:00Z"
  },
  "percentiles": {
    "download": {"p25": 42.1, "p50": 67.3, "p75": 89.2},
    "upload": {"p25": 8.4, "p50": 15.2, "p75": 24.8},
    "latency": {"p25": 18.1, "p50": 22.4, "p75": 31.2}
  }
}
```

### 12.9 Submit Test Result (Updated with Gamification Response)

```
POST /api/results

Request:
{
  "userId": "uuid-v4",
  "downloadMbps": 94.5,
  ... (same as before)
}

Response:
{
  "id": "uuid-v4",
  "success": true,
  "achievements": [
    {"type": "personalBest", "metric": "download", "value": 94.5},
    {"type": "streak", "days": 5},
    {"type": "milestone", "tests": 50}
  ],
  "venueComparison": {
    "percentile": 73,
    "message": "Faster than 73% of tests here!"
  },
  "isFirstAtVenue": false
}
```

---

## 13. Cost Projections

### 13.1 Per-Test Cost Breakdown

| Component | Cost per Test |
|-----------|---------------|
| Cloudflare Workers (compute) | ~$0.000004 |
| Cloudflare D1 (database) | ~$0.000003 |
| Speed test bandwidth | $0 (no egress fees) |
| Mapbox geocoding (with caching) | ~$0.0002 |
| DiceBear avatars | $0 |
| **Total** | **~$0.0002** |

### 13.2 Monthly Costs by Scale

| Scale | Tests/Month | Monthly Cost |
|-------|-------------|--------------|
| Startup | 10,000 | ~$0 (free tiers) |
| Growing | 100,000 | ~$0 (free tiers) |
| Scaling | 500,000 | ~$50-100 |
| Large | 2,000,000 | ~$200-400 |
| Enterprise | 10,000,000 | ~$1,000-2,000 |

### 13.3 Cost Optimization Levers

1. **Venue caching**: Reduces Mapbox calls by 60-80%
2. **Device geocoding first**: Free; Mapbox only as fallback
3. **Location grid pre-aggregation**: Reduces read queries for map
4. **Target list caching**: Hourly refresh, not per-request

### 13.4 Cloudflare D1 Limits

| Resource | Free Tier | Paid Tier | Concern Threshold |
|----------|-----------|-----------|-------------------|
| Storage | 500MB | 10GB | 8GB |
| Writes | 100K/day | 50B/month | 1M/day |
| Reads | 5M/day | 50B/month | Unlikely to hit |
| Database size | 500MB | 10GB per database | 10GB (requires sharding) |

### 13.5 Scaling Beyond D1

If you exceed 10GB per database or need >500 writes/second:

1. **Shard by region**: Create `d1-na`, `d1-eu`, `d1-apac` databases
2. **Export to analytics**: Daily export to BigQuery for historical analysis
3. **Consider alternatives**: PlanetScale, Neon, or Supabase for larger scale

---

## 14. Development Phases

### Phase 1: MVP (8-10 weeks)

**Week 1-2: Infrastructure**
- [ ] Set up Cloudflare account, Workers, D1
- [ ] Deploy speed test endpoints (download, upload, ping)
- [ ] Deploy API endpoints (users, results, stats)
- [ ] Set up Mapbox account

**Week 3-4: Flutter Core**
- [ ] Project setup with dependencies
- [ ] Speed test service implementation
- [ ] Latency test service implementation
- [ ] iOS network info plugin
- [ ] iOS geocoder plugin

**Week 5-6: Playful UI Foundation**
- [ ] Design system: colors, typography, spacing
- [ ] Animated "GO" button with satisfying press states
- [ ] Speed gauge animation (smooth, engaging)
- [ ] Result celebration animations (confetti, emoji bursts)
- [ ] Playful loading states

**Week 7-8: Core User Flow**
- [ ] Home screen with greeting and network detection
- [ ] Test screen with target selection
- [ ] Results screen with personality and comparisons
- [ ] "Drop a Pin" submission flow
- [ ] Location resolution with venue display

**Week 9-10: Map & Gamification**
- [ ] Map screen with user's pins highlighted
- [ ] Profile screen with stats and achievements
- [ ] Streak tracking and display
- [ ] Personal best detection and celebration
- [ ] First finder badge logic
- [ ] iOS TestFlight release

### Phase 2: Polish & Features (4-6 weeks)

- [ ] Target-specific latency testing UI
- [ ] Built-in target registry with icons
- [ ] Custom target input
- [ ] Dynamic target updates from API
- [ ] Venue comparison ("faster than X%")
- [ ] Search functionality
- [ ] Share results (screenshot/link)
- [ ] App Store submission

### Phase 3: Enhancements (Ongoing)

- [ ] Home screen widget showing streak
- [ ] City/region explorer view
- [ ] Favorite venues
- [ ] Test history with filtering
- [ ] More badge types
- [ ] Seasonal themes (optional fun)

### Future Consideration: Android

The Flutter architecture supports Android expansion. If pursued:
- Implement Android network info plugin (Kotlin)
- Implement Android geocoder plugin (Kotlin)
- Test and adapt UI for Android conventions
- Estimated additional effort: 4-6 weeks

---

## Appendix A: Error Handling

### A.1 Network Errors

| Error | User Message | Action |
|-------|--------------|--------|
| No connectivity | "No internet connection" | Show retry button |
| Speed test timeout | "Test timed out" | Retry with smaller payload |
| Target unreachable | "Could not reach [service]" | Skip target, continue test |
| Location unavailable | "Location unavailable" | Allow submission without venue |

### A.2 Graceful Degradation

1. **No location permission**: Submit with coordinates only (no venue name)
2. **Device geocoding fails**: Fall back to Mapbox
3. **Mapbox fails**: Submit with coordinates only
4. **Target test fails**: Submit result without that target's latency
5. **Submission fails**: Queue locally, retry on next app open

---

## Appendix B: Privacy Considerations

### B.1 Data Collected

- GPS coordinates (required for map feature)
- Network name (SSID may be personal; offer toggle to exclude)
- Device model and OS (for debugging, can anonymize)
- No personal identifiers beyond auto-generated username

### B.2 Privacy Controls

- Option to hide SSID from public results
- Option to use approximate location (city-level only)
- Delete account removes all associated test results

### B.3 Compliance

- Privacy policy required for App Store
- GDPR: Allow data export and deletion
- CCPA: Disclosure of data collection

---

## Appendix C: Testing Checklist

### C.1 Speed Test Accuracy

- [ ] Results within 10% of Speedtest.net on same network
- [ ] Consistent results across multiple runs
- [ ] Adapts to slow connections (doesn't timeout)
- [ ] Adapts to fast connections (uses larger payloads)

### C.2 Network Detection

- [ ] Correctly identifies WiFi vs cellular
- [ ] Retrieves SSID on WiFi (with permission)
- [ ] Retrieves carrier name on cellular
- [ ] Detects network generation (5G, WiFi 6, etc.)

### C.3 Location

- [ ] Resolves to venue name at known POIs
- [ ] Falls back gracefully when POI not found
- [ ] Caches results to reduce API calls
- [ ] Works offline with cached data

### C.4 Target Latency

- [ ] TCP timing within 5ms of actual ping
- [ ] Correctly identifies best regional endpoint
- [ ] Handles unreachable targets gracefully
- [ ] Custom targets validate before saving

### C.5 Gamification

- [ ] Streak increments correctly on consecutive days
- [ ] Streak resets after missed day
- [ ] Personal bests detected and celebrated
- [ ] First finder badge awarded correctly
- [ ] Milestone badges trigger at correct counts
- [ ] Stats update after each test

### C.6 UX & Delight

- [ ] Animations run at 60fps on target devices
- [ ] Haptic feedback fires correctly
- [ ] Copy is playful and varied (not repetitive)
- [ ] Celebration screens feel rewarding
- [ ] App feels responsive (no perceived lag)
- [ ] Dark mode looks polished
