package com.factoryerp.security;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.ProviderManager;
import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.logout.LogoutSuccessHandler;
import org.springframework.security.web.context.HttpSessionSecurityContextRepository;
import org.springframework.security.web.context.SecurityContextRepository;
import org.springframework.security.web.csrf.CookieCsrfTokenRepository;
import org.springframework.security.web.access.intercept.AuthorizationFilter;
import org.springframework.security.web.authentication.session.ChangeSessionIdAuthenticationStrategy;
import jakarta.servlet.http.HttpServletResponse;
@Configuration
public class SecurityConfig {
 @Bean PasswordEncoder passwordEncoder(){return PasswordEncoderFactories.createDelegatingPasswordEncoder();}
 @Bean SecurityContextRepository securityContextRepository(){return new HttpSessionSecurityContextRepository();}
 @Bean AuthenticationManager authenticationManager(UserDetailsService users,PasswordEncoder encoder){
  DaoAuthenticationProvider provider=new DaoAuthenticationProvider(users);
  provider.setPasswordEncoder(encoder);
  return new ProviderManager(provider);
 }
 @Bean SecurityFilterChain securityFilterChain(HttpSecurity http,SecurityContextRepository repository,
                                               PasswordChangeRequiredFilter passwordChangeFilter) throws Exception {
  http
   .csrf(csrf->csrf.csrfTokenRepository(CookieCsrfTokenRepository.withHttpOnlyFalse()))
   .securityContext(context->context.securityContextRepository(repository))
   .sessionManagement(session->session.sessionCreationPolicy(SessionCreationPolicy.IF_REQUIRED))
   .authorizeHttpRequests(auth->auth
    .requestMatchers(HttpMethod.GET,"/api/health","/api/auth/csrf").permitAll()
    .requestMatchers(HttpMethod.POST,"/api/auth/login").permitAll()
    .anyRequest().authenticated())
   .formLogin(form->form.disable())
   .httpBasic(basic->basic.disable())
   .exceptionHandling(errors->errors.authenticationEntryPoint((request,response,exception)->response.sendError(HttpServletResponse.SC_UNAUTHORIZED)))
   .logout(logout->logout.logoutUrl("/api/auth/logout").invalidateHttpSession(true)
     .deleteCookies("JSESSIONID","XSRF-TOKEN")
     .logoutSuccessHandler((request,response,authentication)->response.setStatus(HttpServletResponse.SC_NO_CONTENT)));
  http.addFilterBefore(passwordChangeFilter,AuthorizationFilter.class);
  return http.build();
 }
}
