package com.shsm.api.service;

import com.shsm.api.dto.ocr.IneScanResponse;
import com.shsm.api.dto.ocr.IneScanStatus;
import com.shsm.api.entity.IneScanApproval;
import com.shsm.api.repository.IneScanApprovalRepository;
import com.shsm.api.service.ocr.IneOcrText;
import net.sourceforge.tess4j.TesseractException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.stream.ImageInputStream;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.Iterator;
import java.time.Instant;
import java.util.HexFormat;
import java.util.UUID;
import java.util.concurrent.Semaphore;

@Service
public class IneOcrService {

    private final IneTesseractEngine tesseractEngine;
    private final IneDocumentValidationService validationService;
    private final IneScanApprovalRepository approvalRepository;
    private final long maxFileBytes;
    private final long maxPixels;
    private final int minimumWidth;
    private final int minimumHeight;
    private final double minimumBlurScore;
    private final Semaphore processingSlots;

    public IneOcrService(
            IneTesseractEngine tesseractEngine,
            IneDocumentValidationService validationService,
            IneScanApprovalRepository approvalRepository,
            @Value("${app.ocr.ine.max-file-bytes:8388608}") long maxFileBytes,
            @Value("${app.ocr.ine.max-pixels:24000000}") long maxPixels,
            @Value("${app.ocr.ine.minimum-width:700}") int minimumWidth,
            @Value("${app.ocr.ine.minimum-height:350}") int minimumHeight,
            @Value("${app.ocr.ine.minimum-blur-score:24.0}") double minimumBlurScore,
            @Value("${app.ocr.ine.max-concurrent:1}") int maxConcurrent) {
        this.tesseractEngine = tesseractEngine;
        this.validationService = validationService;
        this.approvalRepository = approvalRepository;
        this.maxFileBytes = maxFileBytes;
        this.maxPixels = maxPixels;
        this.minimumWidth = minimumWidth;
        this.minimumHeight = minimumHeight;
        this.minimumBlurScore = minimumBlurScore;
        this.processingSlots = new Semaphore(Math.max(1, maxConcurrent));
    }

    public IneScanResponse process(MultipartFile file, Long personaId) {
        if (personaId == null || personaId <= 0) {
            return IneScanResponse.status(IneScanStatus.PROCESSING_ERROR, 0,
                    "No se pudo asociar el escaneo con el expediente.");
        }
        if (file == null || file.isEmpty()) {
            return IneScanResponse.status(IneScanStatus.PROCESSING_ERROR, 0,
                    "Selecciona una imagen del frente de la credencial.");
        }
        if (file.getSize() > maxFileBytes) {
            return IneScanResponse.status(IneScanStatus.PROCESSING_ERROR, 0,
                    "La imagen supera el tamaño máximo permitido.");
        }
        if (!processingSlots.tryAcquire()) {
            return IneScanResponse.status(IneScanStatus.PROCESSING_ERROR, 0,
                    "El lector está ocupado. Espera un momento e inténtalo de nuevo.");
        }

        try {
            byte[] imageBytes = file.getBytes();
            String contentType = file.getContentType();
            if (contentType == null || !(contentType.equalsIgnoreCase("image/jpeg")
                    || contentType.equalsIgnoreCase("image/png"))) {
                return IneScanResponse.status(IneScanStatus.PROCESSING_ERROR, 0,
                        "Formato no compatible. Envía una imagen JPG o PNG.");
            }
            BufferedImage image = readBoundedImage(imageBytes, contentType);
            if (image == null) {
                return IneScanResponse.status(IneScanStatus.PROCESSING_ERROR, 0,
                        "No se pudo leer la imagen. Intenta seleccionar otra fotografía.");
            }
            if (image.getWidth() < minimumWidth || image.getHeight() < minimumHeight
                    || image.getWidth() * (long) image.getHeight() > maxPixels) {
                return IneScanResponse.status(IneScanStatus.LOW_IMAGE_QUALITY, 0,
                        "La resolución de la imagen no es suficiente; captura la credencial de nuevo.");
            }
            if (isLowQuality(image)) {
                return IneScanResponse.status(IneScanStatus.LOW_IMAGE_QUALITY, 0,
                        "La imagen está borrosa o tiene iluminación insuficiente; captura otra fotografía.");
            }
            IneOcrText ocr = tesseractEngine.recognize(image);
            IneScanResponse result = validationService.classifyAndExtract(ocr);
            if (result.status() == IneScanStatus.VALID_INE || result.status() == IneScanStatus.INCOMPLETE_DATA) {
                String token = issueApproval(personaId, hexDigest(imageBytes));
                return result.withScanToken(token);
            }
            return result;
        } catch (IOException | TesseractException | RuntimeException exception) {
            return IneScanResponse.status(IneScanStatus.PROCESSING_ERROR, 0,
                    "No fue posible procesar el documento. Inténtalo de nuevo.");
        } finally {
            processingSlots.release();
        }
    }

    public boolean consumeApprovedImage(Long personaId, String token, MultipartFile file) throws IOException {
        if (personaId == null || token == null || token.isBlank() || file == null || file.isEmpty()) return false;
        String imageHash = hexDigest(file.getBytes());
        return approvalRepository.consumeIfValid(hexDigest(token.getBytes()), personaId, imageHash, Instant.now()) == 1;
    }

    private String issueApproval(Long personaId, String imageDigest) {
        Instant now = Instant.now();
        approvalRepository.deleteExpiredOrConsumed(now);
        String token = UUID.randomUUID().toString();
        IneScanApproval approval = new IneScanApproval();
        approval.setTokenHash(hexDigest(token.getBytes()));
        approval.setPersonaId(personaId);
        approval.setImageSha256(imageDigest);
        approval.setExpiresAt(now.plusSeconds(300));
        approvalRepository.save(approval);
        return token;
    }

    private String hexDigest(byte[] value) {
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(value));
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is unavailable", exception);
        }
    }

    private BufferedImage readBoundedImage(byte[] bytes, String contentType) throws IOException {
        try (ImageInputStream stream = ImageIO.createImageInputStream(new ByteArrayInputStream(bytes))) {
            if (stream == null) return null;
            Iterator<ImageReader> readers = ImageIO.getImageReaders(stream);
            if (!readers.hasNext()) return null;
            ImageReader reader = readers.next();
            try {
                String format = reader.getFormatName().toLowerCase(java.util.Locale.ROOT);
                boolean jpeg = format.equals("jpeg") || format.equals("jpg");
                if ((contentType.equalsIgnoreCase("image/jpeg") && !jpeg)
                        || (contentType.equalsIgnoreCase("image/png") && !format.equals("png"))) return null;
                reader.setInput(stream, true, true);
                int width = reader.getWidth(0);
                int height = reader.getHeight(0);
                if (width <= 0 || height <= 0 || width * (long) height > maxPixels) return null;
                return reader.read(0);
            } finally {
                reader.dispose();
            }
        }
    }

    private boolean isLowQuality(BufferedImage image) {
        int width = image.getWidth();
        int height = image.getHeight();
        int stride = Math.max(1, Math.min(width, height) / 400);
        double luminanceSum = 0;
        double luminanceSquaredSum = 0;
        long samples = 0;
        double laplacianSum = 0;
        double laplacianSquaredSum = 0;
        long edgeSamples = 0;

        for (int y = stride; y < height - stride; y += stride) {
            for (int x = stride; x < width - stride; x += stride) {
                double center = luminance(image.getRGB(x, y));
                luminanceSum += center;
                luminanceSquaredSum += center * center;
                samples++;

                double laplacian = luminance(image.getRGB(x - stride, y))
                        + luminance(image.getRGB(x + stride, y))
                        + luminance(image.getRGB(x, y - stride))
                        + luminance(image.getRGB(x, y + stride)) - 4 * center;
                laplacianSum += laplacian;
                laplacianSquaredSum += laplacian * laplacian;
                edgeSamples++;
            }
        }
        if (samples == 0 || edgeSamples == 0) return true;
        double brightness = luminanceSum / samples;
        double brightnessVariance = luminanceSquaredSum / samples - brightness * brightness;
        double blurScore = laplacianSquaredSum / edgeSamples
                - Math.pow(laplacianSum / edgeSamples, 2);
        return brightness < 38 || brightness > 224 || brightnessVariance < 180
                || blurScore < minimumBlurScore;
    }

    private int luminance(int rgb) {
        int red = (rgb >> 16) & 0xff;
        int green = (rgb >> 8) & 0xff;
        int blue = rgb & 0xff;
        return (int) Math.round(0.299 * red + 0.587 * green + 0.114 * blue);
    }
}