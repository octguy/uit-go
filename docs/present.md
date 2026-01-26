# Bài Thuyết Trình: Ứng Dụng Kubernetes HPA trong Dự Án UIT-Go

---

## 📌 Giới thiệu

Trong quá trình xây dựng hệ thống microservices **UIT-Go** (ứng dụng đặt xe tương tự Grab), điều tâm đắc nhất mà tôi học được chính là **sử dụng Kubernetes để quản lý các service**, đặc biệt là việc áp dụng **Horizontal Pod Autoscaler (HPA)** để tự động scale hệ thống.

Bài thuyết trình này sẽ trình bày:
- **Kubernetes là gì** và tại sao cần sử dụng
- **Vấn đề scaling** trong hệ thống microservices
- **Các giải pháp autoscaling** được nghiên cứu
- **Quyết định chọn HPA** và lý do
- **Bài học rút ra** từ việc triển khai

---

## 🎯 Kubernetes là gì?

### Định nghĩa

**Kubernetes (K8s)** là một nền tảng mã nguồn mở dùng để **quản lý, điều phối và tự động hóa** việc triển khai các ứng dụng container.

### Những khả năng chính của Kubernetes

| Khả năng | Mô tả |
|----------|-------|
| **Container Orchestration** | Quản lý hàng trăm, hàng nghìn containers một cách tự động |
| **Self-healing** | Tự động khởi động lại containers bị lỗi, thay thế pods không phản hồi |
| **Load Balancing** | Phân phối traffic đều giữa các pods |
| **Auto Scaling** | Tự động tăng/giảm số lượng pods theo nhu cầu |
| **Rolling Updates** | Cập nhật ứng dụng không gây downtime |
| **Service Discovery** | Các services tự động tìm và giao tiếp với nhau |

### Tại sao UIT-Go cần Kubernetes?

Hệ thống UIT-Go bao gồm nhiều microservices:
- **API Gateway** - Điểm vào duy nhất cho tất cả requests
- **Trip Service** - Xử lý logic chuyến đi
- **Driver Service** - Quản lý tài xế và vị trí real-time
- **User Service** - Xác thực và quản lý người dùng

→ Kubernetes giúp **quản lý tập trung** tất cả các services này, đảm bảo chúng hoạt động ổn định và có thể mở rộng khi cần.

---

## 🎯 Bối Cảnh Vấn Đề: Tại sao cần Autoscaling?

### Thách thức của hệ thống UIT-Go

| Thách thức | Mô tả |
|------------|-------|
| **Traffic biến động** | Giờ cao điểm (7-9h sáng, 5-7h chiều) traffic tăng gấp 5-10 lần |
| **Tối ưu chi phí** | Không muốn chạy quá nhiều pods khi traffic thấp (ban đêm) |
| **Đảm bảo availability** | Luôn có đủ instances để xử lý requests |
| **Ngăn quá tải** | Tránh để servers bị overload khi traffic tăng đột ngột |

### Vấn đề với Fixed Replicas (Số replicas cố định)

Nếu chạy số lượng pods cố định, sẽ gặp 2 vấn đề:

**Trường hợp 1: Chạy ít pods (tiết kiệm)**
- Ban đêm: Đủ capacity ✅
- Giờ cao điểm: **Quá tải**, latency tăng cao, có thể crash ❌

**Trường hợp 2: Chạy nhiều pods (an toàn)**
- Giờ cao điểm: Đủ capacity ✅
- Ban đêm: **Lãng phí 80% resources** vì pods idle ❌

→ **Giải pháp:** Cần có cơ chế **tự động điều chỉnh** số lượng pods theo traffic thực tế.

---

## 🔍 Hành Trình Tìm Hiểu Các Giải Pháp Scaling

### Các phương án được nghiên cứu

Khi tìm hiểu về Kubernetes autoscaling, tôi đã nghiên cứu 5 phương án chính:

1. **Horizontal Pod Autoscaler (HPA)** - Scale theo chiều ngang (thêm/bớt pods)
2. **Vertical Pod Autoscaler (VPA)** - Scale theo chiều dọc (tăng/giảm resources per pod)
3. **Fixed Replicas** - Không autoscaling
4. **HPA + VPA Combined** - Kết hợp cả hai
5. **KEDA** - Event-driven autoscaling

---

## 📊 Phân Tích Chi Tiết Các Phương Án

### 1️⃣ Horizontal Pod Autoscaler (HPA)

#### Khái niệm

HPA là một resource trong Kubernetes có khả năng **tự động tăng hoặc giảm số lượng pods** của một Deployment dựa trên các metrics như CPU utilization, memory usage, hoặc custom metrics.

#### Cách hoạt động

1. **Metrics Server** thu thập metrics từ các pods (CPU, memory)
2. **HPA Controller** định kỳ (mỗi 15 giây) kiểm tra metrics
3. So sánh với **target threshold** (ví dụ: 70% CPU)
4. Nếu vượt ngưỡng → **Tạo thêm pods mới**
5. Nếu thấp hơn ngưỡng trong thời gian dài → **Thu hồi pods dư thừa**

#### Công thức tính số replicas

> **desiredReplicas = ceil(currentReplicas × currentMetricValue / targetMetricValue)**

Ví dụ:
- Hiện tại: 2 pods, CPU trung bình đang 90%
- Target: 70% CPU
- Cần: ceil(2 × 90/70) = ceil(2.57) = **3 pods**

#### Ưu điểm

- ✅ **Phản ứng nhanh** với traffic (30-45 giây)
- ✅ **Không gây downtime** khi scale
- ✅ **Phù hợp với stateless services**
- ✅ **Đã stable** từ Kubernetes 1.8 (2017), được sử dụng rộng rãi

---

### 2️⃣ Vertical Pod Autoscaler (VPA) - ❌ Không chọn

#### Khái niệm

VPA tự động điều chỉnh **CPU và Memory requests/limits** của pods dựa trên usage thực tế.

#### Cách hoạt động

VPA theo dõi resource usage của pods và đưa ra recommendations:
- Nếu pod đang dùng 180m CPU nhưng chỉ request 100m → VPA đề xuất tăng lên 200m
- Nếu pod request 500Mi memory nhưng chỉ dùng 100Mi → VPA đề xuất giảm xuống 150Mi

#### Tại sao không phù hợp với UIT-Go?

| Vấn đề | Giải thích |
|--------|------------|
| **Yêu cầu restart pod** | VPA không thể thay đổi resources của pod đang chạy. Phải terminate và tạo pod mới → **Downtime ~30 giây/pod** |
| **Không match traffic pattern** | Khi traffic tăng, ta cần **NHIỀU pods hơn** để phân tải, không phải **pods to hơn** |
| **Hành vi khó dự đoán** | VPA recommendations có thể thay đổi liên tục, gây ra việc restart pods thường xuyên |
| **Không cần thiết** | Các services của UIT-Go đã được right-size, không cần VPA điều chỉnh |

#### So sánh trực quan

| Tình huống | VPA | HPA |
|------------|-----|-----|
| Traffic tăng 5x | Tăng CPU của 1 pod từ 200m → 1000m | Tạo thêm 4 pods |
| Kết quả | 1 pod lớn (có thể vẫn không đủ) | 5 pods nhỏ, phân tải tốt |
| Downtime | ~30 giây khi restart | Không có |

---

### 3️⃣ Fixed Replicas - ❌ Không chọn

#### Khái niệm

Chạy một số lượng pods cố định, không tự động scale.

#### Tại sao không phù hợp?

| Vấn đề | Hậu quả |
|--------|---------|
| **Lãng phí resources** | Giờ thấp điểm có thể lãng phí 60-80% capacity |
| **Không đủ capacity** | Giờ cao điểm có thể bị overload |
| **Cần manual intervention** | Khi có sự kiện đặc biệt (Tết, mưa bão) phải tự tay chỉnh replicas |

---

### 4️⃣ HPA + VPA Combined - ❌ Không chọn

#### Khái niệm

Chạy cả HPA và VPA cùng lúc trên một Deployment.

#### Tại sao không phù hợp?

**Vấn đề Conflict:**
- HPA thấy CPU cao → Scale thêm pods
- VPA thấy CPU cao → Tăng CPU request của pods
- Cả hai cùng react với **cùng một metric** → **Xung đột!**

> ⚠️ **Kubernetes documentation** chính thức cảnh báo: Không nên dùng HPA và VPA cùng lúc trên cùng metrics (CPU/memory)

**Trường hợp có thể dùng kết hợp:**
- HPA scale dựa trên **custom metrics** (request rate)
- VPA điều chỉnh **memory** (vì memory usage thường ổn định hơn)
- Nhưng điều này thêm complexity không cần thiết cho UIT-Go

---

### 5️⃣ KEDA (Kubernetes Event-Driven Autoscaling) - ❌ Không chọn

#### Khái niệm

KEDA mở rộng HPA để scale dựa trên **event sources** như:
- Số messages trong RabbitMQ queue
- Kafka consumer lag
- Azure Service Bus messages
- Prometheus metrics
- HTTP requests rate

#### Tại sao không phù hợp (hiện tại)?

| Lý do | Giải thích |
|-------|------------|
| **Overkill** | UIT-Go chỉ cần scale đơn giản dựa trên CPU, HPA native đã đủ |
| **Thêm complexity** | Phải cài đặt KEDA operator, thêm CRDs mới |
| **Learning curve** | Concepts riêng: ScaledObject, TriggerAuthentication |

> 💡 **Ghi chú:** KEDA có thể là enhancement tốt trong tương lai nếu UIT-Go cần scale dựa trên RabbitMQ queue length

---

## ✅ Quyết Định: Chọn Horizontal Pod Autoscaler (HPA)

### Tóm tắt lý do lựa chọn

| Tiêu chí | HPA | VPA | Fixed | HPA+VPA | KEDA |
|----------|-----|-----|-------|---------|------|
| Không gây downtime | ✅ | ❌ | ✅ | ❌ | ✅ |
| Phù hợp traffic-based | ✅ | ❌ | ❌ | Phức tạp | ✅ |
| Đơn giản, dễ triển khai | ✅ | ✅ | ✅ | ❌ | ❌ |
| Native (không cần cài thêm) | ✅ | ❌ | ✅ | ❌ | ❌ |
| Phù hợp stateless services | ✅ | Trung bình | ❌ | Trung bình | ✅ |

### Lý do chi tiết

#### 1. Phù hợp hoàn hảo với Traffic Pattern của UIT-Go

- Giờ cao điểm: Tự động tạo thêm pods
- Giờ thấp điểm: Tự động thu hồi pods dư thừa
- Không cần dự đoán trước, hệ thống tự phản ứng

#### 2. Phù hợp với Stateless Architecture

Tất cả các services của UIT-Go đều là **stateless**:
- **API Gateway**: Chỉ routing, không lưu state
- **Trip Service**: State lưu trong database
- **Driver Service**: Location data lưu trong Redis

→ Stateless services rất dễ scale horizontally vì:
- Không cần session affinity
- Không cần data migration khi scale
- Pods có thể được tạo/xóa tự do

#### 3. Proven và Stable

- HPA đã **GA (Generally Available)** từ Kubernetes 1.8 (năm 2017)
- API ổn định (`autoscaling/v2`)
- Được sử dụng bởi hàng triệu production clusters
- Documentation đầy đủ, community support mạnh

#### 4. Thời gian phản hồi nhanh

Timeline khi traffic spike:

| Thời điểm | Sự kiện |
|-----------|---------|
| T+0s | Traffic spike detected, CPU tăng |
| T+15s | Metrics Server thu thập metrics mới |
| T+30s | HPA Controller tính toán → quyết định scale |
| T+30s | Kubernetes bắt đầu tạo pods mới |
| T+45s | Pods mới pass readiness probe, nhận traffic |

→ **Tổng thời gian: ~45 giây** - Đáp ứng SLA yêu cầu "scale trong vòng 1 phút"

#### 5. Tối ưu chi phí

HPA giúp tiết kiệm resources significant:
- **Không HPA:** Phải chạy đủ pods cho peak traffic 24/7
- **Có HPA:** Chỉ chạy đủ pods cho traffic hiện tại

---

## 🛠️ Triển Khai Thực Tế trong UIT-Go

### Các thành phần được cấu hình HPA

| Service | Min Pods | Max Pods | CPU Target | Memory Target |
|---------|----------|----------|------------|---------------|
| API Gateway | 2 | 5 | 70% | 80% |
| Trip Service | 2 | 10 | 60% | 75% |
| Driver Service | 2 | 8 | 65% | 75% |

### Giải thích các tham số

**minReplicas:**
- Số pods tối thiểu luôn chạy
- Đảm bảo high availability (ít nhất 2 để có redundancy)
- Handle traffic baseline và absorb sudden spikes trong khi chờ scale

**maxReplicas:**
- Giới hạn trên để tránh scale vô hạn
- Bảo vệ cluster không bị quá tải
- Trip Service có max cao hơn vì xử lý business logic nặng hơn

**CPU/Memory Target:**
- Ngưỡng để trigger scaling
- 70% là sweet spot phổ biến:
  - Đủ headroom cho burst traffic
  - Không scale quá sớm (lãng phí)
  - Không scale quá muộn (risk overload)

### Các thành phần hỗ trợ

**1. Metrics Server**
- Thu thập CPU/memory metrics từ các pods
- Cung cấp metrics API cho HPA sử dụng
- Đã được bật sẵn trong Docker Desktop Kubernetes

**2. Resource Requests**
- Mỗi pod phải khai báo resource requests
- HPA dùng requests làm baseline để tính percentage
- Ví dụ: Pod request 200m CPU, đang dùng 140m → 70% utilization

**3. Readiness Probes**
- Đảm bảo pod mới chỉ nhận traffic khi đã sẵn sàng
- Tránh forward requests đến pods chưa start xong

---

## 📈 Kết Quả Validation

*(Phần này sẽ được bổ sung số liệu test thực tế)*

### Các kịch bản test

1. **Gradual traffic increase:** Tăng dần traffic từ thấp đến cao
2. **Traffic spike:** Tăng đột ngột traffic để test reaction time
3. **Traffic drop:** Giảm traffic để test scale-down behavior
4. **Sustained high traffic:** Duy trì traffic cao để test stability

### Metrics cần theo dõi

- Thời gian scale up/down
- Latency P95/P99 trong quá trình scale
- CPU/Memory utilization trung bình
- Số lượng pods qua thời gian

---

## 📚 Bài Học Rút Ra

### 1. Hiểu rõ workload trước khi chọn scaling strategy

> **Không có "one size fits all"** trong autoscaling. Mỗi workload cần được phân tích để chọn strategy phù hợp.

**Khi nào chọn HPA:**
- Services stateless
- Traffic-based workload
- Cần scale nhanh không downtime

**Khi nào chọn VPA:**
- Workloads có resource usage khó dự đoán
- Batch jobs
- Không nhạy cảm với pod restarts

**Khi nào chọn KEDA:**
- Event-driven architecture
- Cần scale dựa trên queue length
- Custom metrics phức tạp

### 2. Tầm quan trọng của Resource Requests

Resource requests không chỉ cho scheduling mà còn là **baseline cho HPA**:
- Requests quá thấp → Pods bị throttled, performance kém
- Requests quá cao → Lãng phí resources, HPA tính sai
- Cần monitor và tune dựa trên actual usage

### 3. Cân nhắc Trade-offs

- **Độ trễ phản hồi (Response Latency):** HPA là cơ chế *reactive* (phản ứng lại). Hệ thống mất khoảng 1-2 phút để nhận diện và scale up (gồm time thu thập metrics + cold start app), nên người dùng đầu tiên khi có spike có thể bị chậm.
- **Chi phí ổn định (Stabilization Cost):** Chấp nhận "nuôi" các pods dư thừa trong khoảng 5 phút sau khi traffic giảm (Scale down delay) để đảm bảo hệ thống không bị flapping (scale lên/xuống liên tục gây mất ổn định).
- **Độ phức tạp vận hành (Operational Complexity):** Phải chấp nhận đánh đổi công sức để benchmark và cấu hình chính xác `Resource Requests` và `Limits`. Nếu cấu hình sai, HPA sẽ hoạt động không hiệu quả hoặc gây lãng phí lớn.

### 4. Các biện pháp bổ sung

Để HPA hoạt động hiệu quả, cần kết hợp với:

**PodDisruptionBudget (PDB):**
- Đảm bảo luôn có minimum pods available
- Tránh scale down quá nhanh gây outage

**Readiness/Liveness Probes:**
- Đảm bảo pods mới sẵn sàng trước khi nhận traffic
- Tự động restart pods không healthy

**Resource Limits:**
- Ngăn pods chiếm quá nhiều resources
- Bảo vệ các pods khác trên cùng node

### 5. Hướng phát triển tương lai

Sau khi HPA base đã hoạt động ổn định, có thể enhance với:

**Custom Metrics:**
- Scale dựa trên request rate thay vì CPU
- Response time / latency-based scaling
- Cần Prometheus Adapter

**KEDA Integration:**
- Scale Worker services dựa trên RabbitMQ queue length
- Predictive scaling dựa trên patterns

**Multi-dimensional Scaling:**
- Kết hợp nhiều metrics (CPU + memory + custom)
- Weighted scaling decisions

---

## 🎓 Kết Luận

Việc học và áp dụng **Kubernetes HPA** trong dự án UIT-Go đã giúp tôi:

### 1. Hiểu sâu về Container Orchestration
Kubernetes không chỉ là tool deploy containers. Đó là một platform hoàn chỉnh cho việc:
- Quản lý lifecycle của applications
- Tự động hóa scaling và self-healing
- Đảm bảo high availability và resilience

### 2. Tư duy phân tích và ra quyết định kỹ thuật
Trước khi chọn một giải pháp, cần:
- Hiểu rõ requirements của hệ thống
- So sánh các options dựa trên tiêu chí cụ thể
- Document decisions (ADR - Architecture Decision Records)

### 3. Thực hành DevOps
Từ việc:
- Viết Kubernetes configurations
- Monitoring và observability
- Tuning parameters dựa trên actual behavior

### 4. Mindset về Scalability
Design applications với scalability in mind ngay từ đầu:
- Stateless services
- Proper resource declarations
- Health checks và graceful shutdown

---

> 💡 **Key Takeaway:** 
> 
> Không có "silver bullet" trong scaling. **HPA phù hợp với UIT-Go** vì:
> - Services là stateless
> - Cần scale theo traffic
> - Ưu tiên simplicity và stability
> 
> Mỗi hệ thống cần được **phân tích riêng** để chọn strategy phù hợp nhất với requirements của nó.

---

## 📎 References

- [Kubernetes HPA Documentation](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
- [VPA Documentation](https://github.com/kubernetes/autoscaler/tree/master/vertical-pod-autoscaler)
- [KEDA - Kubernetes Event-driven Autoscaling](https://keda.sh/)
- [ADR-007: HPA vs VPA cho UIT-Go](./ADR/007-hpa-vs-vpa-autoscaling.md)
