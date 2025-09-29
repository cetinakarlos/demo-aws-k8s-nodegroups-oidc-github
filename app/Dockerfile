FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci --omit=dev

FROM node:20-alpine
ENV NODE_ENV=production
WORKDIR /app
# Usuario no-root compatible con tu chart
RUN addgroup -S app && adduser -S -G app app && \
    mkdir -p /app && chown -R app:app /app
USER app
COPY --from=deps /app/node_modules /app/node_modules
COPY server.js /app/server.js
EXPOSE 80
CMD ["node", "server.js"]
