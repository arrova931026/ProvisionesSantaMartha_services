# ── Stage 1: Build con Maven ─────────────────────────────────────────────────
FROM maven:3.9-amazoncorretto-21 AS build
WORKDIR /app

# Descarga dependencias primero (capa cacheada)
COPY pom.xml .
RUN mvn dependency:go-offline -q

COPY src ./src
RUN mvn package -DskipTests -q

# ── Stage 2: Runtime ligero ───────────────────────────────────────────────────
FROM eclipse-temurin:21-jre-jammy
WORKDIR /app

ENV JAVA_TOOL_OPTIONS="-XX:+UseSerialGC -XX:ActiveProcessorCount=2 -Xms128m -Xmx320m -XX:MaxMetaspaceSize=160m -Xss256k"

# Runtime nativo para Tess4J/Tesseract, español y conversión DOCX a PDF.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libreoffice-writer fontconfig fonts-liberation fonts-noto-core \
        tesseract-ocr tesseract-ocr-spa libgomp1 \
    && fc-cache -f \
    && rm -rf /var/lib/apt/lists/*

ENV TESSDATA_PREFIX=/usr/share/tesseract-ocr/4.00/tessdata \
    TESSDATA_PATH=/usr/share/tesseract-ocr/4.00/tessdata

# URL pública de la API (se usa en el QR del video de consentimiento), p. ej. https://tu-dominio/api
ENV PUBLIC_API_URL=""

# Carpetas de archivos locales; móntalas como volúmenes para conservarlas al recrear el contenedor.
RUN mkdir -p /app/profile_pictures /app/docs
VOLUME ["/app/profile_pictures", "/app/docs"]

COPY --from=build /app/target/funeraria-api-1.0.0-SNAPSHOT.jar app.jar

EXPOSE 8081

ENTRYPOINT ["java", "-jar", "app.jar"]
