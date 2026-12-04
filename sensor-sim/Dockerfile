FROM node:22-alpine

WORKDIR /app
COPY baselines.json server.mjs ./

ENV HOST=0.0.0.0 \
    PORT=8080 \
    TICK_MS=4000

EXPOSE 8080
USER node

HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- "http://127.0.0.1:${PORT}/health" || exit 1

CMD ["node", "server.mjs"]
