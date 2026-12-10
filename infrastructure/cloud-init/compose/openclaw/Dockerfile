FROM node:20-slim

WORKDIR /app

RUN apt-get update -qq && apt-get install -y -qq git ca-certificates >/dev/null 2>&1

COPY package.json ./
RUN npm install --omit=dev

COPY src ./src

ENV DISCORD_BOT_TOKEN=""
ENV LITELLM_BASE_URL="http://litellm:4000"
ENV LITELLM_MODEL="gpt-3.5-turbo"
ENV GIT_REPO="https://github.com/nathan-ts/agent-memory.git"
ENV GIT_SUBFOLDER="openclaw"
ENV ALLOWED_USER_IDS=""

CMD ["node", "src/index.js"]
