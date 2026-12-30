package com.shsm.api.controller;

import com.shsm.api.service.LocalFileStorageService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.concurrent.TimeUnit;

@RestController
@RequestMapping("/profile_pictures")
@RequiredArgsConstructor
public class ProfilePictureController {

    private final LocalFileStorageService fileStorageService;

    @GetMapping("/{filename:.+}")
    public ResponseEntity<byte[]> obtenerFoto(@PathVariable String filename) throws IOException {
        byte[] content = fileStorageService.loadProfilePicture(filename);
        if (content == null) throw new ResponseStatusException(HttpStatus.NOT_FOUND);

        MediaType mediaType = filename.toLowerCase().endsWith(".png")
                ? MediaType.IMAGE_PNG : MediaType.IMAGE_JPEG;
        return ResponseEntity.ok()
                .contentType(mediaType)
                .cacheControl(CacheControl.maxAge(5, TimeUnit.MINUTES).cachePublic())
                .body(content);
    }
}