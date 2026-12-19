# Stage 1: Build WAR with Maven
FROM maven:3.9-eclipse-temurin-17 AS builder
WORKDIR /build
COPY pom.xml .
COPY src ./src
RUN mvn -q clean package -DskipTests

# Stage 2: Deploy onto Apache Tomcat 9 (mirrors legacy servlet environment)
FROM tomcat:9.0-jdk17-temurin
RUN rm -rf /usr/local/tomcat/webapps/*
COPY --from=builder /build/target/legacy-orders.war /usr/local/tomcat/webapps/legacy-orders.war

EXPOSE 8080
CMD ["catalina.sh", "run"]
