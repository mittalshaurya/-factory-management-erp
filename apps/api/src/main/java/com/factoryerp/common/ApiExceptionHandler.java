package com.factoryerp.common;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import java.time.Instant;
import java.util.stream.Collectors;
@RestControllerAdvice
public class ApiExceptionHandler {
 @ExceptionHandler(NotFoundException.class)
 ResponseEntity<ApiError> notFound(NotFoundException ex) {
  return ResponseEntity.status(HttpStatus.NOT_FOUND).body(new ApiError("NOT_FOUND", ex.getMessage(), Instant.now()));
 }
 @ExceptionHandler({ConflictException.class, IllegalStateException.class, DataIntegrityViolationException.class})
 ResponseEntity<ApiError> conflict(Exception ex) {
  String message=ex instanceof ConflictException||ex instanceof IllegalStateException?ex.getMessage():"The requested change conflicts with existing data.";
  return ResponseEntity.status(HttpStatus.CONFLICT).body(new ApiError("CONFLICT", message, Instant.now()));
 }
 @ExceptionHandler(BadCredentialsException.class)
 ResponseEntity<ApiError> badCredentials() {
  return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(new ApiError("AUTHENTICATION_FAILED", "Invalid username or password.", Instant.now()));
 }
 @ExceptionHandler(MethodArgumentNotValidException.class)
 ResponseEntity<ApiError> invalid(MethodArgumentNotValidException ex) {
  String message = ex.getBindingResult().getFieldErrors().stream().map(e -> e.getField()+": "+e.getDefaultMessage()).distinct().collect(Collectors.joining("; "));
  return ResponseEntity.badRequest().body(new ApiError("VALIDATION_FAILED", message, Instant.now()));
 }
 @ExceptionHandler(IllegalArgumentException.class)
 ResponseEntity<ApiError> illegalArgument(IllegalArgumentException ex) {
  return ResponseEntity.badRequest().body(new ApiError("INVALID_REQUEST", ex.getMessage(), Instant.now()));
 }
 public record ApiError(String code, String message, Instant timestamp) {}
}
