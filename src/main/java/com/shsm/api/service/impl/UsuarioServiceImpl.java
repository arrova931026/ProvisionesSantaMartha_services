package com.shsm.api.service.impl;

import com.shsm.api.dto.usuario.UsuarioResponse;
import com.shsm.api.entity.Persona;
import com.shsm.api.entity.Usuario;
import com.shsm.api.exception.BusinessException;
import com.shsm.api.exception.ResourceNotFoundException;
import com.shsm.api.repository.AuditoriaRepository;
import com.shsm.api.repository.DocumentoRepository;
import com.shsm.api.repository.EliminacionUsuarioRepository;
import com.shsm.api.repository.PagoRepository;
import com.shsm.api.repository.PersonaRepository;
import com.shsm.api.repository.TokenSesionRepository;
import com.shsm.api.repository.UsuarioRepository;
import com.shsm.api.service.LocalFileStorageService;
import com.shsm.api.service.UsuarioService;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;

@Service
@RequiredArgsConstructor
public class UsuarioServiceImpl implements UsuarioService {

    private final UsuarioRepository usuarioRepository;
    private final TokenSesionRepository tokenSesionRepository;
    private final PersonaRepository personaRepository;
    private final DocumentoRepository documentoRepository;
    private final PagoRepository pagoRepository;
    private final AuditoriaRepository auditoriaRepository;
    private final LocalFileStorageService fileStorageService;
    private final EliminacionUsuarioRepository eliminacionUsuarioRepository;

    @Override
    @Transactional(readOnly = true)
    public Page<UsuarioResponse> listar(String q, Pageable pageable) {
        return usuarioRepository.buscarActivos(q, pageable)
                .map(UsuarioResponse::from);
    }

    @Override
    @Transactional
    public void darDeBaja(Long id) {
        Usuario usuario = usuarioRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Usuario no encontrado con id: " + id));

        if (usuario.getDeletedAt() != null) {
            throw new BusinessException("El usuario ya fue dado de baja");
        }

        // Invalidar todos los tokens activos del usuario
        tokenSesionRepository.revocarRefreshesDeUsuario(id);

        OffsetDateTime ahora = OffsetDateTime.now();

        // Soft delete del usuario
        usuario.setDeletedAt(ahora);
        usuario.setActivo(false);
        usuarioRepository.save(usuario);

        // Soft delete de la persona asociada para liberar correo/CURP
        Persona persona = usuario.getPersona();
        if (persona != null && persona.getDeletedAt() == null) {
            persona.setDeletedAt(ahora);
            persona.setActivo(false);
            personaRepository.save(persona);
        }
    }

    @Override
    @Transactional
    public void darDeBajaAgente(Long id, String usernameSolicitante) {
        Usuario usuario = usuarioRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Usuario no encontrado con id: " + id));
        if (!"AGENTE".equals(usuario.getRol().getClave())) {
            throw new BusinessException("Solo se pueden dar de baja cuentas de agentes desde el panel.");
        }
        if (usernameSolicitante.equals(usuario.getUsername())) {
            throw new BusinessException("No se puede dar de baja la cuenta de la sesión actual.");
        }
        darDeBaja(id);
    }

    @Override
    @Transactional
    public void eliminarPermanentemente(Long id) {
        Usuario usuario = usuarioRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Usuario no encontrado con id: " + id));
        Persona persona = usuario.getPersona();
        Long personaId = persona.getId();

        if (personaRepository.tieneReferenciasDeNegocio(personaId)) {
            throw new BusinessException(
                    "No se puede eliminar permanentemente: la persona tiene contratos, beneficiarios o registros de empleado asociados. Use la baja lógica para conservar el historial.");
        }
        if (usuarioRepository.existsByPersonaIdAndIdNot(personaId, id)) {
            throw new BusinessException(
                    "No se puede eliminar permanentemente: la persona está asociada a otra cuenta de usuario.");
        }

        List<String> rutasDocumentos = documentoRepository.findByPersonaId(personaId).stream()
                .map(documento -> documento.getRutaAlmacenamiento())
                .toList();
        String fotoUrl = persona.getFotoUrl();
        String fotoNombre = fotoUrl == null || fotoUrl.isBlank()
                ? null
                : fotoUrl.substring(fotoUrl.lastIndexOf('/') + 1);

        documentoRepository.deleteAll(documentoRepository.findByPersonaId(personaId));
        documentoRepository.flush();
        pagoRepository.desvincularRegistrador(id);
        auditoriaRepository.desvincularUsuario(id);
        usuarioRepository.delete(usuario);
        usuarioRepository.flush();
        personaRepository.delete(persona);
        personaRepository.flush();

        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                rutasDocumentos.forEach(fileStorageService::deleteDocument);
                if (fotoNombre != null) {
                    fileStorageService.deleteProfilePicture(fotoNombre);
                }
            }
        });
    }

    @Override
    @Transactional
    public void eliminarConRegistros(Long id, String usernameSolicitante) {
        Usuario usuario = usuarioRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Usuario no encontrado con id: " + id));
        if (!"CLIENTE".equals(usuario.getRol().getClave())) {
            throw new BusinessException("Solo se pueden eliminar cuentas de clientes desde el panel.");
        }
        if (usernameSolicitante.equals(usuario.getUsername())) {
            throw new BusinessException("No se puede eliminar la cuenta de la sesión actual.");
        }
        Persona persona = usuario.getPersona();
        Long personaId = persona.getId();
        if (usuarioRepository.existsByPersonaIdAndIdNot(personaId, id)) {
            throw new BusinessException("La persona tiene otra cuenta asociada. No se pueden eliminar sus datos.");
        }

        List<String> rutas = new ArrayList<>(eliminacionUsuarioRepository.rutasRelacionadas(personaId));
        for (String extension : List.of("jpg", "jpeg", "png", "webp")) {
            rutas.add("/docs/" + personaId + "/INE_REVERSO." + extension);
        }
        for (String extension : List.of("webm", "mp4", "ogv")) {
            rutas.add("/docs/" + personaId + "/VIDEO_CONSENT." + extension);
        }
        String fotoUrl = persona.getFotoUrl();
        eliminacionUsuarioRepository.eliminarDependencias(id, personaId);
        List<String> rutasSinReferencias = rutas.stream()
                .filter(ruta -> ruta != null && ruta.startsWith("/docs/"))
                .distinct()
                .filter(ruta -> !eliminacionUsuarioRepository.rutaEnUso(ruta))
                .toList();
        boolean eliminarFoto = fotoUrl != null && fotoUrl.startsWith("/profile_pictures/")
                && !eliminacionUsuarioRepository.fotoEnUso(fotoUrl, personaId);
        usuarioRepository.delete(usuario);
        usuarioRepository.flush();
        personaRepository.delete(persona);
        personaRepository.flush();

        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                rutasSinReferencias.forEach(fileStorageService::deleteDocument);
                if (eliminarFoto && fotoUrl != null) {
                    fileStorageService.deleteProfilePicture(fotoUrl.substring("/profile_pictures/".length()));
                }
            }
        });
    }

    @Override
    @Transactional
    public void eliminarCliente(Long personaId, String usernameSolicitante) {
        Long personaSesionId = usuarioRepository.findByUsername(usernameSolicitante)
                .map(usuario -> usuario.getPersona().getId())
                .orElseThrow(() -> new ResourceNotFoundException(
                        "No se encontró el usuario de la sesión actual."));
        if (Objects.equals(personaId, personaSesionId)) {
            throw new BusinessException("No se puede eliminar la cuenta de la sesión actual.");
        }

        Persona persona = personaRepository.findById(personaId)
                .orElseThrow(() -> new ResourceNotFoundException("Persona", personaId));
        if (persona.getDeletedAt() != null || !Boolean.TRUE.equals(persona.getActivo())) {
            throw new BusinessException("El cliente ya no está activo.");
        }

        Usuario usuario = usuarioRepository.findByPersonaId(personaId).orElse(null);
        if (usuario != null) {
            if (!"CLIENTE".equals(usuario.getRol().getClave())) {
                throw new BusinessException("Solo se pueden eliminar clientes desde el panel.");
            }
            eliminarConRegistros(usuario.getId(), usernameSolicitante);
            return;
        }

        persona.setDeletedAt(OffsetDateTime.now());
        persona.setActivo(false);
        personaRepository.save(persona);
    }
}
