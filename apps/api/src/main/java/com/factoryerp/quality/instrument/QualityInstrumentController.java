package com.factoryerp.quality.instrument;

import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/quality/instruments")
public class QualityInstrumentController {
    private final QualityInstrumentService instruments;

    public QualityInstrumentController(QualityInstrumentService instruments) {
        this.instruments = instruments;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('quality:read')")
    public List<QualityInstrumentView> list() {
        return instruments.list();
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public QualityInstrumentView get(@PathVariable UUID id) {
        return instruments.get(id);
    }

    @PostMapping
    @PreAuthorize("hasAuthority('quality:instruments:manage')")
    public ResponseEntity<QualityInstrumentView> create(
            @Valid @RequestBody QualityInstrumentSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(instruments.create(submission, principal.getAccountId()));
    }

    @PostMapping("/{id}/calibrations")
    @PreAuthorize("hasAuthority('quality:instruments:manage')")
    public ResponseEntity<CalibrationView> addCalibration(
            @PathVariable UUID id,
            @Valid @RequestBody CalibrationSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(instruments.addCalibration(id, submission, principal.getAccountId()));
    }
}
