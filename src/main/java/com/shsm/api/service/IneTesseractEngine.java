package com.shsm.api.service;

import com.shsm.api.service.ocr.IneOcrText;
import com.shsm.api.service.ocr.IneOcrWord;
import net.sourceforge.tess4j.TesseractException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.BufferedReader;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.TimeUnit;

@Service
public class IneTesseractEngine {

    private final String language;
    private final String tessdataPath;

    public IneTesseractEngine(
            @Value("${app.ocr.ine.language:spa}") String language,
            @Value("${app.ocr.ine.tessdata-path:/usr/share/tesseract-ocr/5/tessdata}") String tessdataPath) {
        this.language = language;
        this.tessdataPath = resolveTessdataPath(tessdataPath);
    }

    private String resolveTessdataPath(String configuredPath) {
        List<String> candidates = List.of(
                configuredPath,
                "/usr/share/tesseract-ocr/5/tessdata",
                "/usr/share/tesseract-ocr/4.00/tessdata");
        return candidates.stream()
                .filter(path -> path != null && Files.isDirectory(Path.of(path)))
                .findFirst()
                .orElse(configuredPath);
    }

    public IneOcrText recognize(BufferedImage image) throws TesseractException {
        IneOcrText blockResult = recognizeWithPageMode(image, 6);
        if (blockResult.words().size() >= 45 && blockResult.averageConfidence() >= 55) {
            return blockResult;
        }

        IneOcrText sparseResult = recognizeWithPageMode(image, 11);
        return ocrScore(sparseResult) > ocrScore(blockResult) ? sparseResult : blockResult;
    }

    private IneOcrText recognizeWithPageMode(BufferedImage image, int pageSegMode) throws TesseractException {
        Path workingDirectory = null;
        try {
            workingDirectory = Files.createTempDirectory("ine-ocr-");
            Path input = workingDirectory.resolve("front.png");
            Path outputBase = workingDirectory.resolve("result");
            ImageIO.write(image, "png", input.toFile());

            Process process = new ProcessBuilder(
                    "tesseract",
                    input.toString(),
                    outputBase.toString(),
                    "-l", language,
                    "--tessdata-dir", tessdataPath,
                    "--psm", Integer.toString(pageSegMode),
                    "-c", "preserve_interword_spaces=1",
                    "tsv")
                    .redirectErrorStream(true)
                    .start();
            if (!process.waitFor(30, TimeUnit.SECONDS)) {
                process.destroyForcibly();
                throw new TesseractException("Tesseract excedió el tiempo de procesamiento.");
            }
            String processOutput = new String(process.getInputStream().readAllBytes());
            if (process.exitValue() != 0) {
                throw new TesseractException("Tesseract no pudo procesar la imagen: " + processOutput.trim());
            }

            return parseTsv(outputBase.resolveSibling(outputBase.getFileName() + ".tsv"));
        } catch (IOException | InterruptedException exception) {
            if (exception instanceof InterruptedException) Thread.currentThread().interrupt();
            throw new TesseractException("No fue posible ejecutar Tesseract.", exception);
        } finally {
            deleteRecursively(workingDirectory);
        }
    }

    private IneOcrText parseTsv(Path tsv) throws IOException {
        List<IneOcrWord> words = new ArrayList<>();
        try (BufferedReader reader = Files.newBufferedReader(tsv)) {
            reader.readLine();
            String line;
            while ((line = reader.readLine()) != null) {
                String[] columns = line.split("\t", -1);
                if (columns.length < 12 || columns[11].isBlank()) continue;
                int confidence = parseInt(columns[10]);
                if (confidence < 0) continue;
                words.add(new IneOcrWord(columns[11], Math.max(0, Math.min(100, confidence)),
                        parseInt(columns[6]), parseInt(columns[7]),
                        parseInt(columns[8]), parseInt(columns[9])));
            }
        }
        return new IneOcrText(words);
    }

    private int parseInt(String value) {
        try {
            return Math.round(Float.parseFloat(value));
        } catch (NumberFormatException exception) {
            return 0;
        }
    }

    private long ocrScore(IneOcrText result) {
        long recognizedCharacters = result.words().stream()
                .filter(word -> word.confidence() >= 35)
                .mapToLong(word -> word.text().replaceAll("[^A-Za-z0-9]", "").length())
                .sum();
        return recognizedCharacters * result.averageConfidence();
    }

    private void deleteRecursively(Path directory) {
        if (directory == null) return;
        try (var paths = Files.walk(directory)) {
            paths.sorted((left, right) -> right.getNameCount() - left.getNameCount())
                    .forEach(path -> {
                        try {
                            Files.deleteIfExists(path);
                        } catch (IOException ignored) {
                            // Temporary OCR files are best-effort cleanup.
                        }
                    });
        } catch (IOException ignored) {
            // Temporary OCR files are best-effort cleanup.
        }
    }
}