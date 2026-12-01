# ---------- Build stage ----------
# JDK base image (needed to compile Java code)
FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /app

# Copy the pom first (dependencies list) — separate layer for better caching
COPY pom.xml .
# Copy the source code
COPY src ./src

# Install Maven and build the jar (tests will run in CI, so skip here)
RUN apk add --no-cache maven && mvn clean package -DskipTests

# ---------- Runtime stage ----------
# JRE-only base image (smaller and safer than JDK)
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Upgrade Alpine packages to fix OpenSSL CVE-2026-124709
RUN apk upgrade --no-cache

# Create a non-root user and group (container will not run as root)
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# Copy only the built jar from the build stage, owned by the non-root user
COPY --from=build --chown=appuser:appgroup /app/target/cybersecure-platform-0.0.1-SNAPSHOT.jar app.jar

# Switch to the non-root user
USER appuser

# Document the port (this does NOT publish it — use -p 8080:8080 at run time)
EXPOSE 8080

# Start the app when the container runs
ENTRYPOINT ["java", "-jar", "app.jar"]