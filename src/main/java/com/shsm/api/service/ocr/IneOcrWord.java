package com.shsm.api.service.ocr;

public record IneOcrWord(String text, int confidence, int x, int y, int width, int height) {}