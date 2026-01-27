package com.example.driversimulator.simulate;

import com.example.driversimulator.client.DriverClient;
import com.example.driversimulator.dto.DriverResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;

import java.util.List;

@Component
@Slf4j
public class TestConnection implements CommandLineRunner {

    private final DriverClient driverClient;

    public TestConnection(DriverClient driverClient) {
        this.driverClient = driverClient;
    }

    @Override
    public void run(String... args) throws Exception {
        try {
            List<DriverResponse> drivers = driverClient.getAllDrivers();
            log.info("Retrieved {} drivers from User Service", drivers.size());
            log.info("Successfully connected to User Service");
        } catch (Exception e) {
            log.error("Failed to connect to User Service: {}", e.getMessage());
        }
    }
}
