FROM openresty/openresty:alpine

# Install dependencies
RUN apk add --no-cache git && \
    # Install lua-resty-jwt
    /usr/local/openresty/luajit/bin/luarocks install lua-resty-jwt && \
    # Clean up
    apk del git && \
    rm -rf /var/cache/apk/*

# Create directories for Lua scripts and keys
RUN mkdir -p /etc/nginx/lua /etc/nginx/keys

# Copy nginx configuration
COPY nginx/nginx.conf /etc/nginx/nginx.conf

# Copy Lua scripts
COPY nginx/jwt_verify.lua /etc/nginx/lua/jwt_verify.lua

# Copy private key (in production, use secrets management)
COPY keys/private.key /etc/nginx/keys/private.key

# Expose port 80
EXPOSE 80

# Start nginx
CMD ["/usr/local/openresty/bin/openresty", "-g", "daemon off;"]
