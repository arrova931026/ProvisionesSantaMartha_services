package com.shsm.api.service.impl;

import com.shsm.api.dto.usuario.UsuarioResponse;
import com.shsm.api.entity.Persona;
import com.shsm.api.entity.Usuario;
import com.shsm.api.exception.BusinessException;
import com.shsm.api.exception.ResourceNotFoundException;
import com.shsm.api.repository.AuditoriaRepository;
import com.shsm.api.repository.DocumentoRepository;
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
import java.util.List;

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
        tokenSesionRepository.deleteById(id);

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
}
