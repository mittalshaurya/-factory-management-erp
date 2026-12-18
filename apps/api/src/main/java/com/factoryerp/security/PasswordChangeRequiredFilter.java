package com.factoryerp.security;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import java.io.IOException;
@Component
public class PasswordChangeRequiredFilter extends OncePerRequestFilter {
 @Override protected void doFilterInternal(HttpServletRequest request,HttpServletResponse response,FilterChain chain)
   throws ServletException,IOException {
  Authentication auth=SecurityContextHolder.getContext().getAuthentication();
  if(auth!=null&&auth.isAuthenticated()&&auth.getPrincipal() instanceof ErpPrincipal principal
    &&principal.isPasswordChangeRequired()
    &&!request.getRequestURI().equals("/api/auth/change-password")
    &&!request.getRequestURI().equals("/api/auth/me")
    &&!request.getRequestURI().equals("/api/auth/logout")) {
   response.sendError(HttpServletResponse.SC_FORBIDDEN,"Password change is required before using the system.");
   return;
  }
  chain.doFilter(request,response);
 }
}
