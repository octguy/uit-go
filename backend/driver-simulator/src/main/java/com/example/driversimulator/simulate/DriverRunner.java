package com.example.driversimulator.simulate;

import com.example.driver_service.grpc.DriverLocationServiceGrpc;
import com.example.driver_service.grpc.LocationRequest;
import com.example.driver_service.grpc.LocationResponse;
import com.example.driversimulator.entity.Point;
import io.grpc.stub.StreamObserver;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.List;

@Component
@Slf4j
public class DriverRunner {

    private final DriverLocationServiceGrpc.DriverLocationServiceStub asyncStub;

    public DriverRunner(DriverLocationServiceGrpc.DriverLocationServiceStub asyncStub) {
        this.asyncStub = asyncStub;
    }

    public void simulate(String driverId, List<Point> path, long delayMillis) {
        StreamObserver<LocationResponse> responseObserver = new StreamObserver<>() {
            @Override
            public void onNext(LocationResponse value) {
                log.debug("Server ACK for driver {}: {}", driverId, value.getAllFields());
            }

            @Override
            public void onError(Throwable t) {
                log.error("gRPC stream error for driver {}: {}", driverId, t.getMessage());
            }

            @Override
            public void onCompleted() {
                log.info("Stream completed for driver {}", driverId);
            }
        };

        StreamObserver<LocationRequest> requestObserver =
                asyncStub.sendLocation(responseObserver);

        new Thread(() -> {
            try {
                for (Point p : path) {
                    LocationRequest req = LocationRequest.newBuilder()
                            .setDriverId(driverId)
                            .setLatitude(p.latitude())
                            .setLongitude(p.longitude())
                            .setTimestamp(System.currentTimeMillis())
                            .build();

                    requestObserver.onNext(req);
                    log.debug("Sent location for driver {}: {}/{}", driverId, p.latitude(), p.longitude());

                    Thread.sleep(delayMillis);
                }

                requestObserver.onCompleted();
            } catch (Exception e) {
                requestObserver.onError(e);
            }
        }).start();
    }
}
