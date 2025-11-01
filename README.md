# API Gateway with Nginx

A simple API gateway implementation using Nginx (OpenResty) for learning API gateway patterns and building microservice systems.

## Features

1. **Request Routing**: Routes requests to different microservices based on URL paths
   - `/auth/*` → Authentication Service (port 8080)
   - `/ai/*` → AI Agent Service (port 8081)

2. **JWT Cookie Verification**: Automatically verifies JWT tokens from cookies and extracts user information
   - Validates JWT signatures using a private key
   - Extracts user ID and other claims from the JWT payload
   - Adds user information as headers (`X-User-ID`, `X-User-Email`, `X-User-Role`) for upstream services

## Architecture

```
Client Request
     ↓
API Gateway (Nginx on port 80)
     ├─→ /auth/* → Authentication Service (port 8080)
     └─→ /ai/*   → AI Agent Service (port 8081) [with JWT verification]
```

## Prerequisites

- Docker
- Docker Compose

## Setup

1. **Create the private key** (if not already exists):
   ```bash
   cp keys/private.key.example keys/private.key
   ```

   **Important**: In production, replace this with a strong secret key!

2. **Build and start the services**:
   ```bash
   docker-compose up --build
   ```

3. **Verify the gateway is running**:
   ```bash
   curl http://localhost/health
   # Should return: healthy
   ```

## Testing

### Test Authentication Service (No JWT Required)

```bash
curl http://localhost/auth/
# Returns: Authentication Service Response
```

### Test AI Agent Service (JWT Required)

1. **Without JWT token** (will fail):
   ```bash
   curl http://localhost/ai/
   # Returns: {"error":"No JWT token provided"}
   ```

2. **With valid JWT token**:

   First, generate a JWT token using the same secret key. You can use [jwt.io](https://jwt.io) or create one programmatically.

   Example payload:
   ```json
   {
     "user_id": "12345",
     "email": "user@example.com",
     "role": "admin",
     "exp": 1735689600
   }
   ```

   Then test with the token:
   ```bash
   curl -H "Cookie: jwt_token=YOUR_JWT_TOKEN_HERE" http://localhost/ai/
   ```

### Generate Test JWT Token (using Python)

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
    'exp': int(time.time()) + 3600  # Expires in 1 hour
}

# Generate token
token = jwt.encode(payload, secret, algorithm='HS256')
print(f"JWT Token: {token}")
```

## Project Structure

```
.
├── Dockerfile              # OpenResty Docker image with lua-resty-jwt
├── docker-compose.yml      # Docker Compose configuration
├── nginx/
│   ├── nginx.conf         # Nginx configuration with routing rules
│   └── jwt_verify.lua     # Lua script for JWT verification
├── keys/
│   ├── private.key        # Secret key for JWT (DO NOT COMMIT)
│   └── private.key.example # Example key template
└── README.md
```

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
