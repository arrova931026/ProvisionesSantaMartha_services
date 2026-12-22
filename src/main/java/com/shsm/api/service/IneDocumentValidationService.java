package com.shsm.api.service;

import com.shsm.api.dto.ocr.IneScanResponse;
import com.shsm.api.dto.ocr.IneScanStatus;
import com.shsm.api.service.ocr.IneOcrText;
import com.shsm.api.service.ocr.IneOcrWord;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.text.Normalizer;
import java.time.DateTimeException;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Service
public class IneDocumentValidationService {

    private static final Pattern CURP_PATTERN = Pattern.compile(
            "\\b[A-Z][AEIOUX][A-Z]{2}\\d{6}[HM][A-Z]{2}[B-DF-HJ-NP-TV-Z]{3}[A-Z0-9]\\d\\b");
    private static final Pattern ELECTOR_KEY_PATTERN = Pattern.compile("\\b[A-Z]{6}\\d{8}[HM]\\b");
    private static final Pattern DATE_PATTERN = Pattern.compile("\\b(?:\\d{2}[/-]\\d{2}[/-]\\d{4}|\\d{4}-\\d{2}-\\d{2})\\b");
    private static final java.util.Set<String> CURP_STATE_CODES = java.util.Set.of(
            "AS", "BC", "BS", "CC", "CL", "CM", "CS", "CH", "DF", "DG", "GT", "GR",
            "HG", "JC", "MC", "MN", "MS", "NT", "NL", "OC", "PL", "QT", "QR", "SP",
            "SL", "SR", "TC", "TS", "TL", "VZ", "YN", "ZS", "NE");
    private static final List<DateTimeFormatter> DATE_FORMATS = List.of(
            DateTimeFormatter.ofPattern("dd/MM/uuuu"),
            DateTimeFormatter.ofPattern("dd-MM-uuuu"),
            DateTimeFormatter.ISO_LOCAL_DATE);

    private final int minimumClassificationConfidence;

    public IneDocumentValidationService(
            @Value("${app.ocr.ine.minimum-classification-confidence:65}") int minimumClassificationConfidence) {
        this.minimumClassificationConfidence = Math.clamp(minimumClassificationConfidence, 1, 100);
    }

    public IneScanResponse classifyAndExtract(IneOcrText ocr) {
        String text = normalize(ocr.text());
        int confidence = classificationConfidence(text, ocr);
        boolean hasInstitution = text.contains("INSTITUTO NACIONAL ELECTORAL");
        boolean hasCardTitle = text.contains("CREDENCIAL PARA VOTAR");
        boolean hasIneHeader = hasInstitution || hasCardTitle;

        if (ocr.words().size() < 3) {
            return IneScanResponse.status(IneScanStatus.DOCUMENT_UNCERTAIN, confidence,
                "No se pudo leer suficiente texto para identificar el documento.");
        }
        if (!hasIneHeader && confidence <= 20) {
            return IneScanResponse.status(IneScanStatus.INVALID_DOCUMENT, confidence,
                    "El documento no presenta características suficientes de una credencial INE.");
        }
        if (confidence < minimumClassificationConfidence) {
            return IneScanResponse.status(IneScanStatus.DOCUMENT_UNCERTAIN, confidence,
                    "No fue posible identificar con suficiente confianza el tipo de documento.");
        }

        boolean hasNameLabel = text.contains("NOMBRE") || text.contains("NOMBRES");
        boolean hasAddressLabel = text.contains("DOMICILIO");
        boolean hasCurpLabel = text.contains("CURP");
        boolean hasSectionLabel = text.contains("SECCION") || text.contains("SECCIÓN");
        boolean hasElectorKey = ELECTOR_KEY_PATTERN.matcher(text).find();
        boolean hasCurp = CURP_PATTERN.matcher(text).find();
        int spatialLayoutScore = spatialLayoutScore(ocr);
        boolean supportedLayout = hasNameLabel
                && (hasAddressLabel || hasSectionLabel)
            && (hasCurpLabel || hasCurp || hasElectorKey)
            && spatialLayoutScore >= 7;

        if (hasIneHeader && !supportedLayout) {
            return IneScanResponse.status(IneScanStatus.UNSUPPORTED_INE_MODEL, confidence,
                    "Se reconoció una posible credencial INE, pero el formato frontal no es compatible.");
        }

        ExtractedFields fields = extractFields(ocr, text);
        boolean curpInvalid = fields.curp() != null && !curpIsConsistent(fields.curp(), fields.birthDate());
        List<String> fieldsToReview = new ArrayList<>();
        Map<String, Integer> fieldConfidence = confidenceByField(ocr, fields);
        if (isBlank(fields.fullName()) || fieldConfidence.get("fullName") < 55) fieldsToReview.add("fullName");
        if (isBlank(fields.address()) || fieldConfidence.get("address") < 55) fieldsToReview.add("address");
        if (fields.birthDate() == null || fieldConfidence.get("birthDate") < 55) fieldsToReview.add("birthDate");
        if (isBlank(fields.curp()) || fieldConfidence.get("curp") < 55 || curpInvalid) fieldsToReview.add("curp");

        List<String> warnings = new ArrayList<>();
        if (curpInvalid) warnings.add("La estructura de la CURP o su congruencia con la fecha de nacimiento requiere revisión.");
        if (!fieldsToReview.isEmpty()) warnings.add("Hay campos ausentes o con baja confianza; revíselos antes de guardar la credencial.");
        warnings.add("La clasificación es automática y no certifica la autenticidad oficial del documento.");

        IneScanStatus status = fieldsToReview.isEmpty() ? IneScanStatus.VALID_INE : IneScanStatus.INCOMPLETE_DATA;
        return new IneScanResponse(status, confidence, fields.fullName(), fields.address(),
                fields.birthDate() == null ? null : fields.birthDate().toString(), fields.curp(),
            fieldConfidence, List.copyOf(fieldsToReview), List.copyOf(warnings), null);
    }

    private int classificationConfidence(String text, IneOcrText ocr) {
        int score = 0;
        if (text.contains("INSTITUTO NACIONAL ELECTORAL")) score += 35;
        if (text.contains("CREDENCIAL PARA VOTAR")) score += 35;
        if (text.contains("CURP")) score += 8;
        if (CURP_PATTERN.matcher(text).find()) score += 12;
        if (ELECTOR_KEY_PATTERN.matcher(text).find()) score += 8;
        if (text.contains("DOMICILIO")) score += 5;
        if (text.contains("SECCION") || text.contains("SECCIÓN")) score += 4;
        score += spatialLayoutScore(ocr);
        return Math.min(score, 100);
    }

    private int spatialLayoutScore(IneOcrText ocr) {
        int score = 0;
        if (hasTokenInRegion(ocr, 0.0, 0.45, "INSTITUTO", "CREDENCIAL")) score += 5;
        if (hasTokenInRegion(ocr, 0.0, 0.65, "NOMBRE", "NOMBRES")) score += 3;
        if (hasTokenInRegion(ocr, 0.15, 0.90, "DOMICILIO")) score += 3;
        if (hasIdentityTokenInRegion(ocr, 0.20, 1.0)) score += 3;
        return score;
    }

    private boolean hasTokenInRegion(IneOcrText ocr, double minimum, double maximum, String... tokens) {
        return ocr.words().stream().anyMatch(word -> {
            String text = normalize(word.text());
            double position = relativeVerticalPosition(ocr, word);
            return position >= minimum && position <= maximum
                    && java.util.Arrays.stream(tokens).anyMatch(text::contains);
        });
    }

    private boolean hasIdentityTokenInRegion(IneOcrText ocr, double minimum, double maximum) {
        return ocr.words().stream().anyMatch(word -> {
            String text = normalize(word.text());
            double position = relativeVerticalPosition(ocr, word);
            return position >= minimum && position <= maximum
                    && (text.equals("CURP") || CURP_PATTERN.matcher(text).matches()
                    || ELECTOR_KEY_PATTERN.matcher(text).matches());
        });
    }

    private double relativeVerticalPosition(IneOcrText ocr, IneOcrWord target) {
        int minimumY = ocr.words().stream().mapToInt(word -> word.y()).min().orElse(target.y());
        int maximumY = ocr.words().stream().mapToInt(word -> word.y() + Math.max(word.height(), 1))
                .max().orElse(target.y() + 1);
        int span = Math.max(1, maximumY - minimumY);
        return ((target.y() + target.height() / 2.0) - minimumY) / span;
    }

    private ExtractedFields extractFields(IneOcrText ocr, String normalizedText) {
        String name = valueAfterLabel(ocr.words(), "NOMBRE", "NOMBRES");
        String address = valueAfterLabel(ocr.words(), "DOMICILIO");
        LocalDate birthDate = extractBirthDate(ocr.words(), normalizedText);
        Matcher curpMatcher = CURP_PATTERN.matcher(normalizedText);
        String curp = curpMatcher.find() ? curpMatcher.group() : null;
        return new ExtractedFields(cleanValue(name), cleanValue(address), birthDate, curp);
    }

    private String valueAfterLabel(List<IneOcrWord> words, String... labels) {
        List<IneOcrWord> sorted = words.stream().sorted(java.util.Comparator
            .comparingInt((IneOcrWord word) -> word.y()).thenComparingInt(word -> word.x())).toList();
        for (int index = 0; index < sorted.size(); index++) {
            String token = normalize(sorted.get(index).text());
            if (java.util.Arrays.stream(labels).noneMatch(label -> token.equals(label) || token.startsWith(label + ":"))) {
                continue;
            }
            StringBuilder value = new StringBuilder(token.contains(":")
                    ? sorted.get(index).text().substring(sorted.get(index).text().indexOf(':') + 1).trim() : "");
            int currentY = sorted.get(index).y();
            for (int next = index + 1; next < sorted.size(); next++) {
                IneOcrWord word = sorted.get(next);
                if (word.y() - currentY > Math.max(48, word.height() * 2)) break;
                String nextToken = normalize(word.text());
                if (nextToken.matches("NOMBRE:?|NOMBRES:?|DOMICILIO:?|CURP:?|FECHA:?|FECHADE?NACIMIENTO:?")) break;
                if (!value.isEmpty()) value.append(' ');
                value.append(word.text());
                currentY = word.y();
                if (value.length() >= 120) break;
            }
            return value.toString();
        }
        return "";
    }

    private LocalDate extractBirthDate(List<IneOcrWord> words, String normalizedText) {
        List<IneOcrWord> sorted = words.stream().sorted(java.util.Comparator
            .comparingInt((IneOcrWord word) -> word.y()).thenComparingInt(word -> word.x())).toList();
        StringBuilder text = new StringBuilder();
        boolean afterBirthLabel = false;
        for (IneOcrWord word : sorted) {
            String token = normalize(word.text());
            if (token.contains("NACIMIENTO") || (token.equals("FECHA") && text.toString().contains("NACIMIENTO"))) {
                afterBirthLabel = true;
            }
            if (afterBirthLabel || token.matches("\\d{2}[/-]\\d{2}[/-]\\d{4}|\\d{4}-\\d{2}-\\d{2}")) {
                text.append(' ').append(word.text());
                Matcher matcher = DATE_PATTERN.matcher(normalize(text.toString()));
                if (matcher.find()) {
                    LocalDate parsed = parseDate(matcher.group());
                    if (parsed != null) return parsed;
                }
            }
        }
        Matcher matcher = DATE_PATTERN.matcher(normalizedText);
        while (matcher.find()) {
            LocalDate parsed = parseDate(matcher.group());
            if (parsed != null) return parsed;
        }
        return null;
    }

    private LocalDate parseDate(String value) {
        for (DateTimeFormatter format : DATE_FORMATS) {
            try {
                return LocalDate.parse(value, format);
            } catch (DateTimeException ignored) {
                // Try the next supported printed date format.
            }
        }
        return null;
    }

    private boolean curpIsConsistent(String curp, LocalDate birthDate) {
        if (!CURP_PATTERN.matcher(curp).matches() || !CURP_STATE_CODES.contains(curp.substring(11, 13))) return false;
        try {
            int shortYear = Integer.parseInt(curp.substring(4, 6));
            int year = birthDate != null
                    ? birthDate.getYear()
                    : shortYear <= LocalDate.now().getYear() % 100 ? 2000 + shortYear : 1900 + shortYear;
            LocalDate curpBirthDate = LocalDate.of(year,
                    Integer.parseInt(curp.substring(6, 8)), Integer.parseInt(curp.substring(8, 10)));
            return birthDate == null || curpBirthDate.equals(birthDate);
        } catch (DateTimeException exception) {
            return false;
        }
    }

    private Map<String, Integer> confidenceByField(IneOcrText ocr, ExtractedFields fields) {
        Map<String, Integer> values = new LinkedHashMap<>();
        values.put("fullName", confidenceForValue(ocr, fields.fullName()));
        values.put("address", confidenceForValue(ocr, fields.address()));
        values.put("birthDate", confidenceForValue(ocr,
            fields.birthDate() == null ? null : fields.birthDate().format(DateTimeFormatter.ofPattern("dd/MM/uuuu"))));
        values.put("curp", confidenceForValue(ocr, fields.curp()));
        return Map.copyOf(values);
    }

    private int confidenceForValue(IneOcrText ocr, String value) {
        if (isBlank(value)) return 0;
        List<String> targetWords = List.of(normalize(value).split(" "));
        List<Integer> confidences = targetWords.stream()
            .map(target -> ocr.words().stream()
                .filter(word -> normalize(word.text()).equals(target))
            .mapToInt(word -> word.confidence())
                .max().orElse(-1))
            .filter(confidence -> confidence >= 0)
            .toList();
        return confidences.isEmpty() ? 0 : (int) Math.round(confidences.stream()
        .mapToInt(confidence -> confidence.intValue()).average().orElse(0));
    }

    private String normalize(String value) {
        return Normalizer.normalize(value == null ? "" : value, Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "")
                .toUpperCase(Locale.ROOT)
                .replaceAll("[^A-Z0-9:/ -]", " ")
                .replaceAll("\\s+", " ").trim();
    }

    private String cleanValue(String value) {
        if (value == null) return null;
        String cleaned = value.replaceAll("[^\\p{L}\\p{N}.,#/-]", " ").replaceAll("\\s+", " ").trim();
        return cleaned.isBlank() ? null : cleaned;
    }

    private boolean isBlank(String value) {
        return value == null || value.isBlank();
    }

    private record ExtractedFields(String fullName, String address, LocalDate birthDate, String curp) {}
}