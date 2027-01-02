package com.shsm.api.controller;

import com.shsm.api.dto.panel.ClienteResumenResponse;
import com.shsm.api.entity.Persona;
import com.shsm.api.entity.Usuario;
import com.shsm.api.entity.catalog.Role;
import com.shsm.api.repository.BeneficiarioRepository;
import com.shsm.api.repository.CobroProgramadoRepository;
import com.shsm.api.repository.ContratoRepository;
import com.shsm.api.repository.PagoRepository;
import com.shsm.api.repository.PersonaRepository;
import com.shsm.api.repository.ServicioFunerarioRepository;
import com.shsm.api.repository.UsuarioRepository;
import com.shsm.api.service.ContratoService;
import com.shsm.api.service.UsuarioService;
import org.junit.jupiter.api.Test;
import org.springframework.security.core.userdetails.User;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class PanelControllerClientesTest {
    @Test
    void incluyeElUsuarioAsociadoSinConfundirloConLaPersona() {
        PersonaRepository personas = mock(PersonaRepository.class);
        UsuarioRepository usuarios = mock(UsuarioRepository.class);
        ContratoRepository contratos = mock(ContratoRepository.class);
        UsuarioService usuarioService = mock(UsuarioService.class);
        Persona conCuenta = new Persona();
        conCuenta.setId(12L);
        conCuenta.setNombre("Cliente");
        conCuenta.setApPaterno("Prueba");
        Persona sinCuenta = new Persona();
        sinCuenta.setId(13L);
        sinCuenta.setNombre("Persona");
        sinCuenta.setApPaterno("Prueba");
        Persona agente = new Persona();
        agente.setId(14L);
        agente.setNombre("Agente");
        agente.setApPaterno("Prueba");
        Persona personaSesion = new Persona();
        personaSesion.setId(11L);
        personaSesion.setActivo(true);
        Usuario usuarioSesion = new Usuario();
        usuarioSesion.setPersona(personaSesion);
        when(usuarios.findByUsername("admin")).thenReturn(Optional.of(usuarioSesion));
        conCuenta.setActivo(true);
        sinCuenta.setActivo(true);
        when(personas.findAll()).thenReturn(List.of(personaSesion, conCuenta, sinCuenta, agente));
        when(usuarios.buscarPersonaIdsConRolNoCliente(List.of(12L, 13L, 14L))).thenReturn(List.of(14L));
        when(usuarios.buscarIdsClientesPorPersona(List.of(12L, 13L)))
                .thenReturn(List.<Object[]>of(new Object[]{12L, 34L}));
        when(contratos.findVigentesByPersonaId(12L)).thenReturn(List.of());
        when(contratos.findVigentesByPersonaId(13L)).thenReturn(List.of());
        PanelController controller = new PanelController(
                mock(PagoRepository.class), contratos, mock(CobroProgramadoRepository.class),
                mock(ServicioFunerarioRepository.class), personas, mock(BeneficiarioRepository.class),
                usuarios, mock(ContratoService.class), usuarioService);

        List<ClienteResumenResponse> clientes = controller.clientes(
                null, User.withUsername("admin").password("").roles("ADMIN").build()).getBody();

        assertEquals(2, clientes.size());
        assertEquals(12L, clientes.get(0).personaId());
        assertEquals(34L, clientes.get(0).usuarioId());
        assertEquals(13L, clientes.get(1).personaId());
        assertNull(clientes.get(1).usuarioId());
    }

    @Test
    void delegaLaEliminacionDeClienteConLaSesionAutenticada() {
        UsuarioService usuarioService = mock(UsuarioService.class);
        PanelController controller = new PanelController(
                mock(PagoRepository.class), mock(ContratoRepository.class), mock(CobroProgramadoRepository.class),
                mock(ServicioFunerarioRepository.class), mock(PersonaRepository.class),
                mock(BeneficiarioRepository.class), mock(UsuarioRepository.class),
                mock(ContratoService.class), usuarioService);

        controller.eliminarCliente(15L, User.withUsername("admin").password("").roles("ADMIN").build());

        org.mockito.Mockito.verify(usuarioService).eliminarCliente(15L, "admin");
    }
}