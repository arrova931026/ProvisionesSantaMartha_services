package com.shsm.api.service.ocr;

import java.util.Comparator;
import java.util.List;
import java.util.stream.Collectors;

public record IneOcrText(List<IneOcrWord> words) {
    public IneOcrText {
        words = words == null ? List.of() : words.stream()
                .filter(word -> word.text() != null && !word.text().isBlank())
                .sorted(Comparator.comparingInt(IneOcrWord::y).thenComparingInt(IneOcrWord::x))
                .toList();
    }

    public String text() {
        return words.stream().map(IneOcrWord::text).collect(Collectors.joining(" "));
    }

    public int averageConfidence() {
        return words.isEmpty() ? 0 : (int) Math.round(words.stream()
                .mapToInt(IneOcrWord::confidence).average().orElse(0));
    }
}