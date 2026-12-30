FROM node:22-alpine AS build
WORKDIR /app
COPY src/ticketflow-web/package.json ./
RUN npm install --no-audit --no-fund
COPY src/ticketflow-web/ ./
RUN npm run build

FROM nginx:1.27-alpine AS runtime
COPY src/ticketflow-web/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/ticketflow-web/browser /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1/index.html >/dev/null || exit 1
