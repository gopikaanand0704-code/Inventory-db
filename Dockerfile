# ----------------------------------------
# Build stage
# ----------------------------------------
FROM eclipse-temurin:25-jdk AS builder

# Set timezone to avoid surprises in logs (optional)
ENV TZ=Asia/Kolkata

# Workdir inside container
WORKDIR /app

# Copy Maven files first for better layer caching
COPY pom.xml ./
# If you use a Maven wrapper, copy it too
COPY mvnw ./
COPY .mvn .mvn

# Pre-fetch dependencies (improves build caching)
RUN ./mvnw -B -q dependency:go-offline

# Copy the rest of the source
COPY src ./src

# Build the application (skip tests in container by default)
RUN ./mvnw -B -q package -DskipTests

# ----------------------------------------
# Runtime stage
# ----------------------------------------
FROM eclipse-temurin:25-jre

# Non-root user for better security
RUN useradd -r -s /bin/false springuser

WORKDIR /app

# Copy fat JAR from builder
# Adjust the JAR name if your artifactId/version differs
COPY --from=builder /app/target/*.jar app.jar

# Expose the app port (Spring Boot default unless overridden)
EXPOSE 8089

# Environment vars (override via docker run or compose)
# Spring profile defaults to 'default'
ENV SPRING_PROFILES_ACTIVE=default
# Example DB settings; override in compose/CI
ENV SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/inventorydb \
    SPRING_DATASOURCE_USERNAME=postgres \
    SPRING_DATASOURCE_PASSWORD=postgres \
    JAVA_OPTS="-XX:+UseG1GC -XX:MaxRAMPercentage=75"

# Switch to non-root
USER springuser

# Health-friendly startup command
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]

# Optional: if you want explicit server port change
# ENV SERVER_PORT=8089