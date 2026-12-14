FROM maven:3.9-amazoncorretto-17-al2023 AS builder-java

WORKDIR /opt/moderated-meetings
COPY . .
RUN mvn package

FROM node:16 AS builder-web

WORKDIR /opt/moderated-meetings
COPY . .
RUN npm install && npm run build

FROM public.ecr.aws/amazoncorretto/amazoncorretto:17-al2023

# pre-run.sh (from the deployment) uses wget and openssl, run.sh uses bash.
RUN dnf install -y wget openssl jq && dnf clean all

WORKDIR /apps
COPY --from=builder-java /opt/moderated-meetings/target/*.jar ./moderated-meetings.jar
COPY --from=builder-web /opt/moderated-meetings/public ./public

COPY run.sh /
CMD ["/run.sh"]
