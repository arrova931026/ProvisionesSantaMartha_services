package com.shsm.api.service;

import com.shsm.api.entity.CobroProgramado;
import com.shsm.api.entity.Contrato;
import com.shsm.api.entity.PlanFunerario;
import com.shsm.api.repository.CobroProgramadoRepository;
import com.shsm.api.repository.ContratoRepository;
import com.shsm.api.service.impl.ContratoServiceImpl;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ContratoIncrementoAnualTest {

    @Mock ContratoRepository contratos;
    @Mock CobroProgramadoRepository cobros;
    @InjectMocks ContratoServiceImpl service;

    @Test
    void aplicaIncrementoYActualizaCuotasDeContratoExistenteSinDuplicarlo() {
        Contrato contrato = contratoBase((short) 0, "1200.00", "50.00");
        CobroProgramado cuota = new CobroProgramado();
        cuota.setMonto(new BigDecimal("50.00"));
        when(contratos.findVigentesByPlanId(7L)).thenReturn(List.of(contrato));
        when(cobros.findByContratoIdOrderByNumeroMensualidad(12L)).thenReturn(List.of(cuota));

        service.sincronizarIncrementoPorcentualAnual(7L, true);
        service.sincronizarIncrementoPorcentualAnual(7L, true);

        assertThat(contrato.getIncrementoPorcentualAplicado()).isEqualTo((short) 15);
        assertThat(contrato.getPrecioContratado()).isEqualByComparingTo("1380.00");
        assertThat(contrato.getMensualidadPactada()).isEqualByComparingTo("57.50");
        assertThat(cuota.getMonto()).isEqualByComparingTo("57.50");
        verify(contratos, times(1)).save(contrato);
        verify(cobros, times(1)).saveAll(anyList());
    }

    @Test
    void desactivarIncrementoRestauraMontosBaseDelContrato() {
        Contrato contrato = contratoBase((short) 15, "1380.00", "57.50");
        when(contratos.findVigentesByPlanId(7L)).thenReturn(List.of(contrato));
        when(cobros.findByContratoIdOrderByNumeroMensualidad(12L)).thenReturn(List.of());

        service.sincronizarIncrementoPorcentualAnual(7L, false);

        assertThat(contrato.getIncrementoPorcentualAplicado()).isZero();
        assertThat(contrato.getPrecioContratado()).isEqualByComparingTo("1200.00");
        assertThat(contrato.getMensualidadPactada()).isEqualByComparingTo("50.00");
        verify(cobros).saveAll(List.of());
    }

    private Contrato contratoBase(short porcentajeAplicado, String precio, String mensualidad) {
        PlanFunerario plan = new PlanFunerario();
        plan.setTipoPlan("HUMANOS");
        plan.setDuracionMeses((short) 24);

        Contrato contrato = new Contrato();
        contrato.setId(12L);
        contrato.setPlan(plan);
        contrato.setFechaInicio(LocalDate.of(2024, 1, 1));
        contrato.setFechaVencimiento(LocalDate.of(2026, 1, 1));
        contrato.setPrecioContratado(new BigDecimal(precio));
        contrato.setMensualidadPactada(new BigDecimal(mensualidad));
        contrato.setIncrementoPorcentualAplicado(porcentajeAplicado);
        return contrato;
    }
}