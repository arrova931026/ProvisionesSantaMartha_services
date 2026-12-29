package com.shsm.api.service.impl;

import com.shsm.api.dto.contrato.BeneficiarioRequest;
import com.shsm.api.dto.contrato.BeneficiarioResponse;
import com.shsm.api.dto.contrato.ContratoRequest;
import com.shsm.api.dto.contrato.ContratoResponse;
import com.shsm.api.entity.Beneficiario;
import com.shsm.api.entity.CobroProgramado;
import com.shsm.api.entity.Contrato;
import com.shsm.api.entity.Persona;
import com.shsm.api.entity.catalog.EstadoContrato;
import com.shsm.api.entity.catalog.EstadoPago;
import com.shsm.api.entity.catalog.Parentesco;
import com.shsm.api.exception.BusinessException;
import com.shsm.api.exception.ResourceNotFoundException;
import com.shsm.api.repository.*;
import com.shsm.api.service.ContratoService;
import com.shsm.api.service.CalendarioCuotas;
import com.shsm.api.service.ContratoNumeroGenerator;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.Period;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

@Service
@RequiredArgsConstructor
public class ContratoServiceImpl implements ContratoService {

    private final ContratoRepository contratoRepository;
    private final PersonaRepository personaRepository;
    private final PlanFunerarioRepository planRepository;
    private final SucursalRepository sucursalRepository;
    private final EmpleadoRepository empleadoRepository;
    private final EstadoContratoRepository estadoContratoRepository;
    private final EstadoPagoRepository estadoPagoRepository;
    private final CobroProgramadoRepository cobroProgramadoRepository;
    private final BeneficiarioRepository beneficiarioRepository;
    private final ParentescoRepository parentescoRepository;
    private final NotificacionRepository notificacionRepository;
    private final ContratoNumeroGenerator contratoNumeroGenerator;

    @Override
    @Transactional(readOnly = true)
    public Page<ContratoResponse> listar(String estadoClave, Pageable pageable) {
        if (StringUtils.hasText(estadoClave)) {
            return contratoRepository.findByEstadoClave(estadoClave, pageable)
                    .map(ContratoResponse::from);
        }
        return contratoRepository.findAll(pageable).map(ContratoResponse::from);
    }

    @Override
    @Transactional(readOnly = true)
    public ContratoResponse obtener(Long id) {
        return ContratoResponse.from(findById(id));
    }

    @Override
    @Transactional(readOnly = true)
    public List<ContratoResponse> listarPorPersona(Long personaId) {
        return contratoRepository.findByPersonaIdAndActivoTrue(personaId)
                .stream().map(ContratoResponse::from).toList();
    }

    @Override
    @Transactional
    public ContratoResponse crear(ContratoRequest req) {
        Contrato contrato = new Contrato();

        Persona persona = personaRepository.findById(req.personaId())
                .orElseThrow(() -> new ResourceNotFoundException("Persona", req.personaId()));

        var plan = planRepository.findById(req.planId())
            .orElseThrow(() -> new ResourceNotFoundException("PlanFunerario", req.planId()));

        boolean mutualistaMascotas = "MUTUALISTA_MASCOTAS".equals(plan.getTipoPlan());
        if (!mutualistaMascotas && (req.precioContratado() == null || req.mensualidadPactada() == null)) {
            throw new BusinessException("El precio contratado y la mensualidad pactada son requeridos.");
        }
        if (!Boolean.TRUE.equals(plan.getActivo())) {
            throw new BusinessException("El plan seleccionado no esta activo.");
        }
        if (mutualistaMascotas) {
            var mascota = req.mascota();
            if (mascota == null || isBlank(mascota.getNombre()) || isBlank(mascota.getEspecie())
                    || isBlank(mascota.getRaza()) || isBlank(mascota.getColorCaracteristicas())
                    || mascota.getPeso() == null || mascota.getPeso().signum() <= 0) {
                throw new BusinessException("Complete nombre, especie, raza, peso y color/caracteristicas de la mascota.");
            }
            contrato.setMascota(mascota);
            contrato.setAportacionDiaria(plan.getAportacionDiaria());
            contrato.setCondiciones(plan.getCondiciones());
        } else if (req.mascota() != null) {
            throw new BusinessException("Los datos de mascota solo corresponden a Mutualista de Mascotas.");
        }

        // ── Validación de edad máxima (64 años 11 meses) ──────────────────────
        if (!"MASCOTAS".equals(plan.getTipoPlan()) && !mutualistaMascotas) {
            validarEdadPersona(persona);
        }

        // ── Validación de datos completos ─────────────────────────────────────
        validarDatosCompletos(persona);

        contrato.setPersona(persona);
        contrato.setPlan(plan);

        String frecuenciaPago = req.frecuenciaPago() != null ? req.frecuenciaPago() : "MENSUAL";
        if (!"MUTUALISTA".equals(plan.getTipoPlan()) && !"MENSUAL".equals(frecuenciaPago)) {
            throw new BusinessException("Este plan solo permite pago mensual.");
        }

        if (req.sucursalId() != null) {
            contrato.setSucursal(sucursalRepository.findById(req.sucursalId())
                    .orElseThrow(() -> new ResourceNotFoundException("Sucursal", req.sucursalId())));
        }

        if (req.empleadoVendedorId() != null) {
            contrato.setEmpleadoVendedor(empleadoRepository.findById(req.empleadoVendedorId())
                    .orElseThrow(() -> new ResourceNotFoundException("Empleado", req.empleadoVendedorId())));
        }

        EstadoContrato estadoVigente = estadoContratoRepository.findByClave("VIGENTE")
                .orElseThrow(() -> new BusinessException("Estado VIGENTE no encontrado en catálogo"));
        contrato.setEstado(estadoVigente);

        contrato.setFechaInicio(req.fechaInicio());
        contrato.setFechaVencimiento(req.fechaInicio()
                .plusMonths(plan.getDuracionMeses()));
        BigDecimal precioContratado = mutualistaMascotas ? plan.getPrecioTotal() : req.precioContratado();
        BigDecimal mensualidadPactada = mutualistaMascotas ? plan.getMensualidad() : req.mensualidadPactada();
        if ("HUMANOS".equals(plan.getTipoPlan()) && Boolean.TRUE.equals(plan.getIncrementoPorcentualAnual())) {
            int porcentaje = porcentajeIncrementoAnual(plan.getDuracionMeses());
            BigDecimal factor = factorIncremento(porcentaje);
            precioContratado = plan.getPrecioTotal().multiply(factor).setScale(2, java.math.RoundingMode.HALF_UP);
            mensualidadPactada = precioContratado.divide(
                BigDecimal.valueOf(Math.max(1, plan.getDuracionMeses())), 2, java.math.RoundingMode.HALF_UP);
        }
        contrato.setPrecioContratado(precioContratado);
        contrato.setMensualidadPactada(mensualidadPactada);
        contrato.setIncrementoPorcentualAplicado((short) (
            "HUMANOS".equals(plan.getTipoPlan()) && Boolean.TRUE.equals(plan.getIncrementoPorcentualAnual())
                ? porcentajeIncrementoAnual(plan.getDuracionMeses()) : 0));
        contrato.setFrecuenciaPago(frecuenciaPago);
        contrato.setNotas(req.notas());
        contrato.setNumeroContrato(generarNumeroContrato());

        Contrato saved = contratoRepository.save(contrato);
        generarCobros(saved, plan.getDuracionMeses());
        return ContratoResponse.from(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public List<BeneficiarioResponse> listarBeneficiariosDeContrato(Long contratoId) {
        return beneficiarioRepository.findByContratoIdAndActivoTrue(contratoId)
                .stream().map(BeneficiarioResponse::from).toList();
    }

    @Override
    @Transactional
    public BeneficiarioResponse agregarBeneficiario(Long contratoId, BeneficiarioRequest req) {
        Contrato contrato = findById(contratoId);

        if ("MUTUALISTA_MASCOTAS".equals(contrato.getPlan().getTipoPlan())) {
            throw new BusinessException("Mutualista de Mascotas no permite beneficiarios.");
        }

        // Verificar que no supere el límite de beneficiarios del plan
        long actual = beneficiarioRepository.countByContratoIdAndActivoTrue(contratoId);
        int maximo  = contrato.getPlan().getNumeroBeneficiarios();
        if (actual >= maximo) {
            throw new BusinessException("El plan \""
                    + contrato.getPlan().getNombre()
                    + "\" permite máximo " + maximo + " beneficiario(s).");
        }

        boolean previsionMascotas = "MASCOTAS".equals(contrato.getPlan().getTipoPlan());
        if (previsionMascotas) {
            if (isBlank(req.nombre()) || isBlank(req.raza()) || isBlank(req.caracteristicas())
                    || req.peso() == null || req.peso().signum() <= 0
                    || req.edad() == null || req.edad() < 0
                    || isBlank(req.fotoUrl())) {
                throw new BusinessException("Complete nombre, características, foto, peso, raza y edad de cada mascota beneficiaria.");
            }
        }

        // Crear la persona del beneficiario
        Persona personaBenef = new Persona();
        personaBenef.setNombre(req.nombre());
        personaBenef.setApPaterno(previsionMascotas ? "Mascota" : req.apPaterno());
        personaBenef.setApMaterno(req.apMaterno());
        personaBenef.setTelefono(req.telefono());
        personaBenef.setCorreo(req.correo());
        if (req.fechaNacimiento() != null && !req.fechaNacimiento().isBlank()) {
            personaBenef.setFechaNacimiento(LocalDate.parse(req.fechaNacimiento()));
        }
        Persona savedPersona = personaRepository.save(personaBenef);

        Beneficiario benef = new Beneficiario();
        benef.setContrato(contrato);
        benef.setPersona(savedPersona);
        benef.setPorcentajeCobertura(previsionMascotas
                ? java.math.BigDecimal.valueOf(100)
                : req.porcentajeCobertura());
        benef.setEsTitular(false);

        if (previsionMascotas) {
            benef.setMascotaCaracteristicas(req.caracteristicas());
            benef.setMascotaFotoUrl(req.fotoUrl());
            benef.setMascotaPeso(req.peso());
            benef.setMascotaRaza(req.raza());
            benef.setMascotaEdad(req.edad());
        }

        if (req.parentescoId() != null) {
            Parentesco parentesco = parentescoRepository.findById(req.parentescoId())
                    .orElseThrow(() -> new ResourceNotFoundException("Parentesco", req.parentescoId()));
            if (!java.util.Set.of("CONYUGE", "HIJO").contains(parentesco.getClave())) {
                throw new BusinessException("Solo se permiten beneficiarios con parentesco Cónyuge o Hijo(a).");
            }
            if ("HIJO".equals(parentesco.getClave())) {
                if (req.fechaNacimiento() == null || req.fechaNacimiento().isBlank()) {
                    throw new BusinessException("La fecha de nacimiento es requerida para beneficiarios con parentesco Hijo(a).");
                }
                int edad = Period.between(LocalDate.parse(req.fechaNacimiento()), LocalDate.now()).getYears();
                if (edad > 21) {
                    throw new BusinessException(
                        "El beneficiario con parentesco Hijo(a) no puede tener más de 21 años (edad detectada: " + edad + " años).");
                }
            }
            benef.setParentesco(parentesco);
        }

        return BeneficiarioResponse.from(beneficiarioRepository.save(benef));
    }

    @Override
    @Transactional
    public BeneficiarioResponse actualizarBeneficiario(Long contratoId, Long beneficiarioId, BeneficiarioRequest req) {
        Beneficiario benef = beneficiarioRepository.findById(beneficiarioId)
                .filter(b -> b.getContrato().getId().equals(contratoId) && Boolean.TRUE.equals(b.getActivo()))
                .orElseThrow(() -> new ResourceNotFoundException("Beneficiario", beneficiarioId));

        boolean previsionMascotas = "MASCOTAS".equals(benef.getContrato().getPlan().getTipoPlan());
        if (previsionMascotas) {
            if (isBlank(req.nombre()) || isBlank(req.raza()) || isBlank(req.caracteristicas())
                    || req.peso() == null || req.peso().signum() <= 0
                    || req.edad() == null || req.edad() < 0) {
                throw new BusinessException("Complete nombre, características, peso, raza y edad de la mascota.");
            }
        }

        Persona persona = benef.getPersona();
        persona.setNombre(req.nombre());
        persona.setApPaterno(previsionMascotas ? "Mascota" : req.apPaterno());
        persona.setApMaterno(req.apMaterno());
        if (req.telefono() != null) persona.setTelefono(req.telefono());
        if (req.correo()   != null) persona.setCorreo(req.correo());
        if (req.fechaNacimiento() != null && !req.fechaNacimiento().isBlank()) {
            persona.setFechaNacimiento(LocalDate.parse(req.fechaNacimiento()));
        }
        personaRepository.save(persona);

        benef.setPorcentajeCobertura(previsionMascotas
                ? java.math.BigDecimal.valueOf(100)
                : req.porcentajeCobertura());

        if (previsionMascotas) {
            benef.setMascotaCaracteristicas(req.caracteristicas());
            benef.setMascotaPeso(req.peso());
            benef.setMascotaRaza(req.raza());
            benef.setMascotaEdad(req.edad());
            if (req.fotoUrl() != null && !req.fotoUrl().isBlank()) {
                benef.setMascotaFotoUrl(req.fotoUrl());
            }
        }

        if (req.parentescoId() != null) {
            Parentesco parentesco = parentescoRepository.findById(req.parentescoId())
                    .orElseThrow(() -> new ResourceNotFoundException("Parentesco", req.parentescoId()));
            if (!java.util.Set.of("CONYUGE", "HIJO").contains(parentesco.getClave())) {
                throw new BusinessException("Solo se permiten beneficiarios con parentesco C\u00f3nyuge o Hijo(a).");
            }
            if ("HIJO".equals(parentesco.getClave())) {
                String fnac = (req.fechaNacimiento() != null && !req.fechaNacimiento().isBlank())
                        ? req.fechaNacimiento()
                        : (persona.getFechaNacimiento() != null ? persona.getFechaNacimiento().toString() : null);
                if (fnac == null) throw new BusinessException("La fecha de nacimiento es requerida para parentesco Hijo(a).");
                int edad = Period.between(LocalDate.parse(fnac), LocalDate.now()).getYears();
                if (edad > 21) throw new BusinessException(
                        "El beneficiario Hijo(a) no puede tener m\u00e1s de 21 a\u00f1os (edad: " + edad + ").");
            }
            benef.setParentesco(parentesco);
        }
        return BeneficiarioResponse.from(beneficiarioRepository.save(benef));
    }

    @Override
    @Transactional
    public void eliminarBeneficiario(Long contratoId, Long beneficiarioId) {
        Beneficiario benef = beneficiarioRepository.findById(beneficiarioId)
                .filter(b -> b.getContrato().getId().equals(contratoId) && Boolean.TRUE.equals(b.getActivo()))
                .orElseThrow(() -> new ResourceNotFoundException("Beneficiario", beneficiarioId));
        benef.setActivo(false);
        beneficiarioRepository.save(benef);
    }

    @Override
    public void validarElegibilidadEdad(Long personaId) {
        Persona persona = personaRepository.findById(personaId)
                .orElseThrow(() -> new ResourceNotFoundException("Persona", personaId));
        validarEdadPersona(persona);
    }

    @Override
    @Transactional
    public ContratoResponse actualizarEstado(Long id, String estadoClave) {
        Contrato contrato = findById(id);
        EstadoContrato estado = estadoContratoRepository.findByClave(estadoClave)
                .orElseThrow(() -> new BusinessException("Estado inválido: " + estadoClave));
        contrato.setEstado(estado);
        Contrato actualizado = contratoRepository.save(contrato);
        if (!"VIGENTE".equals(estado.getClave())) {
            notificacionRepository.eliminarAvisosPagoPorContrato(id);
        }
        return ContratoResponse.from(actualizado);
    }

    @Override
    @Transactional
    public void sincronizarIncrementoPorcentualAnual(Long planId, boolean habilitado) {
        for (Contrato contrato : contratoRepository.findVigentesByPlanId(planId)) {
            if (!"HUMANOS".equals(contrato.getPlan().getTipoPlan())) continue;

            long meses = contrato.getFechaInicio() != null && contrato.getFechaVencimiento() != null
                    ? ChronoUnit.MONTHS.between(contrato.getFechaInicio(), contrato.getFechaVencimiento())
                    : contrato.getPlan().getDuracionMeses();
            short porcentajeNuevo = (short) (habilitado ? porcentajeIncrementoAnual((int) meses) : 0);
            short porcentajeAnterior = contrato.getIncrementoPorcentualAplicado() != null
                    ? contrato.getIncrementoPorcentualAplicado() : 0;
            if (porcentajeNuevo == porcentajeAnterior) continue;

            BigDecimal factorAnterior = factorIncremento(porcentajeAnterior);
            BigDecimal factorNuevo = factorIncremento(porcentajeNuevo);
            BigDecimal precioBase = contrato.getPrecioContratado()
                    .divide(factorAnterior, 8, java.math.RoundingMode.HALF_UP);
            BigDecimal mensualidadBase = contrato.getMensualidadPactada()
                    .divide(factorAnterior, 8, java.math.RoundingMode.HALF_UP);

            BigDecimal nuevoPrecio = precioBase.multiply(factorNuevo).setScale(2, java.math.RoundingMode.HALF_UP);
            BigDecimal nuevaMensualidad = mensualidadBase.multiply(factorNuevo)
                    .setScale(2, java.math.RoundingMode.HALF_UP);
            contrato.setPrecioContratado(nuevoPrecio);
            contrato.setMensualidadPactada(nuevaMensualidad);
            contrato.setIncrementoPorcentualAplicado(porcentajeNuevo);
            contratoRepository.save(contrato);

            List<CobroProgramado> cobros = cobroProgramadoRepository
                    .findByContratoIdOrderByNumeroMensualidad(contrato.getId());
            cobros.forEach(cobro -> cobro.setMonto(nuevaMensualidad));
            cobroProgramadoRepository.saveAll(cobros);
        }
    }

    @Override
    @Transactional
    public void cancelar(Long id) {
        actualizarEstado(id, "CANCELADO");
        Contrato contrato = findById(id);
        contrato.setActivo(false);
        contrato.setDeletedAt(OffsetDateTime.now());
        contratoRepository.save(contrato);
    }

    // ── Helpers ───────────────────────────────────────────────────────────────

    private Contrato findById(Long id) {
        return contratoRepository.findById(id)
                .filter(c -> c.getDeletedAt() == null)
                .orElseThrow(() -> new ResourceNotFoundException("Contrato", id));
    }

    private String generarNumeroContrato() {
        String anio = String.valueOf(LocalDate.now().getYear());
        long consecutivo = contratoNumeroGenerator.siguiente();
        return String.format("SHSM-%s-%05d", anio, consecutivo);
    }

    private void validarEdadPersona(Persona persona) {
        if (persona.getFechaNacimiento() == null) {
            throw new BusinessException("La fecha de nacimiento es requerida para contratar.");
        }
        int anios = Period.between(persona.getFechaNacimiento(), LocalDate.now()).getYears();
        if (anios >= 65) {
            throw new BusinessException(
                "No es posible contratar el plan funerario: el titular ha superado la edad máxima permitida "
                + "de 64 años con 11 meses.");
        }
    }

    private void validarDatosCompletos(Persona persona) {
        List<String> faltantes = new ArrayList<>();
        if (isBlank(persona.getNombre()))        faltantes.add("nombre");
        if (isBlank(persona.getApPaterno()))     faltantes.add("apellido paterno");
        if (isBlank(persona.getCurp()))          faltantes.add("CURP");
        if (isBlank(persona.getRfc()))           faltantes.add("RFC");
        if (persona.getFechaNacimiento() == null) faltantes.add("fecha de nacimiento");
        if (isBlank(persona.getTelefono()))      faltantes.add("teléfono");
        if (isBlank(persona.getCorreo()))        faltantes.add("correo electrónico");
        if (isBlank(persona.getCalle()))         faltantes.add("calle");
        if (isBlank(persona.getColonia()))       faltantes.add("colonia");
        if (isBlank(persona.getMunicipio()))     faltantes.add("municipio");
        if (isBlank(persona.getEstado()))        faltantes.add("estado");
        if (isBlank(persona.getCodigoPostal())) faltantes.add("código postal");
        if (!faltantes.isEmpty()) {
            throw new BusinessException(
                "Datos personales incompletos. Complete los siguientes campos antes de contratar: "
                + String.join(", ", faltantes) + ".");
        }
    }

    private boolean isBlank(String s) { return s == null || s.isBlank(); }

    private int porcentajeIncrementoAnual(int meses) {
        int bloques = Math.max(0, meses) / 12;
        return bloques > 0 ? 10 + (bloques - 1) * 5 : 0;
    }

    private BigDecimal factorIncremento(int porcentaje) {
        return BigDecimal.ONE.add(BigDecimal.valueOf(porcentaje)
                .divide(BigDecimal.valueOf(100), 8, java.math.RoundingMode.HALF_UP));
    }

    private void generarCobros(Contrato contrato, int meses) {
        EstadoPago pendiente = estadoPagoRepository.findByClave("PENDIENTE")
                .orElseThrow(() -> new BusinessException("Estado PENDIENTE no encontrado en catálogo"));

        List<java.time.LocalDate> fechas = CalendarioCuotas.generar(
            contrato.getFechaInicio(), meses, contrato.getFrecuenciaPago());
        for (int i = 0; i < fechas.size(); i++) {
            CobroProgramado cobro = new CobroProgramado();
            cobro.setContrato(contrato);
            cobro.setNumeroMensualidad((short) (i + 1));
            cobro.setFechaProgramada(fechas.get(i));
            cobro.setFechaLimite(fechas.get(i).plusDays(10));
            java.math.BigDecimal monto = contrato.getMensualidadPactada();
            if ("MUTUALISTA_MASCOTAS".equals(contrato.getPlan().getTipoPlan()) && i == fechas.size() - 1) {
                monto = contrato.getPrecioContratado().subtract(
                        contrato.getMensualidadPactada().multiply(java.math.BigDecimal.valueOf(i)));
            }
            cobro.setMonto(monto);
            cobro.setEstado(pendiente);
            cobroProgramadoRepository.save(cobro);
        }
    }
}
