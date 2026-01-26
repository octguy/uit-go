
# Những gì đã học được (về mặt tư duy):

| Khía cạnh | Trước môn học | Sau môn học |
|-----------|---------------|-------------|
| **Kiến trúc hệ thống** | Chỉ quen làm việc với kiến trúc monolith truyền thống, mọi thành phần nằm chung trong một codebase đơn giản | Hiểu và triển khai được các mô hình kiến trúc hiện đại như microservices và distributed systems, hỗ trợ mở rộng và bảo trì tốt hơn |
| **Phương pháp chọn công nghệ** | Có xu hướng chạy theo trend và cảm tính - "nghe công nghệ nào hot, phức tạp là muốn thử nghiệm ngay" mà chưa cân nhắc xem nó có thực sự cần thiết cho bài toán hiện tại không | Xây dựng được quy trình đánh giá có căn cứ: phân tích nhu cầu về hệ thống như performance, scalability,..., đối chiếu với năng lực team hiện tại, và tính toán chi phí vận hành dài hạn |
| **Tư duy về giải pháp** | Tin rằng luôn tồn tại một giải pháp tối ưu dùng được cho mọi trường hợp (one size fits all) | Nhận thức về trade-offs: mỗi quyết định đều có đánh đổi (VD: consistency vs availability trong CAP theorem). Không có giải pháp hoàn hảo, chỉ có giải pháp phù hợp nhất |
| **Cách tiếp cận vấn đề** | Thiếu phương pháp, thường bắt đầu implement ngay mà chưa phân tích kỹ | Hình thành được quy trình rõ ràng: xác định yêu cầu → phân tích ràng buộc → đưa ra lựa chọn kèm lý do → ghi lại bằng ADR → đánh giá kết quả và cập nhật ADR |
| **Cách nhìn hệ thống** | Nhìn hệ thống một cách đơn giản, chủ yếu xem đó chỉ là phần code chạy | Nhận thức được hệ thống là một tổng thể phức tạp, nơi nhiều yếu tố kỹ thuật, kinh doanh và tổ chức tương tác và ảnh hưởng lẫn nhau |
| **Tư duy về scalability và performance** | Chỉ nghĩ đến việc code chạy được, ít quan tâm đến tải lớn, bottleneck hoặc khả năng mở rộng | Biết phân tích capacity, nhận diện điểm nghẽn, cân nhắc caching, load balancing, horizontal scaling… để hệ thống hoạt động ổn định dưới tải cao |

# Những gì đã học được (về mặt kỹ thuật):

| Khía cạnh | Trước môn học | Sau môn học |
|-----------|---------------|-------------|
| **Lựa chọn database** | Mặc định dùng PostgreSQL/MySQL cho mọi bài toán, không phân biệt workload | Biết chọn database phù hợp theo đặc thù: Redis cho geospatial queries (latency 5-8ms), PostgreSQL cho ACID transactions, và hiểu khi nào cần kết hợp nhiều loại database |
| **Giao thức truyền thông** | Chỉ biết REST API, mọi thứ đều dùng JSON over HTTP | Hiểu được đặc điểm từng protocol: REST cho CRUD (developer experience tốt), gRPC cho high-frequency data (tiết kiệm ~50% bandwidth), Message Queue cho async processing (decoupling services) |
| **Database scaling** | Nghĩ rằng cứ máy chủ mạnh hơn là xong (vertical scaling) | Hiểu về horizontal scaling với sharding strategies: Geographic sharding cho query locality (70% latency improvement), khi nào dùng hash-based vs range-based, và trade-off của mỗi approach |
| **Caching strategy** | Chỉ biết cache đơn giản "lưu vào Redis rồi đọc ra" | Hiểu CQRS pattern với read replicas (tách read/write path), N+1 query prevention, và khi nào eventual consistency chấp nhận được (replication lag vs business requirements) |
| **Message Queue** | Nghĩ Kafka là "standard" vì nghe nói nhiều, chưa từng dùng thực tế | Biết phân biệt use case: RabbitMQ cho task queues (reliable delivery, đơn giản), Kafka cho event streaming (high throughput, replay). Hiểu về message durability, ACK/NACK, dead letter queue |
| **Container orchestration** | Chỉ biết chạy Docker Compose, deploy thủ công | Hiểu Kubernetes concepts: HPA cho auto-scaling, PodDisruptionBudget cho availability, Readiness/Liveness probes cho health check, Rolling updates cho zero-downtime deployment |
| **Autoscaling** | Không biết có khái niệm này, nghĩ scale = thêm server thủ công | Phân biệt được HPA (scale số lượng pods) vs VPA (scale resources per pod), hiểu khi nào dùng cái nào, và cách tune parameters (minReplicas, target CPU, stabilization window) |
| **Service mesh & observability** | Debug bằng console.log, không có metrics | Hiểu về service mesh (Linkerd) cho mTLS và traffic observability, golden metrics (success rate, latency, RPS), và tầm quan trọng của distributed tracing trong microservices |
| **Load testing** | Chỉ test thủ công "click xem có chạy không" | Biết thiết kế test scenarios có hệ thống: Smoke test, Load test, Stress test, Spike test. Hiểu về P95/P99 latency, throughput, error rate và cách phân tích bottleneck |
| **Infrastructure as Code** | Lúc code ở local thì chưa hiểu rõ tác dụng của terraform vì thấy dùng terraform và yaml không khác nhau mấy | Khi deploy lên AWS thì hiểu rằng terraform như một interface để giao tiếp giữa source code và cloud provider mà không phải config thủ công từng phần |

# Những vấn đề chưa giải quyết được:

> **Lưu ý:** Deep module của nhóm tập trung vào **Scalability & Performance**. Các khía cạnh khác như Reliability, High Availability, Security,... nằm ngoài scope chính nhưng được nhận thức là cần thiết cho production.

## Phần ban đầu:

| Khía cạnh | Vấn đề | Lý do / Hướng giải quyết |
|-----------|--------|--------------------------|
| **Distributed Tracing** | Chưa implement Jaeger/Zipkin, khó debug request flow xuyên suốt các services | Khi có lỗi ở service downstream, phải check logs từng service thủ công. Cần tracing để follow request journey |
| **Centralized Logging** | Logs nằm rải rác ở từng container, chưa có ELK/Loki stack | Debug phải kubectl logs từng pod. Cần log aggregation cho troubleshooting hiệu quả |
| **CI/CD Pipeline** | Deploy thủ công bằng scripts, chưa có automated testing và deployment | Cần GitHub Actions hoặc GitLab CI cho: automated tests → build Docker images → deploy to K8s |
| **Cost Optimization** | Chưa phân tích chi phí thực tế khi chạy trên cloud (AWS/GCP) | Hiện chạy local với Docker Desktop. Cần cost estimation và reserved instances planning cho production |

## Trong scope (Scalability & Performance):

| Khía cạnh | Vấn đề | Lý do / Hướng giải quyết |
|-----------|--------|--------------------------|
| **Predictive Scaling** | Chỉ có reactive scaling (phản ứng sau khi traffic tăng), chưa có predictive scaling | Với traffic patterns có thể dự đoán (giờ cao điểm), cần scale trước khi spike xảy ra. Hướng giải quyết: scheduled scaling hoặc ML-based prediction |
| **Cold Start Optimization** | Spring Boot startup time ~40-60s, ảnh hưởng đến tốc độ scale-up | Khi cần scale nhanh, pods mới mất quá lâu để sẵn sàng. Cần: GraalVM native image, Spring Boot 3 AOT, hoặc tăng minReplicas |
| **Load Test ở Scale lớn** | Chỉ test được scale nhỏ trên local (laptop), chưa test realistic production load | Không biết hệ thống behave thế nào ở 10,000+ concurrent users. Cần cloud-based load testing với k6 cloud hoặc distributed k6 |

## Liên quan đến AWS EKS Deployment:

| Khía cạnh | Vấn đề | Lý do / Hướng giải quyết |
|-----------|--------|--------------------------|
| **Cost Visibility** | Chưa có cost monitoring và tagging strategy | Không biết service nào tiêu tốn bao nhiêu. Cần AWS Cost Explorer, resource tagging, và budget alerts |

