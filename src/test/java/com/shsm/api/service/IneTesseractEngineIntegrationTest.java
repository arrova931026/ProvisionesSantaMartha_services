package com.shsm.api.service;

import net.sourceforge.tess4j.TesseractException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;

import java.awt.Color;
import java.awt.Font;
import java.awt.Graphics2D;
import java.awt.image.BufferedImage;

import static org.assertj.core.api.Assertions.assertThat;

@EnabledIfSystemProperty(named = "ine.ocr.integration", matches = "true")
class IneTesseractEngineIntegrationTest {

    @Test
    void leeTextoEnEspanolDeImagenSintetica() throws TesseractException {
        String tessdataPath = System.getenv().getOrDefault("TESSDATA_PATH",
                "/usr/share/tesseract-ocr/5/tessdata");
        IneTesseractEngine engine = new IneTesseractEngine("spa", tessdataPath);
        BufferedImage image = new BufferedImage(1600, 900, BufferedImage.TYPE_INT_RGB);
        Graphics2D graphics = image.createGraphics();
        graphics.setColor(Color.WHITE);
        graphics.fillRect(0, 0, image.getWidth(), image.getHeight());
        graphics.setColor(Color.BLACK);
        graphics.setFont(new Font(Font.SANS_SERIF, Font.BOLD, 58));
        graphics.drawString("INSTITUTO NACIONAL ELECTORAL", 80, 180);
        graphics.drawString("CREDENCIAL PARA VOTAR", 80, 300);
        graphics.drawString("NOMBRE JUAN EJEMPLO", 80, 440);
        graphics.dispose();

        String recognized = engine.recognize(image).text();

        assertThat(recognized).contains("INSTITUTO", "ELECTORAL", "CREDENCIAL", "NOMBRE");
    }
}