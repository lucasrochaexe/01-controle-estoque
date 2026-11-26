FROM node:20-alpine

WORKDIR /app

COPY package*.json ./
RUN npm install --omit=dev

COPY server.js config.json ./
COPY public ./public

EXPOSE 3000

CMD ["npm", "start"]
