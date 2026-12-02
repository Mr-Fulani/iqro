# syntax=docker/dockerfile:1.7
FROM node:22.23.2-alpine3.24 AS base

WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1

FROM base AS dependencies
COPY package*.json ./
RUN --mount=type=cache,target=/root/.npm \
    npm ci --no-audit --no-fund

FROM dependencies AS development
COPY . .
ENV NODE_ENV=development
EXPOSE 3000
CMD ["npm", "run", "dev", "--", "--hostname", "0.0.0.0", "--port", "3000"]

FROM base AS builder
ARG BACKEND_INTERNAL_URL=http://backend:8000
# Error reporting (Sentry, EU region). NEXT_PUBLIC_* values are inlined at build
# time; an empty DSN builds the site without any Sentry code on the page.
ARG NEXT_PUBLIC_SENTRY_DSN=
ARG NEXT_PUBLIC_SENTRY_ENVIRONMENT=production
ARG NEXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE=0
ARG NEXT_PUBLIC_APP_VERSION=
# Visit statistics (GA4, Yandex Metrica) after cookie consent; empty IDs build the
# site without the banner and without any counter (docs/analytics.md).
ARG NEXT_PUBLIC_GA_MEASUREMENT_ID=
ARG NEXT_PUBLIC_YANDEX_METRIKA_ID=
# The app's Google Play page; empty builds the site without the Google Play badge
# (docs/google-play-badge.md).
ARG NEXT_PUBLIC_ANDROID_PLAY_STORE_URL=
# The app's App Store page; empty builds the site without the App Store badge and
# without Safari's app banner (docs/app-store-badge.md).
ARG NEXT_PUBLIC_IOS_APP_STORE_URL=
ENV NODE_ENV=production \
    BACKEND_INTERNAL_URL=${BACKEND_INTERNAL_URL} \
    NEXT_PUBLIC_SENTRY_DSN=${NEXT_PUBLIC_SENTRY_DSN} \
    NEXT_PUBLIC_SENTRY_ENVIRONMENT=${NEXT_PUBLIC_SENTRY_ENVIRONMENT} \
    NEXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE=${NEXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE} \
    NEXT_PUBLIC_APP_VERSION=${NEXT_PUBLIC_APP_VERSION} \
    NEXT_PUBLIC_GA_MEASUREMENT_ID=${NEXT_PUBLIC_GA_MEASUREMENT_ID} \
    NEXT_PUBLIC_YANDEX_METRIKA_ID=${NEXT_PUBLIC_YANDEX_METRIKA_ID} \
    NEXT_PUBLIC_ANDROID_PLAY_STORE_URL=${NEXT_PUBLIC_ANDROID_PLAY_STORE_URL} \
    NEXT_PUBLIC_IOS_APP_STORE_URL=${NEXT_PUBLIC_IOS_APP_STORE_URL}
COPY --from=dependencies /app/node_modules ./node_modules
COPY . .
RUN mkdir -p public && npm run build

FROM alpine:3.24.1 AS runner
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    HOSTNAME=0.0.0.0 \
    PORT=3000

RUN apk upgrade --no-cache busybox busybox-binsh \
    && apk add --no-cache libstdc++ 'libcrypto3>=3.5.10-r0' 'zlib>=1.3.2-r1' \
        'musl>=1.2.6-r3' 'musl-utils>=1.2.6-r3' \
    && addgroup --system --gid 1001 nodejs \
    && adduser --system --uid 1001 --ingroup nodejs nextjs

COPY --from=base /usr/local/bin/node /usr/local/bin/node
COPY --from=builder --chown=nextjs:nodejs /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

USER nextjs
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://127.0.0.1:3000/ || exit 1
CMD ["node", "server.js"]
