# ===============================
# Stage 1: Builder
# ===============================

# Use a lightweight Node.js 22 LTS Alpine image as the build environment
FROM node:22-alpine AS builder

WORKDIR /usr/src/app

# Upgrade all Alpine packages to patch known OS-level CVEs before installing anything
RUN apk upgrade --no-cache

COPY package*.json ./
RUN npm ci --ignore-scripts

COPY . .
RUN npm prune --production

# ===============================
# Stage 2: Production Image
# ===============================

FROM node:22-alpine AS production

WORKDIR /usr/src/app

# Upgrade all Alpine packages first — fixes curl, libssl, zlib, busybox CVEs
RUN apk upgrade --no-cache

# Install Python3 + build deps in one layer, clean up build deps after pip install
RUN apk add --no-cache python3 py3-pip curl \
 && apk add --no-cache --virtual .build-deps gcc python3-dev musl-dev \
 && python3 -m venv /venv

ENV PATH="/venv/bin:$PATH"

COPY requirements.txt ./
RUN . /venv/bin/activate \
 && pip install --no-cache-dir --upgrade pip \
 && pip install --no-cache-dir -r requirements.txt \
 && apk del .build-deps

# Copy Node.js app files and dependencies from builder stage
COPY --from=builder /usr/src/app/package*.json ./
COPY --from=builder /usr/src/app/node_modules ./node_modules
COPY --from=builder /usr/src/app ./

# Create a non-root user for better container security
RUN adduser -D appuser && \
    mkdir -p /usr/src/app/uploads && \
    chown -R appuser:appuser /usr/src/app

# Switch to non-root user
USER appuser

# Expose the port the app runs on (this is for documentation only)
EXPOSE 5000

# ✅ Use curl in the healthcheck (curl is more compatible than wget in Alpine)
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -f http://localhost:5000/api/health || exit 1

# Set environment variables for production configuration
ENV NODE_ENV=production
ENV PORT=5000

# Default command to run the Node.js server
CMD ["node", "server.js"]
