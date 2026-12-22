package com.shsm.api.dto.ocr;

import java.util.List;
import java.util.Map;

public record IneScanResponse(
        IneScanStatus status,
        int classificationConfidence,
        String fullName,
        String address,
        String birthDate,
        String curp,
        Map<String, Integer> fieldConfidence,
        List<String> fieldsToReview,
        List<String> warnings,
        String scanToken
) {
    public static IneScanResponse status(IneScanStatus status, int confidence, String warning) {
        return new IneScanResponse(status, confidence, null, null, null, null,
            Map.of(), List.of(), List.of(warning), null);
        }

        public IneScanResponse withScanToken(String token) {
        return new IneScanResponse(status, classificationConfidence, fullName, address, birthDate, curp,
            fieldConfidence, fieldsToReview, warnings, token);
    }
}