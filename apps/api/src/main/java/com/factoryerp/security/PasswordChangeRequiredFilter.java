package com.factoryerp.security;

import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

/**
 * Revalidates persisted account status for every authenticated request.
 * Disabling an account or resetting its password increments auth_version,
 * invalidating sessions that were created against an earlier account version.
 */
public class PasswordChangeRequiredFilter extends OncePerRequestFilter {
    private final UserAccountRepository accounts;

    public PasswordChangeRequiredFilter(UserAccountRepository accounts) {
        this.accounts = accounts;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();

        if (authentication != null && authentication.isAuthenticated()
                && authentication.getPrincipal() instanceof ErpPrincipal principal) {
            UserAccount persisted = accounts.findById(principal.getAccountId()).orElse(null);

            if (persisted == null || !persisted.isEnabled()
                    || persisted.getAuthVersion() != principal.getAuthVersion()) {
                SecurityContextHolder.clearContext();
                if (request.getSession(false) != null) {
                    request.getSession(false).invalidate();
                }
                response.sendError(HttpServletResponse.SC_UNAUTHORIZED, "Session is no longer valid. Please sign in again.");
                return;
            }

            String path = request.getRequestURI();
            boolean passwordChangeAllowed = path.equals("/api/auth/change-password")
                    || path.equals("/api/auth/me")
                    || path.equals("/api/auth/csrf")
                    || path.equals("/api/auth/logout");
            if (persisted.isPasswordChangeRequired() && !passwordChangeAllowed) {
                response.sendError(HttpServletResponse.SC_FORBIDDEN,
                        "Password change is required before using the system.");
                return;
            }
        }

        chain.doFilter(request, response);
    }
}
