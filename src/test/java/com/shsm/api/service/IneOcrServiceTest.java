package com.shsm.api.service;

import com.shsm.api.dto.ocr.IneScanStatus;
import com.shsm.api.entity.IneScanApproval;
import com.shsm.api.repository.IneScanApprovalRepository;
import com.shsm.api.service.ocr.IneOcrText;
import com.shsm.api.service.ocr.IneOcrWord;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockMultipartFile;

import javax.imageio.ImageIO;
import java.awt.Color;
import java.awt.Font;
import java.awt.Graphics2D;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class IneOcrServiceTest {

    @Mock IneTesseractEngine tesseractEngine;
    @Mock IneScanApprovalRepository approvals;
    private final Map<String, IneScanApproval> savedApprovals = new java.util.concurrent.ConcurrentHashMap<>();

    private IneOcrService service;

    @BeforeEach
    void setUp() {
        savedApprovals.clear();
        lenient().when(approvals.deleteExpiredOrConsumed(any())).thenReturn(0);
        lenient().when(approvals.save(any(IneScanApproval.class))).thenAnswer(invocation -> {
            IneScanApproval approval = invocation.getArgument(0);
            savedApprovals.put(approval.getTokenHash(), approval);
            return approval;
        });
        lenient().when(approvals.consumeIfValid(anyString(), anyLong(), anyString(), any()))
                .thenAnswer(invocation -> {
                    String tokenHash = invocation.getArgument(0);
                    Long personaId = invocation.getArgument(1);
                    String imageHash = invocation.getArgument(2);
                    Instant now = invocation.getArgument(3);
                    IneScanApproval approval = savedApprovals.get(tokenHash);
                    if (approval == null || !personaId.equals(approval.getPersonaId())
                            || !imageHash.equals(approval.getImageSha256())
                            || approval.getConsumedAt() != null || !approval.getExpiresAt().isAfter(now)) return 0;
                    approval.setConsumedAt(now);
                    return 1;
                });
        service = new IneOcrService(tesseractEngine,
                new IneDocumentValidationService(65),
                approvals,
                8 * 1024 * 1024L, 24_000_000L, 700, 350, 24, 1);
    }

    @Test
    void procesaImagenSinteticaIneYDevuelveCampos() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR NOMBRE JUAN EJEMPLO "
                        + "DOMICILIO CALLE FICTICIA 123 CURP GODE561231HDFXXX09 "
                        + "FECHA NACIMIENTO 31/12/1956 SECCION 1234"));

        var response = service.process(image("INE CREDENCIAL PARA VOTAR", "image/jpeg"), 1L);

        assertThat(response.status()).isEqualTo(IneScanStatus.VALID_INE);
        assertThat(response.fullName()).isEqualTo("JUAN EJEMPLO");
        assertThat(response.curp()).isEqualTo("GODE561231HDFXXX09");
        assertThat(response.scanToken()).isNotBlank();
    }

    @Test
    void consumeAprobacionUnaVezYSoloParaLaMismaPersonaEImagen() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR NOMBRE JUAN EJEMPLO "
                        + "DOMICILIO CALLE FICTICIA 123 CURP GODE561231HDFXXX09 "
                        + "FECHA NACIMIENTO 31/12/1956 SECCION 1234"));
        var image = image("INE CREDENCIAL PARA VOTAR", "image/jpeg");
        var response = service.process(image, 1L);

        assertThat(service.consumeApprovedImage(2L, response.scanToken(), image)).isFalse();
        assertThat(service.consumeApprovedImage(1L, response.scanToken(), image)).isTrue();
        assertThat(service.consumeApprovedImage(1L, response.scanToken(), image)).isFalse();
    }

    @Test
    void permiteGuardarLaMismaImagenAprobadaUnaSolaVez() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR NOMBRE JUAN EJEMPLO "
                        + "DOMICILIO CALLE FICTICIA 123 CURP GODE561231HDFXXX09 "
                        + "FECHA NACIMIENTO 31/12/1956 SECCION 1234"));
        var image = image("INE CREDENCIAL PARA VOTAR", "image/jpeg");
        var response = service.process(image, 1L);

        assertThat(service.consumeApprovedImage(1L, response.scanToken(), image)).isTrue();
        assertThat(service.consumeApprovedImage(1L, response.scanToken(), image)).isFalse();
    }

    @Test
    void noPermiteUsarAprobacionConUnaImagenModificada() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "INSTITUTO NACIONAL ELECTORAL CREDENCIAL PARA VOTAR NOMBRE JUAN EJEMPLO "
                        + "DOMICILIO CALLE FICTICIA 123 CURP GODE561231HDFXXX09 "
                        + "FECHA NACIMIENTO 31/12/1956 SECCION 1234"));
        var image = image("INE CREDENCIAL PARA VOTAR", "image/jpeg");
        var modifiedImage = image("IMAGEN MODIFICADA", "image/jpeg");
        var response = service.process(image, 1L);

        assertThat(service.consumeApprovedImage(1L, response.scanToken(), modifiedImage)).isFalse();
        assertThat(service.consumeApprovedImage(1L, response.scanToken(), image)).isTrue();
    }

    @Test
    void noEmiteTokenParaDocumentoRechazado() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "PASAPORTE MEXICANO SECRETARIA DE RELACIONES EXTERIORES DOCUMENTO OFICIAL"));

        assertThat(service.process(image("PASAPORTE MEXICANO", "image/jpeg"), 1L).scanToken()).isNull();
    }

    @Test
    void clasificaPasaporteSinteticoComoNoIne() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "PASAPORTE MEXICANO SECRETARIA DE RELACIONES EXTERIORES DOCUMENTO OFICIAL"));

        assertThat(service.process(image("PASAPORTE MEXICANO", "image/jpeg"), 1L).status())
                .isEqualTo(IneScanStatus.INVALID_DOCUMENT);
    }

    @Test
    void clasificaLicenciaSinteticaComoNoIne() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "LICENCIA DE CONDUCIR SECRETARIA DE MOVILIDAD CLASE AUTOMOVIL"));

        assertThat(service.process(image("LICENCIA DE CONDUCIR", "image/jpeg"), 1L).status())
                .isEqualTo(IneScanStatus.INVALID_DOCUMENT);
    }

    @Test
    void clasificaDocumentoGenericoComoNoIne() throws Exception {
        when(tesseractEngine.recognize(any())).thenReturn(words(
                "RECIBO DE SERVICIO DOMICILIO TOTAL PAGADO DOCUMENTO INFORMATIVO"));

        assertThat(service.process(image("RECIBO DE SERVICIO", "image/jpeg"), 1L).status())
                .isEqualTo(IneScanStatus.INVALID_DOCUMENT);
    }

    @Test
    void solicitaOtraCapturaSiLaImagenSinteticaEstaBorra() throws Exception {
        var response = service.process(image("BORROSA", "image/jpeg", true), 1L);

        assertThat(response.status()).isEqualTo(IneScanStatus.LOW_IMAGE_QUALITY);
        verifyNoInteractions(tesseractEngine);
    }

    @Test
    void rechazaPdfAntesDeInvocarOcr() throws Exception {
        var file = new MockMultipartFile("ineFrente", "documento.pdf", "application/pdf", new byte[]{1, 2, 3});

        assertThat(service.process(file, 1L).status()).isEqualTo(IneScanStatus.PROCESSING_ERROR);
        verifyNoInteractions(tesseractEngine);
    }

    private MockMultipartFile image(String label, String mimeType) throws Exception {
        return image(label, mimeType, false);
    }

    private MockMultipartFile image(String label, String mimeType, boolean blurred) throws Exception {
        BufferedImage image = new BufferedImage(1280, 800, BufferedImage.TYPE_INT_RGB);
        Graphics2D graphics = image.createGraphics();
        graphics.setColor(blurred ? new Color(190, 190, 190) : new Color(215, 215, 215));
        graphics.fillRect(0, 0, image.getWidth(), image.getHeight());
        if (!blurred) {
            graphics.setColor(Color.BLACK);
            graphics.setFont(new Font(Font.SANS_SERIF, Font.BOLD, 32));
            graphics.drawString(label, 60, 100);
            for (int line = 0; line < 12; line++) {
                int y = 180 + line * 38;
                graphics.fillRect(70, y, 850 - line * 12, 3);
            }
            graphics.drawRect(30, 30, 1200, 740);
        }
        graphics.dispose();
        ByteArrayOutputStream output = new ByteArrayOutputStream();
        ImageIO.write(image, "jpg", output);
        return new MockMultipartFile("ineFrente", "synthetic.jpg", mimeType, output.toByteArray());
    }

    private IneOcrText words(String text) {
        String[] parts = text.split("\\s+");
        List<IneOcrWord> words = new ArrayList<>();
        for (int index = 0; index < parts.length; index++) {
            words.add(new IneOcrWord(parts[index], 92, index * 80, index * 35, 70, 24));
        }
        return new IneOcrText(words);
    }

}