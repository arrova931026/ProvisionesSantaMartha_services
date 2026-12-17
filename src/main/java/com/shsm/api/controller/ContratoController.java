package com.shsm.api.controller;

import com.shsm.api.dto.contrato.BeneficiarioRequest;
import com.shsm.api.dto.contrato.BeneficiarioResponse;
import com.shsm.api.dto.contrato.ContratoRequest;
import com.shsm.api.dto.contrato.ContratoResponse;
import com.shsm.api.service.ContratoService;
import com.shsm.api.service.PdfContratoService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import java.io.IOException;
import java.util.UUID;

import com.shsm.api.repository.ContratoRepository;
import com.shsm.api.service.LocalFileStorageService;
import com.shsm.api.service.impl.DocxContratoService;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.ContentDisposition;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/contratos")
@RequiredArgsConstructor
public class ContratoController {

    private final ContratoService contratoService;
    private final PdfContratoService pdfContratoService;
    private final DocxContratoService docxContratoService;
    private final ContratoRepository contratoRepository;
    private final LocalFileStorageService storageService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'AGENTE')")
    public ResponseEntity<Page<ContratoResponse>> listar(
            @RequestParam(required = false) String estado,
            @PageableDefault(size = 20, sort = "createdAt") Pageable pageable) {
        return ResponseEntity.ok(contratoService.listar(estado, pageable));
    }

    @GetMapping("/{id}")
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<ContratoResponse> obtener(@PathVariable Long id) {
        return ResponseEntity.ok(contratoService.obtener(id));
    }

    @GetMapping("/persona/{personaId}")
    @PreAuthorize("@acceso.puedeVerPersona(#personaId)")
    public ResponseEntity<List<ContratoResponse>> listarPorPersona(@PathVariable Long personaId) {
        return ResponseEntity.ok(contratoService.listarPorPersona(personaId));
    }

    @GetMapping("/{id}/beneficiarios")
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<List<BeneficiarioResponse>> listarBeneficiarios(@PathVariable Long id) {
        return ResponseEntity.ok(contratoService.listarBeneficiariosDeContrato(id));
    }

    @PostMapping(value = "/{id}/beneficiarios/foto", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<Map<String, String>> subirFotoBeneficiarioMascota(
            @PathVariable Long id,
            @RequestParam("foto") MultipartFile foto) throws IOException {
        String original = foto.getOriginalFilename() != null
                ? foto.getOriginalFilename().toLowerCase() : "";
        if (!original.endsWith(".jpg") && !original.endsWith(".jpeg") && !original.endsWith(".png")) {
            return ResponseEntity.badRequest().body(Map.of("error", "Solo se permiten archivos JPG, JPEG y PNG."));
        }
        String ext = original.endsWith(".png") ? "png" : "jpg";
        String relativePath = id + "/beneficiarios/mascota-" + UUID.randomUUID() + "." + ext;
        String url = storageService.storeDocument(foto.getInputStream(), relativePath);
        return ResponseEntity.ok(Map.of("url", url));
    }

    @PostMapping("/{id}/beneficiarios")
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<BeneficiarioResponse> agregarBeneficiario(
            @PathVariable Long id,
            @Valid @RequestBody BeneficiarioRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(contratoService.agregarBeneficiario(id, request));
    }

    @PutMapping("/{id}/beneficiarios/{beneficiarioId}")
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<BeneficiarioResponse> actualizarBeneficiario(
            @PathVariable Long id,
            @PathVariable Long beneficiarioId,
            @Valid @RequestBody BeneficiarioRequest request) {
        return ResponseEntity.ok(contratoService.actualizarBeneficiario(id, beneficiarioId, request));
    }

    @DeleteMapping("/{id}/beneficiarios/{beneficiarioId}")
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<Void> eliminarBeneficiario(
            @PathVariable Long id,
            @PathVariable Long beneficiarioId) {
        contratoService.eliminarBeneficiario(id, beneficiarioId);
        return ResponseEntity.noContent().build();
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'AGENTE', 'CLIENTE') and @acceso.puedeVerPersona(#request.personaId())")
    public ResponseEntity<ContratoResponse> crear(@Valid @RequestBody ContratoRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(contratoService.crear(request));
    }

    @PatchMapping("/{id}/estado")
    @PreAuthorize("hasAnyRole('ADMIN', 'AGENTE')")
    public ResponseEntity<ContratoResponse> actualizarEstado(
            @PathVariable Long id,
            @RequestParam String clave) {
        return ResponseEntity.ok(contratoService.actualizarEstado(id, clave));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Void> cancelar(@PathVariable Long id) {
        contratoService.cancelar(id);
        return ResponseEntity.noContent().build();
    }

    /** Descarga el PDF del contrato. */
    @GetMapping("/{id}/pdf")
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<byte[]> descargarPdf(@PathVariable Long id) {
        byte[] pdf = pdfContratoService.generarPdf(id);
        ContratoResponse c = contratoService.obtener(id);
        return ResponseEntity.ok()
                .contentType(MediaType.APPLICATION_PDF)
                .header(HttpHeaders.CONTENT_DISPOSITION,
                        "attachment; filename=\"Contrato_" + c.numeroContrato() + ".pdf\"")
                .body(pdf);
    }

    /** Descarga pública (vía QR) del video de consentimiento; protegida con firma HMAC. */
    @GetMapping("/{id}/video-consentimiento")
    public ResponseEntity<Resource> descargarVideo(@PathVariable Long id, @RequestParam String firma) {
        Long personaId = contratoRepository.findById(id)
                .filter(ct -> ct.getDeletedAt() == null)
                .map(ct -> ct.getPersona().getId())
                .orElse(null);
        if (personaId == null || !docxContratoService.firmaValida(personaId, firma)) {
            return ResponseEntity.notFound().build();
        }
        Path video = storageService.findVideoConsent(personaId).orElse(null);
        if (video == null) return ResponseEntity.notFound().build();
        String nombre = video.getFileName().toString();
        String tipo = nombre.endsWith(".mp4") ? "video/mp4"
                : nombre.endsWith(".ogv") ? "video/ogg" : "video/webm";
        try {
            return ResponseEntity.ok()
                    .contentType(MediaType.parseMediaType(tipo))
                    .contentLength(Files.size(video))
                    .header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.attachment()
                            .filename("Consentimiento_" + id + nombre.substring(nombre.lastIndexOf('.'))).build().toString())
                    .body(new FileSystemResource(video));
        } catch (java.io.IOException e) {
            return ResponseEntity.notFound().build();
        }
    }

    /** Envía el PDF del contrato por correo al titular. */
    @PostMapping("/{id}/enviar-pdf")
    @PreAuthorize("@acceso.puedeVerContrato(#id)")
    public ResponseEntity<Map<String, String>> enviarPdf(@PathVariable Long id) {
        pdfContratoService.enviarPorCorreo(id);
        return ResponseEntity.ok(Map.of("mensaje", "PDF enviado al correo del titular."));
    }

    /** Verifica la elegibilidad de edad de una persona para contratar. */
    @GetMapping("/elegibilidad/{personaId}")
    @PreAuthorize("@acceso.puedeVerPersona(#personaId)")
    public ResponseEntity<Map<String, String>> verificarElegibilidad(@PathVariable Long personaId) {
        contratoService.validarElegibilidadEdad(personaId);
        return ResponseEntity.ok(Map.of("elegible", "true"));
    }
}
