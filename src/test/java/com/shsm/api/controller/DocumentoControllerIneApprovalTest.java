package com.shsm.api.controller;

import com.shsm.api.entity.Persona;
import com.shsm.api.entity.catalog.TipoDocumento;
import com.shsm.api.repository.DocumentoRepository;
import com.shsm.api.repository.PersonaRepository;
import com.shsm.api.repository.TipoDocumentoRepository;
import com.shsm.api.service.IneOcrService;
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
    private final IneOcrService ineOcrService = mock(IneOcrService.class);
    private final DocumentoController controller = new DocumentoController(
            documentos, personas, tipos, storage, ineOcrService);

    @Test
    void noAlmacenaIneSinTokenDeClasificacionAprobado() throws Exception {
        when(personas.findById(7L)).thenReturn(Optional.of(new Persona()));
        when(tipos.findByClave("INE")).thenReturn(Optional.of(new TipoDocumento()));
        MockMultipartFile file = new MockMultipartFile("archivo", "front.jpg", "image/jpeg", new byte[]{1, 2, 3});

        var response = controller.subir(7L, "INE", file, null);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.UNPROCESSABLE_ENTITY);
        verifyNoInteractions(storage, documentos);
    }
}