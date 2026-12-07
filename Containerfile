FROM docker.io/sbtscala/scala-sbt:eclipse-temurin-focal-11.0.22_7_1.9.9_3.4.0 AS builder

WORKDIR /hocon-playground

# Resolve dependencies first so source-only edits reuse the cached sbt layer
COPY build.sbt ./
COPY project/ ./project/
RUN sbt update

COPY app/ ./app/
COPY conf/ ./conf/
COPY public/ ./public/
RUN sbt stage \
    && chmod -R u=rwX,go=rX /hocon-playground/target/universal/stage \
    && chmod 0755 /hocon-playground/target/universal/stage/bin/hocon-playground

FROM docker.io/library/eclipse-temurin:11-jre-jammy

RUN groupadd --gid 10001 appuser \
    && useradd --no-create-home --uid 10001 --gid 10001 --shell /usr/sbin/nologin appuser

WORKDIR /app

COPY --from=builder --chown=root:root /hocon-playground/target/universal/stage /app

USER 10001:10001

EXPOSE 9000

# Play's sbt-native-packager launcher reads JAVA_OPTS from the environment and accepts
# JVM flags (-D*, -J*) as command arguments. Disable pidfile creation for container runs.
ENTRYPOINT ["/app/bin/hocon-playground", "-Dpidfile.path=/dev/null"]
CMD ["-Dconfig.resource=application.conf"]
