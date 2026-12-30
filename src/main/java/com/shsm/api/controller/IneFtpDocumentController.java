package com.shsm.api.controller;

import com.shsm.api.service.LocalFileStorageService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;

@RestController
@RequiredArgsConstructor
public class IneFtpDocumentController {

    private final LocalFileStorageService fileStorageService;

    @GetMapping("/docs/{personaId}/{filename:INE(?:_REVERSO)?\\.(?:jpg|jpeg|png|webp|pdf)}")
    public ResponseEntity<byte[]> obtenerDocumentoIne(
            @PathVariable Long personaId,
            @PathVariable String filename) throws IOException {
        byte[] content = fileStorageService.loadIneDocument(personaId, filename);
        if (content == null) throw new ResponseStatusException(HttpStatus.NOT_FOUND);

        String extension = filename.substring(filename.lastIndexOf('.') + 1).toLowerCase();
        MediaType mediaType = switch (extension) {
            case "png" -> MediaType.IMAGE_PNG;
            case "webp" -> MediaType.parseMediaType("image/webp");
            case "pdf" -> MediaType.APPLICATION_PDF;
            default -> MediaType.IMAGE_JPEG;
        };
        return ResponseEntity.ok().contentType(mediaType).body(content);
    }
}