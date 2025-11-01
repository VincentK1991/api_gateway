local jwt = require "resty.jwt"
local cjson = require "cjson"

-- Function to read private key from file
local function read_private_key()
    local file = io.open("/etc/nginx/keys/private.key", "r")
    if not file then
        ngx.log(ngx.ERR, "Failed to open private key file")
        return nil
    end
    local content = file:read("*all")
    file:close()
    return content
end

-- Get JWT token from cookie
local cookie_name = "jwt_token"
local jwt_token = ngx.var["cookie_" .. cookie_name]

if not jwt_token then
    ngx.log(ngx.WARN, "No JWT token found in cookie")
    ngx.status = ngx.HTTP_UNAUTHORIZED
    ngx.header.content_type = "application/json"
    ngx.say(cjson.encode({error = "No JWT token provided"}))
    return ngx.exit(ngx.HTTP_UNAUTHORIZED)
end

-- Read the private key (for HMAC symmetric signing, this would be the secret)
-- Note: For RS256 (RSA), you'd typically use the public key for verification
-- For HS256 (HMAC), you use the same secret for signing and verification
local secret = read_private_key()

if not secret then
    ngx.log(ngx.ERR, "Failed to read private key")
    ngx.status = ngx.HTTP_INTERNAL_SERVER_ERROR
    ngx.header.content_type = "application/json"
    ngx.say(cjson.encode({error = "Internal server error"}))
    return ngx.exit(ngx.HTTP_INTERNAL_SERVER_ERROR)
end

-- Verify the JWT token
local jwt_obj = jwt:verify(secret, jwt_token)

if not jwt_obj.verified then
    ngx.log(ngx.WARN, "JWT verification failed: ", jwt_obj.reason)
    ngx.status = ngx.HTTP_UNAUTHORIZED
    ngx.header.content_type = "application/json"
    ngx.say(cjson.encode({error = "Invalid or expired JWT token", reason = jwt_obj.reason}))
    return ngx.exit(ngx.HTTP_UNAUTHORIZED)
end

-- Extract user ID from JWT payload
local payload = jwt_obj.payload
if not payload then
    ngx.log(ngx.ERR, "JWT payload is empty")
    ngx.status = ngx.HTTP_UNAUTHORIZED
    ngx.header.content_type = "application/json"
    ngx.say(cjson.encode({error = "Invalid JWT payload"}))
    return ngx.exit(ngx.HTTP_UNAUTHORIZED)
end

-- Extract user_id (or sub, or any other claim you need)
local user_id = payload.user_id or payload.sub or payload.id

if user_id then
    -- Set the user ID as a header for the upstream service
    ngx.req.set_header("X-User-ID", tostring(user_id))
    ngx.log(ngx.INFO, "JWT verified successfully for user: ", user_id)
else
    ngx.log(ngx.WARN, "No user identifier found in JWT payload")
    ngx.req.set_header("X-User-ID", "unknown")
end

-- Optionally, you can add other claims as headers
if payload.email then
    ngx.req.set_header("X-User-Email", payload.email)
end

if payload.role then
    ngx.req.set_header("X-User-Role", payload.role)
end
