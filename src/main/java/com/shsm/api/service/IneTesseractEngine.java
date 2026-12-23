package com.shsm.api.service;

import com.shsm.api.service.ocr.IneOcrText;
import com.shsm.api.service.ocr.IneOcrWord;
import net.sourceforge.tess4j.ITessAPI;
import net.sourceforge.tess4j.ITesseract;
import net.sourceforge.tess4j.Tesseract;
import net.sourceforge.tess4j.TesseractException;
import net.sourceforge.tess4j.Word;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.awt.Rectangle;
import java.awt.image.BufferedImage;
import java.util.List;

@Service
public class IneTesseractEngine {

    private final String language;
    private final String tessdataPath;

    public IneTesseractEngine(
            @Value("${app.ocr.ine.language:spa}") String language,
            @Value("${app.ocr.ine.tessdata-path:/usr/share/tesseract-ocr/5/tessdata}") String tessdataPath) {
        this.language = language;
        this.tessdataPath = tessdataPath;
    }

    public IneOcrText recognize(BufferedImage image) throws TesseractException {
        ITesseract tesseract = new Tesseract();
        tesseract.setDatapath(tessdataPath);
        tesseract.setLanguage(language);
        tesseract.setOcrEngineMode(1);
        tesseract.setTessVariable("preserve_interword_spaces", "1");

        IneOcrText blockResult = recognizeWithPageMode(tesseract, image, 6);
        if (blockResult.words().size() >= 45 && blockResult.averageConfidence() >= 55) {
            return blockResult;
        }

        IneOcrText sparseResult = recognizeWithPageMode(tesseract, image, 11);
        return ocrScore(sparseResult) > ocrScore(blockResult) ? sparseResult : blockResult;
    }

    private IneOcrText recognizeWithPageMode(ITesseract tesseract, BufferedImage image, int pageSegMode)
            throws TesseractException {
        tesseract.setPageSegMode(pageSegMode);
        List<IneOcrWord> words = tesseract.getWords(image, ITessAPI.TessPageIteratorLevel.RIL_WORD)
                .stream()
                .map(this::toOcrWord)
                .toList();
        return new IneOcrText(words);
    }

    private long ocrScore(IneOcrText result) {
        long recognizedCharacters = result.words().stream()
                .filter(word -> word.confidence() >= 35)
                .mapToLong(word -> word.text().replaceAll("[^A-Za-z0-9]", "").length())
                .sum();
        return recognizedCharacters * result.averageConfidence();
    }

    private IneOcrWord toOcrWord(Word word) {
        Rectangle box = word.getBoundingBox();
        Rectangle safeBox = box == null ? new Rectangle() : box;
        int confidence = Math.max(0, Math.min(100, Math.round(word.getConfidence())));
        return new IneOcrWord(word.getText(), confidence,
                safeBox.x, safeBox.y, safeBox.width, safeBox.height);
    }
}