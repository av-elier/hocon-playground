FROM docker.io/sbtscala/scala-sbt:eclipse-temurin-focal-11.0.22_7_1.9.9_3.4.0 AS builder

WORKDIR /hocon-playground

# Resolve dependencies first so source-only edits reuse the cached sbt layer
COPY build.sbt ./
COPY project/ ./project/
RUN sbt update

COPY app/ ./app/
COPY conf/ ./conf/
COPY public/ ./public/
RUN sbt stage && chmod 0755 /hocon-playground/target/universal/stage/bin/hocon-playground

FROM docker.io/library/eclipse-temurin:11-jre-jammy

ARG APP_USER=appuser
ARG APP_UID=10001

RUN groupadd --gid "${APP_UID}" "${APP_USER}" \
    && useradd --uid "${APP_UID}" --gid "${APP_UID}" --no-create-home --shell /usr/sbin/nologin "${APP_USER}"

WORKDIR /app

COPY --from=builder /hocon-playground/target/universal/stage /app

USER ${APP_UID}:${APP_UID}

EXPOSE 9000

# Play's sbt-native-packager launcher reads JAVA_OPTS from the environment and accepts
# JVM flags (-D*, -J*) as command arguments. Disable pidfile creation for container runs.
ENTRYPOINT ["/app/bin/hocon-playground", "-Dpidfile.path=/dev/null"]
CMD ["-Dconfig.resource=application.conf"]
