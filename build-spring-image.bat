@echo off
echo Building Spring Boot services...

REM ================================
REM Build Spring Boot services
REM ================================

echo Building User Service...
cd backend\user-service
call mvnw clean package -DskipTests
if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to build user-service
    exit /b 1
)
docker build -t user-service:latest .
cd ..\..

echo Building Trip Service...
cd backend\trip-service
call mvnw clean package -DskipTests
if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to build trip-service
    exit /b 1
)
docker build -t trip-service:latest .
cd ..\..

echo Building Driver Service...
cd backend\driver-service
call mvnw clean package -DskipTests
if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to build driver-service
    exit /b 1
)
docker build -t driver-service:latest .
cd ..\..

echo Building API Gateway...
cd backend\api-gateway
call mvnw clean package -DskipTests
if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to build api-gateway
    exit /b 1
)
docker build -t api-gateway:latest .
cd ..\..

echo All Spring Boot services built successfully!
echo Images created:
echo - api-gateway:latest
echo - user-service:latest
echo - trip-service:latest  
echo - driver-service:latest

pause