# ---------- Stage 1: build the JAR ----------
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build

# Copy only pom.xml first so dependency downloads are cached
# until the pom actually changes
COPY pom.xml .

# Maven Central occasionally answers "429 Too Many Requests" to shared CI servers,
# so downloads are retried with a growing wait. The cache mount keeps downloaded
# jars between the two Maven steps (and between local builds).
RUN --mount=type=cache,target=/root/.m2 \
    for i in 1 2 3 4 5; do \
      mvn -B -q dependency:go-offline && exit 0; \
      echo "Maven download failed (attempt $i of 5), retrying..."; \
      sleep $((i * 20)); \
    done; exit 1

COPY src ./src

# Tests run in CI (GitHub Actions); skip them here for faster image builds
RUN --mount=type=cache,target=/root/.m2 \
    for i in 1 2 3 4 5; do \
      mvn -B -q package -DskipTests && exit 0; \
      echo "Maven build failed (attempt $i of 5), retrying..."; \
      sleep $((i * 20)); \
    done; exit 1

# ---------- Stage 2: small runtime image ----------
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Run as a non-root user
RUN addgroup -S app && adduser -S app -G app

COPY --from=build /build/target/*.jar app.jar
USER app

EXPOSE 8080
ENV JAVA_OPTS="-Duser.timezone=Asia/Kolkata -XX:MaxRAMPercentage=75"
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar app.jar"]