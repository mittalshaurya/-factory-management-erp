package com.factoryerp;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;
import java.time.Instant;
import java.util.Map;
@RestController public class FactoryHealthController {
 @GetMapping("/api/health") public Map<String,Object> health(){return Map.of("status","ok","service","factory-erp-api","time",Instant.now());}
}
