FROM maven:3.9.11-eclipse-temurin-25 AS build
WORKDIR /workspace
COPY apps/api/pom.xml apps/api/pom.xml
COPY apps/api/src apps/api/src
RUN mvn --batch-mode --no-transfer-progress -f apps/api/pom.xml -DskipTests package
FROM eclipse-temurin:25-jre
WORKDIR /opt/factory-erp
RUN groupadd --system --gid 10001 factoryerp && useradd --system --uid 10001 --gid factoryerp --home-dir /nonexistent --shell /usr/sbin/nologin factoryerp
COPY --from=build --chown=10001:10001 /workspace/apps/api/target/factory-erp-api-0.1.0-SNAPSHOT.jar /opt/factory-erp/app.jar
USER 10001:10001
EXPOSE 8080
ENV SERVER_ADDRESS=0.0.0.0 SERVER_PORT=8080
ENTRYPOINT ["java","-XX:MaxRAMPercentage=75.0","-Djava.security.egd=file:/dev/./urandom","-jar","/opt/factory-erp/app.jar"]
