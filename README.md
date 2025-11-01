# API Gateway with Nginx

A lightweight, production-ready API Gateway built with **Nginx (OpenResty)** that provides JWT-based authentication, request routing, and security for microservice architectures.

## 🎯 What This Repository Does

This API Gateway acts as a **single entry point** for all client requests, sitting between clients and your backend microservices. It handles:

- **Authentication & Authorization**: Validates JWT tokens from cookies before allowing access to protected services
- **Request Routing**: Intelligently routes requests to the appropriate microservice based on URL paths
- **Security**: Extracts and forwards user context (user ID, email, role) to downstream services via HTTP headers
- **Service Abstraction**: Hides the complexity of multiple backend services behind a unified API

### Use Cases

- **Microservices Architecture**: Centralize authentication and routing logic instead of implementing it in each service
- **Mobile/Web Apps**: Secure API access with JWT tokens stored in HTTP-only cookies
- **Multi-tenant Applications**: Route requests based on user roles and permissions
- **Learning**: Understand API gateway patterns and Nginx/Lua scripting

## ✨ Features

### 1. **Intelligent Request Routing**
Routes incoming requests to different microservices based on URL paths:
   - `/auth/*` → Authentication Service (port 8080) - No JWT required
   - `/ai/*` → AI Agent Service (port 8081) - JWT required
   - `/health` → Gateway health check endpoint

### 2. **JWT Cookie Authentication**
Automatically verifies JWT tokens from cookies and extracts user information:
   - ✅ Validates JWT signatures using HMAC-SHA256 (HS256)
   - ✅ Checks token expiration (`exp` claim)
   - ✅ Extracts user claims (user_id, email, role)
   - ✅ Forwards user context as HTTP headers to upstream services:
     - `X-User-ID`: User identifier
     - `X-User-Email`: User email address
     - `X-User-Role`: User role/permissions

### 3. **Lua-Based Middleware**
Uses OpenResty's Lua scripting for high-performance JWT verification without external dependencies

## 🏗️ Architecture

```
┌─────────────┐
│   Client    │ (Browser/Mobile App)
│  (Cookies)  │
└──────┬──────┘
       │ HTTP Request with jwt_token cookie
       ↓
┌──────────────────────────────────────────┐
│     API Gateway (Nginx - Port 80)        │
│  ┌────────────────────────────────────┐  │
│  │  1. Route Analysis                 │  │
│  │  2. JWT Verification (Lua)         │  │
│  │  3. User Context Extraction        │  │
│  │  4. Header Injection               │  │
│  └────────────────────────────────────┘  │
└───────┬──────────────────────┬───────────┘
        │                      │
        │ /auth/*              │ /ai/* + Headers
        │ (No JWT)             │ (X-User-ID, X-User-Email, X-User-Role)
        ↓                      ↓
┌───────────────┐      ┌──────────────────┐
│ Auth Service  │      │  AI Agent Service│
│  (Port 8080)  │      │   (Port 8081)    │
└───────────────┘      └──────────────────┘
```

### Request Flow

1. **Client** sends HTTP request with JWT token in cookie (`jwt_token`)
2. **API Gateway** receives request and determines route:
   - For `/auth/*`: Forwards directly (no authentication needed)
   - For `/ai/*`: Runs JWT verification middleware
3. **JWT Verification** (Lua script):
   - Extracts JWT from cookie
   - Validates signature using shared secret
   - Checks expiration
   - Extracts user claims
4. **Header Injection**: Adds user context headers for upstream service
5. **Upstream Service** receives request with user information in headers

## 📋 Prerequisites

- **Docker** (20.10+)
- **Docker Compose** (v2.0+)
- **Python 3.7+** (optional, for JWT token generation)
- **PyJWT library** (optional): `pip install pyjwt`

## 🚀 Quick Start

### 1. Clone and Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd api_gateway

# Create the private key for JWT signing
cp keys/private.key.example keys/private.key
```

> ⚠️ **Important**: In production, replace `keys/private.key` with a strong, randomly generated secret!

### 2. Start the Gateway

```bash
# Build and start all services
docker-compose up --build

# Or run in detached mode
docker-compose up --build -d
```

This will start:
- **API Gateway** on `http://localhost:80`
- **Auth Service** (mock) on port 8080
- **AI Agent Service** (mock) on port 8081

### 3. Verify Installation

```bash
# Check gateway health
curl http://localhost/health
# Expected output: healthy
```

## 🧪 Testing the Gateway

### Test 1: Public Endpoint (No Authentication)

The `/auth/*` route doesn't require JWT authentication:

```bash
curl http://localhost/auth/
```

**Expected Response:**
```
Authentication Service Response
```

### Test 2: Protected Endpoint Without JWT (Should Fail)

The `/ai/*` route requires JWT authentication:

```bash
curl http://localhost/ai/
```

**Expected Response:**
```json
{"error":"No JWT token provided"}
```

### Test 3: Protected Endpoint With Valid JWT

#### Option A: Use the Provided Python Script (Easiest)

```bash
# Generate a JWT token
python3 generate_jwt.py

# Copy the curl command from the output and run it
# Example:
curl -H "Cookie: jwt_token=<generated-token>" http://localhost/ai/
```

**Custom Token Generation:**
```bash
# Generate token with custom user data
python3 generate_jwt.py --user-id 99999 --email admin@company.com --role superadmin --expires-in 7200
```

#### Option B: Generate JWT Manually (Python)

```python
import jwt
import time

# Read the secret key
with open('keys/private.key', 'r') as f:
    secret = f.read().strip()

# Create payload
payload = {
    'user_id': '12345',
    'email': 'user@example.com',
    'role': 'admin',
    'iat': int(time.time()),           # Issued at
    'exp': int(time.time()) + 3600     # Expires in 1 hour
}

# Generate token
token = jwt.encode(payload, secret, algorithm='HS256')
print(f"JWT Token: {token}")
```

#### Option C: Use jwt.io

1. Go to [jwt.io](https://jwt.io)
2. Select algorithm: **HS256**
3. Set payload:
   ```json
   {
     "user_id": "12345",
     "email": "user@example.com",
     "role": "admin",
     "exp": 1735689600
   }
   ```
4. Set secret to the content of `keys/private.key`
5. Copy the generated token

**Test with the token:**
```bash
curl -H "Cookie: jwt_token=<YOUR_JWT_TOKEN>" http://localhost/ai/
```

**Expected Response:**
```
AI Agent Service Response
```

### Test 4: Verify User Headers Are Forwarded

To see that the gateway extracts and forwards user information, you can check the upstream service logs:

```bash
# View AI Agent Service logs
docker-compose logs ai-agent-service

# You should see the request with X-User-ID, X-User-Email, X-User-Role headers
```

## 📁 Project Structure

```
api_gateway/
├── Dockerfile                    # OpenResty image with lua-resty-jwt library
├── docker-compose.yml            # Multi-container setup (gateway + mock services)
├── generate_jwt.py               # Helper script to generate test JWT tokens
│
├── nginx/
│   ├── nginx.conf               # Main Nginx configuration
│   │                            # - Defines upstream services
│   │                            # - Configures routing rules
│   │                            # - Applies JWT middleware to protected routes
│   │
│   └── jwt_verify.lua           # JWT verification middleware (Lua)
│                                # - Extracts JWT from cookies
│                                # - Validates signature and expiration
│                                # - Injects user headers
│
├── keys/
│   ├── private.key              # JWT signing secret (gitignored)
│   └── private.key.example      # Template for private key
│
└── README.md                     # This file
```

### Key Files Explained

| File | Purpose |
|------|---------|
| `Dockerfile` | Builds OpenResty (Nginx + Lua) with JWT verification library |
| `docker-compose.yml` | Orchestrates API Gateway + 2 mock backend services |
| `nginx/nginx.conf` | Defines routing rules and applies JWT middleware |
| `nginx/jwt_verify.lua` | Lua script that validates JWT and extracts user claims |
| `generate_jwt.py` | CLI tool to generate test JWT tokens |
| `keys/private.key` | Shared secret for JWT signing/verification (keep secure!) |

## Configuration

### Nginx Configuration (`nginx/nginx.conf`)

- Defines upstream services (auth_service, ai_agent_service)
- Routes requests based on URL paths
- Applies JWT verification middleware to `/ai/*` endpoints

### JWT Verification (`nginx/jwt_verify.lua`)

- Reads JWT token from `jwt_token` cookie
- Verifies token signature using the private key
- Extracts claims and adds them as headers:
  - `X-User-ID`: User identifier
  - `X-User-Email`: User email (if present)
  - `X-User-Role`: User role (if present)

## Security Notes

- **Private Key**: The `keys/private.key` file contains the secret used for JWT verification. Keep this secure!
- **HTTPS**: In production, always use HTTPS to protect tokens in transit
- **Key Rotation**: Implement regular key rotation for enhanced security
- **Secrets Management**: Use proper secrets management (e.g., Docker secrets, Kubernetes secrets) instead of files

## Troubleshooting

### View Nginx Logs

```bash
# Access logs
docker-compose logs -f api-gateway

# Error logs (inside container)
docker exec -it api_gateway tail -f /var/log/nginx/error.log
```

### JWT Verification Fails

- Ensure the token uses the same secret as in `keys/private.key`
- Check that the token hasn't expired (`exp` claim)
- Verify the algorithm is HS256
- Check nginx error logs for detailed error messages

## Next Steps

- Replace mock services with actual microservices
- Implement rate limiting
- Add request/response logging
- Set up SSL/TLS certificates
- Implement additional security headers
- Add request caching
