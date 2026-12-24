# Single-container production Dockerfile for Render (Nginx + Flutter Web + Node/Prisma API)

FROM node:22-alpine AS api-builder
WORKDIR /app

COPY backend/package.json backend/package-lock.json ./
RUN npm ci

COPY backend/prisma ./prisma
RUN npx prisma generate

COPY backend/tsconfig.json ./
COPY backend/src ./src
RUN npm run build

FROM debian:bookworm-slim AS web-builder

ARG FLUTTER_VERSION=3.47.0
ARG APP_ENV=production
ARG API_BASE_URL=/api/v1

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
  && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter \
  && useradd -m -s /bin/bash flutter \
  && mkdir -p /src \
  && chown -R flutter:flutter /opt/flutter /src

USER flutter
ENV TAR_OPTIONS="--no-same-owner"
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

RUN git config --global --add safe.directory /opt/flutter \
  && flutter --suppress-analytics config --no-analytics --enable-web \
  && flutter precache --web --no-android --no-ios --no-linux --no-macos --no-windows --no-fuchsia

WORKDIR /src
COPY --chown=flutter:flutter frontend/pubspec.yaml frontend/pubspec.lock ./
RUN flutter pub get

COPY --chown=flutter:flutter frontend/ .
RUN flutter build web --release \
  --dart-define=APP_ENV=${APP_ENV} \
  --dart-define=API_BASE_URL=${API_BASE_URL}

FROM node:22-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV PORT=10000

RUN apk add --no-cache nginx \
  && mkdir -p /app/uploads /usr/share/nginx/html /run/nginx

COPY backend/package.json backend/package-lock.json ./
COPY --from=api-builder /app/node_modules ./node_modules
COPY --from=api-builder /app/prisma ./prisma
COPY --from=api-builder /app/dist ./dist

COPY --from=web-builder /src/build/web /usr/share/nginx/html
COPY infra/nginx/nikkoo.single.conf.template /etc/nginx/nikkoo.single.conf.template
COPY infra/docker-entrypoint.single.sh /entrypoint.sh

RUN sed -i 's/\r$//' /entrypoint.sh /etc/nginx/nikkoo.single.conf.template \
  && chmod +x /entrypoint.sh

EXPOSE 10000

CMD ["/entrypoint.sh"]
