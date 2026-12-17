
# ---- Build stage ----
FROM node:26-alpine AS build

WORKDIR /app

COPY package.json package-lock.json* ./
RUN npm ci --omit=dev && npm cache clean --force

# ---- Production stage ----
FROM node:26-alpine AS production

# Remove npm and npx from production image
RUN rm -rf /usr/local/lib/node_modules/npm \
    /usr/local/bin/npm \
    /usr/local/bin/npx

# Create non-root user and install dumb-init
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
RUN apk add --no-cache dumb-init=1.2.5-r4

WORKDIR /app

# Copy application dependencies and source
COPY --from=build /app/node_modules ./node_modules
COPY src/ ./src/

# Set permissions and run as non-root
RUN chown -R appuser:appgroup /app

USER appuser

EXPOSE 5000

ENTRYPOINT ["dumb-init", "--"]
CMD ["node", "src/index.js"]
