# ---- deps: install all dependencies (including dev) ----
FROM node:22-alpine AS deps
# python3/make/g++ in case bcrypt needs to build its native module
RUN apk add --no-cache python3 make g++
WORKDIR /app
COPY package*.json ./
RUN npm ci

# ---- dev: hot reload (used by compose.dev.yml, source is mounted into /app) ----
FROM deps AS dev
ENV NODE_ENV=development
EXPOSE 3001
CMD ["npm", "run", "start:dev"]

# ---- build: compile TypeScript, then drop devDependencies ----
FROM deps AS build
COPY . .
RUN npm run build && npm prune --omit=dev

# ---- prod: runtime image (default stage) ----
FROM node:22-alpine AS prod
WORKDIR /app
ENV NODE_ENV=production
COPY --from=build --chown=node:node /app/package*.json ./
COPY --from=build --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
USER node
EXPOSE 3001
CMD ["node", "dist/main.js"]
