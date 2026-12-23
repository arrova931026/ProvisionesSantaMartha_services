package com.shsm.api.controller;

import com.shsm.api.entity.Documento;
import com.shsm.api.entity.Persona;
import com.shsm.api.entity.catalog.TipoDocumento;
import com.shsm.api.exception.BusinessException;
import com.shsm.api.exception.ResourceNotFoundException;
import com.shsm.api.repository.DocumentoRepository;
import com.shsm.api.repository.PersonaRepository;
import com.shsm.api.repository.TipoDocumentoRepository;
import com.shsm.api.service.LocalFileStorageService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Slf4j
@RestController
@RequestMapping("/documentos")
@RequiredArgsConstructor
public class DocumentoController {

    private final DocumentoRepository      documentoRepository;
    private final PersonaRepository        personaRepository;
    private final TipoDocumentoRepository  tipoDocumentoRepository;
    private final LocalFileStorageService  fileStorageService;

    private static final Set<String> TIPOS_REQUERIDOS = Set.of("INE", "CURP", "COMPROBANTE_DOM", "ACTA_NAC", "RFC");
    private static final Set<String> MIME_PERMITIDOS = Set.of(
            "image/jpeg", "image/jpg", "image/png", "image/webp", "application/pdf"
    );

    @PostMapping("/persona/{personaId}/ine")
    @PreAuthorize("@acceso.puedeVerPersona(#personaId)")
    public ResponseEntity<Map<String, Object>> subirIne(
            @PathVariable Long personaId,
            @RequestParam("anverso") MultipartFile anverso,
            @RequestParam("reverso") MultipartFile reverso) throws IOException {

        Persona persona = personaRepository.findById(personaId)
                .orElseThrow(() -> new ResourceNotFoundException("Persona", personaId));
        TipoDocumento tipo = tipoDocumentoRepository.findByClave("INE")
                .orElseThrow(() -> new BusinessException("Tipo de documento inválido: INE"));
        String mimeAnverso = anverso.getContentType();
        String mimeReverso = reverso.getContentType();
        if (!MIME_PERMITIDOS.contains(String.valueOf(mimeAnverso).toLowerCase())
                || !MIME_PERMITIDOS.contains(String.valueOf(mimeReverso).toLowerCase())
                || "application/pdf".equalsIgnoreCase(mimeAnverso)
                || "application/pdf".equalsIgnoreCase(mimeReverso)) {
            return ResponseEntity.badRequest().body(Map.of(
                    "error", "El anverso y el reverso deben ser imágenes JPG, PNG o WEBP."));
        }
        String extensionAnverso = resolverExtension(mimeAnverso, anverso.getOriginalFilename());
        String extensionReverso = resolverExtension(mimeReverso, reverso.getOriginalFilename());
        String rutaAnverso = personaId + "/INE." + extensionAnverso;
        String rutaReverso = personaId + "/INE_REVERSO." + extensionReverso;
        String urlAnverso = fileStorageService.storeDocument(anverso.getInputStream(), rutaAnverso);
        String urlReverso;
        try {
            urlReverso = fileStorageService.storeDocument(reverso.getInputStream(), rutaReverso);
        } catch (IOException exception) {
            fileStorageService.deleteDocument(rutaAnverso);
            throw exception;
        }

        Documento documento = new Documento();
        documento.setPersona(persona);
        documento.setTipo(tipo);
        documento.setNombreArchivo("INE." + extensionAnverso);
        documento.setRutaAlmacenamiento(urlAnverso);
        documento.setMimeType(mimeAnverso);
        documento.setTamanoBytes(anverso.getSize());
        documentoRepository.save(documento);

        documentoRepository.findByPersonaIdAndActivoTrue(personaId).stream()
                .filter(existente -> existente.getTipo().getClave().equals("INE")
                        && !existente.getId().equals(documento.getId()))
                .forEach(existente -> {
                    existente.setActivo(false);
                    documentoRepository.save(existente);
                });
        for (String extension : List.of("jpg", "jpeg", "png", "webp", "pdf")) {
            if (!extension.equals(extensionAnverso)) {
                fileStorageService.deleteDocument(personaId + "/INE." + extension);
            }
            if (!extension.equals(extensionReverso)) {
                fileStorageService.deleteDocument(personaId + "/INE_REVERSO." + extension);
            }
        }

        log.info("INE completa subida para persona {}: anverso={}, reverso={}", personaId, urlAnverso, urlReverso);
        return ResponseEntity.ok(Map.of(
                "clave", "INE",
                "nombre", tipo.getNombre(),
                "url", urlAnverso,
                "urlReverso", urlReverso
        ));
    }

    /** Subir o reemplazar un documento para una persona. */
    @PostMapping("/persona/{personaId}")
    @PreAuthorize("@acceso.puedeVerPersona(#personaId)")
    public ResponseEntity<Map<String, Object>> subir(
            @PathVariable Long personaId,
            @RequestParam String clave,
            @RequestParam("archivo") MultipartFile archivo) throws IOException {

        Persona persona = personaRepository.findById(personaId)
                .orElseThrow(() -> new ResourceNotFoundException("Persona", personaId));

        TipoDocumento tipo = tipoDocumentoRepository.findByClave(clave.toUpperCase())
                .orElseThrow(() -> new BusinessException("Tipo de documento inválido: " + clave));

        String mime = archivo.getContentType();
        if (mime == null || !MIME_PERMITIDOS.contains(mime.toLowerCase())) {
            return ResponseEntity.badRequest()
                    .body(Map.of("error", "Formato no permitido. Use JPG, PNG, WEBP o PDF."));
        }

        String ext = resolverExtension(mime, archivo.getOriginalFilename());
        String relativePath = personaId + "/" + clave.toUpperCase() + "." + ext;

        // 1) Guardar el archivo nuevo PRIMERO — si falla, el documento anterior queda intacto
        String url = fileStorageService.storeDocument(archivo.getInputStream(), relativePath);

        // 2) Persistir el registro en BD
        String nombreArchivo = clave.toUpperCase() + "." + ext;
        Documento doc = new Documento();
        doc.setPersona(persona);
        doc.setTipo(tipo);
        doc.setNombreArchivo(nombreArchivo);
        doc.setRutaAlmacenamiento(url);
        doc.setMimeType(mime);
        doc.setTamanoBytes(archivo.getSize());
        documentoRepository.save(doc);

        // 3) Solo si lo anterior tuvo éxito: desactivar versiones previas y limpiar archivos viejos
        List<Documento> existentes = documentoRepository.findByPersonaIdAndActivoTrue(personaId)
                .stream()
                .filter(d -> d.getTipo().getClave().equals(clave.toUpperCase()) && !d.getId().equals(doc.getId()))
                .toList();
        existentes.forEach(d -> { d.setActivo(false); documentoRepository.save(d); });
        for (String e : List.of("jpg","jpeg","png","webp","pdf")) {
            if (!e.equals(ext)) {
                fileStorageService.deleteDocument(personaId + "/" + clave.toUpperCase() + "." + e);
            }
        }
        if ("INE".equalsIgnoreCase(clave)) {
            for (String extension : List.of("jpg", "jpeg", "png", "webp")) {
                fileStorageService.deleteDocument(personaId + "/INE_REVERSO." + extension);
            }
        }

        log.info("Documento {} subido para persona {} → {}", clave, personaId, url);
        return ResponseEntity.ok(Map.of(
                "clave",  clave.toUpperCase(),
                "nombre", tipo.getNombre(),
                "url",    url
        ));
    }

    /** Lista los documentos subidos de una persona. */
    @GetMapping("/persona/{personaId}")
    public ResponseEntity<List<Map<String, Object>>> listar(@PathVariable Long personaId) {
        List<Map<String, Object>> docs = documentoRepository.findByPersonaIdAndActivoTrue(personaId)
                .stream()
                .map(d -> Map.<String, Object>of(
                        "id",     d.getId(),
                        "clave",  d.getTipo().getClave(),
                        "nombre", d.getTipo().getNombre(),
                        "url",    d.getRutaAlmacenamiento(),
                        "mime",   d.getMimeType() != null ? d.getMimeType() : ""
                ))
                .toList();
        return ResponseEntity.ok(docs);
    }

    /** Indica qué tipos requeridos faltan para crear contrato. */
    @GetMapping("/persona/{personaId}/pendientes")
    public ResponseEntity<Map<String, Object>> pendientes(@PathVariable Long personaId) {
        Set<String> subidos = documentoRepository.findByPersonaIdAndActivoTrue(personaId)
                .stream()
                .map(d -> d.getTipo().getClave())
                .collect(java.util.stream.Collectors.toSet());

        List<String> faltantes = TIPOS_REQUERIDOS.stream()
                .filter(t -> !subidos.contains(t))
                .sorted()
                .toList();

        return ResponseEntity.ok(Map.of(
                "completo",  faltantes.isEmpty(),
                "faltantes", faltantes
        ));
    }

    // ── Helpers ──────────────────────────────────────────────────────────────

    private String resolverExtension(String mime, String originalName) {
        if ("application/pdf".equals(mime)) return "pdf";
        if ("image/png".equals(mime))       return "png";
        if ("image/webp".equals(mime))      return "webp";
        if (originalName != null && originalName.toLowerCase().endsWith(".jpeg")) return "jpeg";
        return "jpg";
    }

    /** Guarda el video de consentimiento de una persona en docs/{personaId}/. */
    @PostMapping("/persona/{personaId}/video-consentimiento")
    public ResponseEntity<Map<String, Object>> subirVideoConsentimiento(
            @PathVariable Long personaId,
            @RequestParam("video") MultipartFile video) throws IOException {

        if (!personaRepository.existsById(personaId)) {
            throw new ResourceNotFoundException("Persona", personaId);
        }

        String mime = video.getContentType() != null ? video.getContentType().toLowerCase() : "";
        String fn   = video.getOriginalFilename() != null ? video.getOriginalFilename().toLowerCase() : "";
        boolean esVideo = mime.startsWith("video/") || mime.equals("application/octet-stream")
                       || fn.endsWith(".webm") || fn.endsWith(".mp4") || fn.endsWith(".ogv");
        if (!esVideo) {
            return ResponseEntity.badRequest()
                    .body(Map.of("error", "Formato de video no permitido."));
        }

        String ext = (mime.contains("mp4") || fn.endsWith(".mp4")) ? "mp4"
                   : (mime.contains("ogg") || fn.endsWith(".ogv"))  ? "ogv"
                   : "webm";

        // Eliminar video previo (todas las extensiones)
        for (String e : List.of("webm", "mp4", "ogv")) {
            fileStorageService.deleteDocument(personaId + "/VIDEO_CONSENT." + e);
        }

        String nombre = "VIDEO_CONSENT." + ext;
        String url = fileStorageService.storeDocument(video.getInputStream(), personaId + "/" + nombre);

        log.info("Video de consentimiento guardado para persona {} → {}", personaId, url);
        return ResponseEntity.ok(Map.of("url", url));
    }

    /** Elimina (desactiva) todos los documentos activos de un tipo para una persona. */
    @DeleteMapping("/persona/{personaId}/clave/{clave}")
    public ResponseEntity<Void> eliminar(
            @PathVariable Long personaId,
            @PathVariable String clave) {

        if (!personaRepository.existsById(personaId)) {
            throw new ResourceNotFoundException("Persona", personaId);
        }

        List<Documento> docs = documentoRepository.findByPersonaIdAndActivoTrue(personaId)
                .stream()
                .filter(d -> d.getTipo().getClave().equals(clave.toUpperCase()))
                .toList();

        if (docs.isEmpty()) {
            throw new ResourceNotFoundException("Documento " + clave.toUpperCase(), personaId);
        }

        docs.forEach(d -> {
            d.setActivo(false);
            fileStorageService.deleteDocument(d.getRutaAlmacenamiento());
            documentoRepository.save(d);
        });
        if ("INE".equalsIgnoreCase(clave)) {
            for (String extension : List.of("jpg", "jpeg", "png", "webp")) {
                fileStorageService.deleteDocument(personaId + "/INE_REVERSO." + extension);
            }
        }

        log.info("Documento {} eliminado para persona {}", clave.toUpperCase(), personaId);
        return ResponseEntity.noContent().build();
    }
}
