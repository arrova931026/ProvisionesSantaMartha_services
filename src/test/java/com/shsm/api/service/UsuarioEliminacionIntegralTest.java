package com.shsm.api.service;

import com.shsm.api.entity.Persona;
import com.shsm.api.entity.Usuario;
import com.shsm.api.entity.catalog.Role;
import com.shsm.api.exception.BusinessException;
import com.shsm.api.repository.AuditoriaRepository;
import com.shsm.api.repository.DocumentoRepository;
import com.shsm.api.repository.EliminacionUsuarioRepository;
import com.shsm.api.repository.PagoRepository;
import com.shsm.api.repository.PersonaRepository;
import com.shsm.api.repository.TokenSesionRepository;
import com.shsm.api.repository.UsuarioRepository;
import com.shsm.api.service.impl.UsuarioServiceImpl;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class UsuarioEliminacionIntegralTest {
    private final UsuarioRepository usuarios = mock(UsuarioRepository.class);
    private final PersonaRepository personas = mock(PersonaRepository.class);
    private final TokenSesionRepository tokens = mock(TokenSesionRepository.class);
    private final EliminacionUsuarioRepository eliminacion = mock(EliminacionUsuarioRepository.class);
    private final LocalFileStorageService storage = mock(LocalFileStorageService.class);
    private final UsuarioServiceImpl servicio = new UsuarioServiceImpl(
            usuarios, tokens, personas, mock(DocumentoRepository.class), mock(PagoRepository.class),
            mock(AuditoriaRepository.class), storage, eliminacion);

    @AfterEach
    void limpiarSincronizacion() {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.clearSynchronization();
        }
    }

    @Test
    void eliminaDatosYArchivosNoCompartidosSoloDespuesDelCommit() {
        Persona persona = persona();
        persona.setFotoUrl("/profile_pictures/PERFIL.jpg");
        Usuario usuario = usuario(persona, "CLIENTE");
        when(usuarios.findById(34L)).thenReturn(Optional.of(usuario));
        when(eliminacion.rutasRelacionadas(12L)).thenReturn(List.of("/docs/12/INE.jpg", "/docs/12/COMPARTIDO.pdf"));
        when(eliminacion.rutaEnUso("/docs/12/COMPARTIDO.pdf")).thenReturn(true);
        TransactionSynchronizationManager.initSynchronization();

        servicio.eliminarConRegistros(34L, "admin");

        verify(eliminacion).eliminarDependencias(34L, 12L);
        verify(usuarios).delete(usuario);
        verify(personas).delete(persona);
        verify(storage, never()).deleteDocument("/docs/12/INE.jpg");
        for (TransactionSynchronization sincronizacion : TransactionSynchronizationManager.getSynchronizations()) {
            sincronizacion.afterCommit();
        }
        verify(storage).deleteDocument("/docs/12/INE.jpg");
        verify(storage, never()).deleteDocument("/docs/12/COMPARTIDO.pdf");
        verify(storage).deleteProfilePicture("PERFIL.jpg");
    }

    @Test
    void rechazaPersonasConOtraCuentaAntesDeEliminarDatos() {
        when(usuarios.findById(34L)).thenReturn(Optional.of(usuario(persona(), "CLIENTE")));
        when(usuarios.existsByPersonaIdAndIdNot(12L, 34L)).thenReturn(true);

        assertThrows(BusinessException.class, () -> servicio.eliminarConRegistros(34L, "admin"));

        verify(eliminacion, never()).eliminarDependencias(34L, 12L);
    }

    @Test
    void rechazaCuentasQueNoSonClientes() {
        when(usuarios.findById(34L)).thenReturn(Optional.of(usuario(persona(), "ADMIN")));

        assertThrows(BusinessException.class, () -> servicio.eliminarConRegistros(34L, "admin"));

        verify(eliminacion, never()).eliminarDependencias(34L, 12L);
    }

    @Test
    void rechazaEliminarLaCuentaDeLaSesionActual() {
        Usuario cliente = usuario(persona(), "CLIENTE");
        cliente.setUsername("cliente");
        when(usuarios.findById(34L)).thenReturn(Optional.of(cliente));

        assertThrows(BusinessException.class, () -> servicio.eliminarConRegistros(34L, "cliente"));

        verify(usuarios, never()).delete(cliente);
        verify(eliminacion, never()).eliminarDependencias(34L, 12L);
    }

    @Test
    void desactivaPersonaSinCuentaConservandoSuHistorial() {
        Persona sesion = persona();
        sesion.setId(1L);
        Persona cliente = persona();
        cliente.setId(15L);
        Usuario admin = usuario(sesion, "ADMIN");
        admin.setUsername("admin");
        when(usuarios.findByUsername("admin")).thenReturn(Optional.of(admin));
        when(personas.findById(15L)).thenReturn(Optional.of(cliente));
        when(usuarios.findByPersonaId(15L)).thenReturn(Optional.empty());

        servicio.eliminarCliente(15L, "admin");

        org.junit.jupiter.api.Assertions.assertNotNull(cliente.getDeletedAt());
        org.junit.jupiter.api.Assertions.assertFalse(cliente.getActivo());
        verify(personas).save(cliente);
        verify(eliminacion, never()).eliminarDependencias(34L, 15L);
    }

    @Test
    void bajaExistenteRevocaLosRefreshTokensDelUsuarioCorrecto() {
        when(usuarios.findById(34L)).thenReturn(Optional.of(usuario(persona(), "CLIENTE")));

        servicio.darDeBaja(34L);

        verify(tokens).revocarRefreshesDeUsuario(34L);
        verify(tokens, never()).deleteById(34L);
    }

    @Test
    void bajaAgenteRevocaTokensYConservaLaPersona() {
        Persona persona = persona();
        Usuario agente = usuario(persona, "AGENTE");
        when(usuarios.findById(34L)).thenReturn(Optional.of(agente));

        servicio.darDeBajaAgente(34L, "admin");

        verify(tokens).revocarRefreshesDeUsuario(34L);
        verify(usuarios).save(agente);
        verify(personas).save(persona);
        org.junit.jupiter.api.Assertions.assertFalse(agente.getActivo());
        org.junit.jupiter.api.Assertions.assertNotNull(agente.getDeletedAt());
    }

    @Test
    void rechazaDarDeBajaUsuariosQueNoSonAgentes() {
        Usuario cliente = usuario(persona(), "CLIENTE");
        when(usuarios.findById(34L)).thenReturn(Optional.of(cliente));

        assertThrows(BusinessException.class, () -> servicio.darDeBajaAgente(34L, "admin"));

        verify(tokens, never()).revocarRefreshesDeUsuario(34L);
        verify(usuarios, never()).save(cliente);
    }

    @Test
    void rechazaDarDeBajaAlAgenteDeLaSesionActual() {
        Usuario agente = usuario(persona(), "AGENTE");
        agente.setUsername("agente");
        when(usuarios.findById(34L)).thenReturn(Optional.of(agente));

        assertThrows(BusinessException.class, () -> servicio.darDeBajaAgente(34L, "agente"));

        verify(tokens, never()).revocarRefreshesDeUsuario(34L);
        verify(usuarios, never()).save(agente);
    }

    private Persona persona() {
        Persona persona = new Persona();
        persona.setId(12L);
        return persona;
    }

    private Usuario usuario(Persona persona, String clave) {
        Role rol = new Role();
        rol.setClave(clave);
        Usuario usuario = new Usuario();
        usuario.setId(34L);
        usuario.setPersona(persona);
        usuario.setRol(rol);
        return usuario;
    }
}