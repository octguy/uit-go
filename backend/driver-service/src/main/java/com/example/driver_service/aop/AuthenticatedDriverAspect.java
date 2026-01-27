package com.example.driver_service.aop;

import com.example.driver_service.exception.UnauthorizedException;
import com.example.driver_service.security.UserContext;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import java.util.Objects;

@Aspect
@Component
@Slf4j
public class AuthenticatedDriverAspect {

    @Before("@annotation(RequireDriver)")
    public void ensureDriverAuthenticated() {
        if (UserContext.getUserId() == null || !Objects.equals(UserContext.getUserRole(), "ROLE_DRIVER")) {
            log.warn("Unauthorized access attempt - user id is null or role is not ROLE_DRIVER");
            throw new UnauthorizedException("User not authenticated or does not have DRIVER role");
        }
    }
}
