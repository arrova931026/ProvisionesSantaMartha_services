package com.shsm.api.dto.ocr;

public enum IneScanStatus {
    VALID_INE,
    INVALID_DOCUMENT,
    LOW_IMAGE_QUALITY,
    UNSUPPORTED_INE_MODEL,
    DOCUMENT_UNCERTAIN,
    INCOMPLETE_DATA,
    PROCESSING_ERROR
}