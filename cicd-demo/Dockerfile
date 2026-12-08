FROM node:24-alpine@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54
WORKDIR /app
ENV NODE_ENV=production HOST=0.0.0.0 PORT=8080
COPY --chown=node:node package.json package-lock.json ./
COPY --chown=node:node src/ ./src/
USER node
EXPOSE 8080
HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=5 CMD node -e "fetch('http://127.0.0.1:8080/health').then(async r=>{const d=await r.json();if(!r.ok||d.status!=='ok'||d.version!==process.env.APP_VERSION)process.exit(1)}).catch(()=>process.exit(1))"
CMD ["node", "src/server.mjs"]
