package com.factoryerp.quality.sourceforms;

import com.factoryerp.security.ErpPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/quality/source-forms")
public class QualitySourceFormController {
    private final QualitySourceFormService forms;

    public QualitySourceFormController(QualitySourceFormService forms) {
        this.forms = forms;
    }

    @PostMapping("/pdi")
    @PreAuthorize("hasAuthority('quality:report')")
    public ResponseEntity<QualityPdiView> submitPdi(
            @Valid @RequestBody QualityPdiSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(forms.submitPdi(submission, principal.getAccountId()));
    }

    @GetMapping("/pdi")
    @PreAuthorize("hasAuthority('quality:read')")
    public List<QualityPdiView> listPdi(@RequestParam(required = false) LocalDate dispatchDate,
                                       @RequestParam(required = false) String search) {
        return forms.listPdi(dispatchDate, search);
    }

    @GetMapping("/pdi/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public QualityPdiView getPdi(@PathVariable UUID id) {
        return forms.getPdi(id);
    }

    @PostMapping("/incoming-kraft-paper")
    @PreAuthorize("hasAuthority('quality:report')")
    public ResponseEntity<IncomingKraftPaperView> submitIncomingKraft(
            @Valid @RequestBody IncomingKraftPaperSubmission submission,
            @AuthenticationPrincipal ErpPrincipal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(forms.submitIncomingKraft(submission, principal.getAccountId()));
    }

    @GetMapping("/incoming-kraft-paper")
    @PreAuthorize("hasAuthority('quality:read')")
    public List<IncomingKraftPaperView> listIncomingKraft(@RequestParam(required = false) LocalDate receivedDate,
                                                           @RequestParam(required = false) String search) {
        return forms.listIncomingKraft(receivedDate, search);
    }

    @GetMapping("/incoming-kraft-paper/{id}")
    @PreAuthorize("hasAuthority('quality:read')")
    public IncomingKraftPaperView getIncomingKraft(@PathVariable UUID id) {
        return forms.getIncomingKraft(id);
    }
}
