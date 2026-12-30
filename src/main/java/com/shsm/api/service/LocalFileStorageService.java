package com.shsm.api.service;

import lombok.extern.slf4j.Slf4j;
import org.apache.commons.net.ftp.FTP;
import org.apache.commons.net.ftp.FTPClient;
import org.apache.commons.net.ftp.FTPFile;
import org.apache.commons.net.ftp.FTPReply;
import org.apache.commons.net.ftp.FTPSClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.Duration;


@Slf4j
@Service
public class LocalFileStorageService {

    private final Path profilePicturesDir;
    private final Path docsDir;

    @Value("${app.profile-pictures.storage:local}")
    private String profilePicturesStorage;
    @Value("${app.profile-pictures.ftp.host:}")
    private String ftpHost;
    @Value("${app.profile-pictures.ftp.port:21}")
    private int ftpPort;
    @Value("${app.profile-pictures.ftp.username:}")
    private String ftpUsername;
    @Value("${app.profile-pictures.ftp.password:}")
    private String ftpPassword;
    @Value("${app.profile-pictures.ftp.directory:/previfamdocs}")
    private String ftpDirectory;
    @Value("${app.profile-pictures.ftp.tls-enabled:true}")
    private boolean ftpTlsEnabled;

    public LocalFileStorageService(
            @Value("${app.profile-pictures-dir:profile_pictures}") String profilePicturesDir,
            @Value("${app.docs-dir:docs}") String docsDir) {
        this.profilePicturesDir = Path.of(profilePicturesDir).toAbsolutePath().normalize();
        this.docsDir = Path.of(docsDir).toAbsolutePath().normalize();
    }

    public String storeProfilePicture(InputStream content, String filename) throws IOException {
        if (usesFtp()) {
            String safeFilename = validateProfileFilename(filename);
            withFtp(client -> {
                if (!client.storeFile(safeFilename, content)) {
                    throw new IOException("No se pudo guardar la foto de perfil en FTP: " + client.getReplyString());
                }
                return null;
            });
            return "/profile_pictures/" + safeFilename;
        }
        store(profilePicturesDir, filename, content);
        return "/profile_pictures/" + filename;
    }

    public byte[] loadProfilePicture(String filename) throws IOException {
        String safeFilename = validateProfileFilename(filename);
        if (!usesFtp()) {
            Path file = resolve(profilePicturesDir, safeFilename);
            return Files.exists(file) ? Files.readAllBytes(file) : null;
        }

        return withFtp(client -> {
            FTPFile[] matches = client.listFiles(safeFilename);
            int replyCode = client.getReplyCode();
            if (matches.length == 0 && (FTPReply.isPositiveCompletion(replyCode)
                    || replyCode == FTPReply.FILE_UNAVAILABLE)) return null;
            if (!FTPReply.isPositiveCompletion(replyCode)) {
                throw new IOException("No se pudo buscar la foto de perfil en FTP: " + client.getReplyString());
            }

            try (ByteArrayOutputStream output = new ByteArrayOutputStream()) {
                if (!client.retrieveFile(safeFilename, output)) {
                    throw new IOException("No se pudo descargar la foto de perfil desde FTP: " + client.getReplyString());
                }
                return output.toByteArray();
            }
        });
    }

    public String storeDocument(InputStream content, String relativePath) throws IOException {
        String normalizedPath = relativePath.replace('\\', '/');
        if (isFtpDocumentPath(normalizedPath)) {
            storeFtpDocument(normalizedPath, content);
        } else {
            store(docsDir, normalizedPath, content);
        }
        return "/docs/" + normalizedPath;
    }

    public byte[] loadIneDocument(Long personaId, String filename) throws IOException {
        String relativePath = personaId + "/" + filename;
        if (!isIneDocumentPath(relativePath)) {
            throw new IllegalArgumentException("Ruta de INE no válida");
        }

        return withFtp(client -> {
            FTPFile[] matches = client.listFiles(relativePath);
            int replyCode = client.getReplyCode();
            if (matches.length == 0 && (FTPReply.isPositiveCompletion(replyCode)
                    || replyCode == FTPReply.FILE_UNAVAILABLE)) return null;
            if (!FTPReply.isPositiveCompletion(replyCode)) {
                throw new IOException("No se pudo buscar el documento INE en FTP: " + client.getReplyString());
            }
            try (ByteArrayOutputStream output = new ByteArrayOutputStream()) {
                if (!client.retrieveFile(relativePath, output)) {
                    throw new IOException("No se pudo descargar el documento INE desde FTP: " + client.getReplyString());
                }
                return output.toByteArray();
            }
        });
    }

    public byte[] loadVideoConsent(Long personaId, String filename) throws IOException {
        if (filename == null || !filename.matches("(?i)VIDEO_CONSENT\\.(webm|mp4|ogv)")) {
            throw new IllegalArgumentException("Nombre de video de consentimiento no válido");
        }
        String relativePath = personaId + "/" + filename;
        return withFtp(client -> {
            FTPFile[] matches = client.listFiles(relativePath);
            int replyCode = client.getReplyCode();
            if (matches.length == 0 && (FTPReply.isPositiveCompletion(replyCode)
                    || replyCode == FTPReply.FILE_UNAVAILABLE)) return null;
            if (!FTPReply.isPositiveCompletion(replyCode)) {
                throw new IOException("No se pudo buscar el video de consentimiento en FTP: " + client.getReplyString());
            }
            try (ByteArrayOutputStream output = new ByteArrayOutputStream()) {
                if (!client.retrieveFile(relativePath, output)) {
                    throw new IOException("No se pudo descargar el video de consentimiento desde FTP: " + client.getReplyString());
                }
                return output.toByteArray();
            }
        });
    }

    public void deleteProfilePicture(String filename) {
        if (usesFtp()) {
            try {
                String safeFilename = validateProfileFilename(filename);
                withFtp(client -> {
                    client.deleteFile(safeFilename);
                    return null;
                });
            } catch (IOException | IllegalArgumentException e) {
                log.warn("No se pudo eliminar foto de perfil FTP {}: {}", filename, e.getMessage());
            }
            return;
        }
        delete(profilePicturesDir, filename);
    }

    public void deleteProfilePictureOrThrow(String filename) throws IOException {
        if (usesFtp()) {
            String safeFilename = validateProfileFilename(filename);
            withFtp(client -> {
                FTPFile[] matches = client.listFiles(safeFilename);
                int replyCode = client.getReplyCode();
                if (matches.length == 0 && replyCode == FTPReply.FILE_UNAVAILABLE) return null;
                if (!FTPReply.isPositiveCompletion(replyCode)) {
                    throw new IOException("No se pudo buscar la foto de perfil en FTP: " + client.getReplyString());
                }
                if (!client.deleteFile(safeFilename)) {
                    throw new IOException("No se pudo eliminar la foto de perfil en FTP: " + client.getReplyString());
                }
                return null;
            });
            return;
        }
        Files.deleteIfExists(resolve(profilePicturesDir, filename));
    }

    public void deleteDocument(String storedPath) {
        if (storedPath == null || storedPath.isBlank()) return;

        String relativePath = storedPath;
        int docsMarker = relativePath.lastIndexOf("/docs/");
        if (docsMarker >= 0) {
            relativePath = relativePath.substring(docsMarker + "/docs/".length());
        } else if (relativePath.startsWith("docs/")) {
            relativePath = relativePath.substring("docs/".length());
        }
        relativePath = relativePath.replace('\\', '/');
        if (isFtpDocumentPath(relativePath)) {
            String ftpPath = relativePath;
            try {
                withFtp(client -> {
                    client.deleteFile(ftpPath);
                    return null;
                });
            } catch (IOException e) {
                log.warn("No se pudo eliminar documento FTP {}: {}", storedPath, e.getMessage());
            }
            return;
        }
        delete(docsDir, relativePath);
    }

    /** Devuelve el video de consentimiento de la persona, si existe. */
    public java.util.Optional<Path> findVideoConsent(Long personaId) {
        try {
            return withFtp(client -> {
                FTPFile[] files = client.listFiles(String.valueOf(personaId));
                if (!FTPReply.isPositiveCompletion(client.getReplyCode())) {
                    throw new IOException("No se pudo listar los archivos FTP de la persona: " + client.getReplyString());
                }
                return java.util.Arrays.stream(files)
                        .map(FTPFile::getName)
                        .filter(name -> name.matches("(?i)VIDEO_CONSENT\\.(webm|mp4|ogv)"))
                        .findFirst()
                        .map(filename -> Path.of(String.valueOf(personaId), filename));
            });
        } catch (IOException e) {
            log.warn("No se pudo buscar el video de consentimiento FTP de {}: {}", personaId, e.getMessage());
            return java.util.Optional.empty();
        }
    }

    private void store(Path root, String relativePath, InputStream content) throws IOException {
        Path destination = resolve(root, relativePath);
        Files.createDirectories(destination.getParent());
        try (InputStream input = content) {
            Files.copy(input, destination, StandardCopyOption.REPLACE_EXISTING);
        }
    }

    private void delete(Path root, String relativePath) {
        try {
            Files.deleteIfExists(resolve(root, relativePath));
        } catch (IOException | IllegalArgumentException e) {
            log.warn("No se pudo eliminar archivo local {}: {}", relativePath, e.getMessage());
        }
    }

    private Path resolve(Path root, String relativePath) {
        if (relativePath == null || relativePath.isBlank()) {
            throw new IllegalArgumentException("La ruta del archivo está vacía");
        }
        Path target = root.resolve(relativePath).normalize();
        if (!target.startsWith(root)) {
            throw new IllegalArgumentException("La ruta del archivo está fuera del almacenamiento permitido");
        }
        return target;
    }

    private boolean usesFtp() {
        return "ftp".equalsIgnoreCase(profilePicturesStorage);
    }

    private boolean isIneDocumentPath(String relativePath) {
        return relativePath != null
                && relativePath.matches("(?i)[0-9]+/INE(_REVERSO)?\\.(jpg|jpeg|png|webp|pdf)");
    }

    private boolean isVideoConsentPath(String relativePath) {
        return relativePath != null
                && relativePath.matches("(?i)[0-9]+/VIDEO_CONSENT\\.(webm|mp4|ogv)");
    }

    private boolean isFtpDocumentPath(String relativePath) {
        return isIneDocumentPath(relativePath) || isVideoConsentPath(relativePath);
    }

    private void storeFtpDocument(String relativePath, InputStream content) throws IOException {
        if (!isFtpDocumentPath(relativePath)) {
            throw new IllegalArgumentException("Ruta de documento FTP no válida");
        }
        String[] segments = relativePath.split("/");
        withFtp(client -> {
            for (int i = 0; i < segments.length - 1; i++) {
                if (!client.changeWorkingDirectory(segments[i])
                        && (!client.makeDirectory(segments[i]) || !client.changeWorkingDirectory(segments[i]))) {
                    throw new IOException("No se pudo preparar el directorio FTP del documento: " + client.getReplyString());
                }
            }
            try (InputStream input = content) {
                if (!client.storeFile(segments[segments.length - 1], input)) {
                    throw new IOException("No se pudo guardar el documento en FTP: " + client.getReplyString());
                }
            }
            return null;
        });
    }

    private String validateProfileFilename(String filename) {
        if (filename == null || !filename.matches("[A-Za-z0-9][A-Za-z0-9._-]{0,179}")) {
            throw new IllegalArgumentException("Nombre de foto de perfil no válido");
        }
        return filename;
    }

    private <T> T withFtp(FtpOperation<T> operation) throws IOException {
        if (ftpHost == null || ftpHost.isBlank() || ftpUsername == null || ftpUsername.isBlank()
                || ftpPassword == null || ftpPassword.isBlank()) {
            throw new IOException("Faltan las variables de conexión FTP.");
        }

        FTPClient client = ftpTlsEnabled ? new FTPSClient("TLS", false) : new FTPClient();
        client.setConnectTimeout(10000);
        client.setDefaultTimeout(10000);
        client.setDataTimeout(Duration.ofSeconds(30));
        if (client instanceof FTPSClient ftpsClient) ftpsClient.setEndpointCheckingEnabled(true);

        try {
            client.connect(ftpHost, ftpPort);
            if (!FTPReply.isPositiveCompletion(client.getReplyCode())) {
                throw new IOException("El servidor FTP rechazó la conexión: " + client.getReplyString());
            }
            if (!client.login(ftpUsername, ftpPassword)) {
                throw new IOException("El servidor FTP rechazó las credenciales: " + client.getReplyString());
            }
            if (client instanceof FTPSClient ftpsClient) {
                ftpsClient.execPBSZ(0);
                ftpsClient.execPROT("P");
            }
            client.enterLocalPassiveMode();
            client.setFileType(FTP.BINARY_FILE_TYPE);
            if (!client.changeWorkingDirectory(ftpDirectory)) {
                throw new IOException("No se pudo abrir el directorio FTP configurado: " + client.getReplyString());
            }
            return operation.apply(client);
        } finally {
            if (client.isConnected()) {
                try {
                    client.logout();
                } catch (IOException e) {
                    log.debug("No se pudo cerrar sesión FTP limpiamente: {}", e.getMessage());
                }
                try {
                    client.disconnect();
                } catch (IOException e) {
                    log.debug("No se pudo cerrar la conexión FTP limpiamente: {}", e.getMessage());
                }
            }
        }
    }

    @FunctionalInterface
    private interface FtpOperation<T> {
        T apply(FTPClient client) throws IOException;
    }
}