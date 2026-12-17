FROM node:24.19.0-bookworm-slim
WORKDIR /app
RUN mkdir -p /data && chown node:node /data
COPY --chown=node:node main.mjs planet.mjs ./
USER node
ENV HOST=0.0.0.0 PORT=8791 GALAXY_DB=/data/galaxy.sqlite
EXPOSE 8791
HEALTHCHECK --interval=30s --timeout=5s CMD node -e "fetch('http://127.0.0.1:8791/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node","main.mjs"]
