package com.shsm.api.controller;

import com.shsm.api.entity.Persona;
import com.shsm.api.entity.catalog.TipoDocumento;
import com.shsm.api.repository.DocumentoRepository;
import com.shsm.api.repository.PersonaRepository;
import com.shsm.api.repository.TipoDocumentoRepository;
import com.shsm.api.service.LocalFileStorageService;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockMultipartFile;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

class DocumentoControllerIneApprovalTest {

    private final DocumentoRepository documentos = mock(DocumentoRepository.class);
    private final PersonaRepository personas = mock(PersonaRepository.class);
    private final TipoDocumentoRepository tipos = mock(TipoDocumentoRepository.class);
    private final LocalFileStorageService storage = mock(LocalFileStorageService.class);
    private final DocumentoController controller = new DocumentoController(
            documentos, personas, tipos, storage);

    @Test
    void almacenaIneSinClasificacion() throws Exception {
        when(personas.findById(7L)).thenReturn(Optional.of(new Persona()));
        TipoDocumento tipo = new TipoDocumento();
        tipo.setNombre("INE");
        when(tipos.findByClave("INE")).thenReturn(Optional.of(tipo));
        when(storage.storeDocument(any(), anyString())).thenReturn("documento.jpg");
        MockMultipartFile file = new MockMultipartFile("archivo", "front.jpg", "image/jpeg", new byte[]{1, 2, 3});

        var response = controller.subir(7L, "INE", file);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        verify(storage).storeDocument(any(), eq("7/INE.jpg"));
        verify(documentos).save(any());
    }

    @Test
    void almacenaAmbasCarasSinClasificacion() throws Exception {
        when(personas.findById(7L)).thenReturn(Optional.of(new Persona()));
        TipoDocumento tipo = new TipoDocumento();
        tipo.setNombre("INE");
        when(tipos.findByClave("INE")).thenReturn(Optional.of(tipo));
        when(storage.storeDocument(any(), anyString())).thenReturn("documento.jpg");
        MockMultipartFile anverso = new MockMultipartFile("anverso", "front.jpg", "image/jpeg", new byte[]{1});
        MockMultipartFile reverso = new MockMultipartFile("reverso", "back.jpg", "image/jpeg", new byte[]{2});

        var response = controller.subirIne(7L, anverso, reverso);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        verify(storage).storeDocument(any(), eq("7/INE.jpg"));
        verify(storage).storeDocument(any(), eq("7/INE_REVERSO.jpg"));
    }

    @Test
    void almacenaVideoConsentimientoEnRutaDePersona() throws Exception {
        when(personas.existsById(7L)).thenReturn(true);
        when(storage.storeDocument(any(), eq("7/VIDEO_CONSENT.webm")))
                .thenReturn("/docs/7/VIDEO_CONSENT.webm");
        MockMultipartFile video = new MockMultipartFile(
                "video", "consentimiento.webm", "video/webm", new byte[]{1, 2, 3});

        var response = controller.subirVideoConsentimiento(7L, video);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        verify(storage).storeDocument(any(), eq("7/VIDEO_CONSENT.webm"));
    }
}