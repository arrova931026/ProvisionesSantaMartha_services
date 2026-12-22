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
        tesseract.setPageSegMode(6);
        tesseract.setTessVariable("preserve_interword_spaces", "1");

        List<IneOcrWord> words = tesseract.getWords(image, ITessAPI.TessPageIteratorLevel.RIL_WORD)
                .stream()
                .map(this::toOcrWord)
                .toList();
        return new IneOcrText(words);
    }

    private IneOcrWord toOcrWord(Word word) {
        Rectangle box = word.getBoundingBox();
        Rectangle safeBox = box == null ? new Rectangle() : box;
        int confidence = Math.max(0, Math.min(100, Math.round(word.getConfidence())));
        return new IneOcrWord(word.getText(), confidence,
                safeBox.x, safeBox.y, safeBox.width, safeBox.height);
    }
}