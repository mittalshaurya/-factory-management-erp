package com.factoryerp.employee.controller;
import com.factoryerp.employee.service.WageCalculator;
import com.factoryerp.employee.service.WagePreviewService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import java.time.YearMonth;
import java.util.UUID;
@RestController @RequestMapping("/api/wages")
public class WagePreviewController {
 private final WagePreviewService service;
 public WagePreviewController(WagePreviewService service){this.service=service;}
 @GetMapping("/preview") @PreAuthorize("hasAuthority('wage:preview')")
 public WageCalculator.WagePreview preview(@RequestParam UUID employeeId,@RequestParam @DateTimeFormat(pattern="yyyy-MM") YearMonth month){
  return service.preview(employeeId,month);
 }
}
