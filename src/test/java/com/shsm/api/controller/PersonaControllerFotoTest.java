package com.shsm.api.controller;

import com.shsm.api.service.LocalFileStorageService;
import com.shsm.api.service.PersonaService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.mock.web.MockMultipartFile;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class PersonaControllerFotoTest {
    @TempDir
    Path tempDir;

    @Test
    void subirFotoCambiaLaUrlYEliminaElArchivoAnterior() throws IOException {
        PersonaService personas = mock(PersonaService.class);
        LocalFileStorageService storage = new LocalFileStorageService(tempDir.resolve("fotos").toString(), tempDir.resolve("docs").toString());
        storage.storeProfilePicture(new ByteArrayInputStream(new byte[]{1}), "CURP.jpg");
        when(personas.obtenerCurpPorUsername("usuario")).thenReturn("CURP");
        when(personas.obtenerFotoUrlPorUsername("usuario")).thenReturn("/profile_pictures/CURP.jpg");
        PersonaController controller = new PersonaController(personas, storage);
        MockMultipartFile file = new MockMultipartFile("foto", "nueva.jpg", "image/jpeg", new byte[]{2});

        var response = controller.subirFoto(file, new UsernamePasswordAuthenticationToken("usuario", null));
        String url = response.getBody().get("url");
        String filename = url.substring("/profile_pictures/".length());

        assertNotEquals("/profile_pictures/CURP.jpg", url);
        assertFalse(Files.exists(tempDir.resolve("fotos/CURP.jpg")));
        assertTrue(Files.exists(tempDir.resolve("fotos").resolve(filename)));
        verify(personas).guardarFotoUrl("usuario", url);
    }

    @Test
    void eliminaArchivoYReferenciaDeLaPersonaAutenticada() throws IOException {
        PersonaService personas = mock(PersonaService.class);
        LocalFileStorageService storage = new LocalFileStorageService(tempDir.resolve("fotos").toString(), tempDir.resolve("docs").toString());
        storage.storeProfilePicture(new ByteArrayInputStream(new byte[]{1}), "CURP.jpg");
        when(personas.obtenerFotoUrlPorUsername("usuario")).thenReturn("/profile_pictures/CURP.jpg");
        PersonaController controller = new PersonaController(personas, storage);

        assertEquals(204, controller.eliminarFoto(new UsernamePasswordAuthenticationToken("usuario", null)).getStatusCode().value());
        assertFalse(Files.exists(tempDir.resolve("fotos/CURP.jpg")));
        verify(personas).guardarFotoUrl("usuario", null);
    }

    @Test
    void conservaReferenciaCuandoNoSePuedeEliminarElArchivo() throws IOException {
        PersonaService personas = mock(PersonaService.class);
        LocalFileStorageService storage = mock(LocalFileStorageService.class);
        when(personas.obtenerFotoUrlPorUsername("usuario")).thenReturn("/profile_pictures/CURP.jpg");
        org.mockito.Mockito.doThrow(new IOException("Error de almacenamiento")).when(storage).deleteProfilePictureOrThrow("CURP.jpg");
        PersonaController controller = new PersonaController(personas, storage);

        assertThrows(IOException.class, () -> controller.eliminarFoto(new UsernamePasswordAuthenticationToken("usuario", null)));
        verify(personas, never()).guardarFotoUrl("usuario", null);
    }
}