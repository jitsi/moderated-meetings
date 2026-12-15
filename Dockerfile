FROM debian:trixie AS builder-java

RUN apt-get update \
    && apt-get install --no-install-recommends -y maven openjdk-21-jdk-headless \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/moderated-meetings
COPY pom.xml ./
RUN mvn -B -q dependency:go-offline
COPY src/main/java src/main/java
COPY src/main/resources src/main/resources
COPY src/test src/test
RUN mvn -B package

# webpack 4 does not run on Node 17 or later (OpenSSL 3 has no md4).
FROM node:16 AS builder-web

WORKDIR /opt/moderated-meetings
COPY package.json package-lock.json webpack.config.js ./
RUN npm ci
COPY src/main/js src/main/js
COPY src/main/scss src/main/scss
COPY public public
RUN npm run build

FROM debian:trixie-slim

# pre-run.sh (from the deployment) can use curl, wget, openssl and jq.
RUN apt-get update \
    && apt-get install --no-install-recommends -y \
        openjdk-21-jre-headless ca-certificates curl wget openssl jq \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /apps
COPY --from=builder-java /opt/moderated-meetings/target/*.jar ./moderated-meetings.jar
COPY --from=builder-web /opt/moderated-meetings/public ./public

COPY run.sh /
CMD ["/run.sh"]
