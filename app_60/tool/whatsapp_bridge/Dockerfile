# Node 20 slim — Baileys (no Chromium)
FROM node:20-bookworm-slim

WORKDIR /app

RUN apt-get update \
  && apt-get install -y --no-install-recommends git ca-certificates python3 make g++ \
  && rm -rf /var/lib/apt/lists/*

COPY package.json ./
RUN npm install --omit=dev

COPY server.js ./

# Session files (ephemeral unless you mount a volume / GCS)
RUN mkdir -p /app/auth_info
ENV AUTH_DIR=/app/auth_info
ENV NODE_ENV=production

EXPOSE 8080
CMD ["npm", "start"]
