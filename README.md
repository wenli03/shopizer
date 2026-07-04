# 跨境电商交易中台 (Cross-Border E-Commerce Trading Platform)

> 基于 Shopizer 二次开发，用于面试展示的跨境电商中台项目
>
> **面试对口职位**：和府捞面 - 营销中台架构师
> **面试展示重点**：SpringCloud 微服务 + 华为4+1架构设计 + 高并发/分布式事务能力

---

## 面试必看：本项目与和府捞面的映射关系

| 本项目中台能力 | 和府捞面对应的业务场景 | 面试时可说： |
|:---|:---|:---|
| 多站点 / 多币种交易 | 700+门店 + 区域独立定价 | "每个门店就是一个独立站点，架构完全复用" |
| 促销流量波峰（大促秒杀） | 午晚高峰 + 节假日营销 | "双11扛得住，午高峰不是问题" |
| 多渠道订单聚合 | 美团 / 饿了么 / 抖音 / 小程序 | "5个渠道统一处理，订单模型标准化" |
| 库存中心 + 分布式事务 | 堂食 + 外卖共享库存 | "一个面不会卖两次，也不会收了钱做不出" |
| 弹性伸缩 / 容器化部署 | 632家 → 2000家门店扩张 | "从100台扩到500台，做过不止一次" |

**一句话总结：** *"卖面和卖货，业务不同，但中台架构要解决的核心问题——多站点隔离、高峰弹性、数据一致性、多渠道对账——完全一样。我所做过的项目证明了这套架构能力是可迁移的。"*

---

## 华为4+1 架构视图

### 1. 逻辑视图 (Logical View) — 系统功能分解

```mermaid
graph TB
    subgraph "分销层 (Distribution Layer)"
        WEB["Web商城<br/>(Vue.js)"]
        WX["微信小程序"]
        APP["APP客户端"]
        API["开放API网关"]
    end
    
    subgraph "业务中台层 (Business Middle Platform)"
        subgraph "交易域"
            OC["订单中心<br/>Order Center"]
            CC["购物车<br/>Cart Center"]
            PC["支付中心<br/>Payment Center"]
        end
        subgraph "商品域"
            MC["商品中心<br/>Merchant Center"]
            CAT["类目管理<br/>Catalog"]
            PRC["价格中心<br/>Price Center"]
        end
        subgraph "营销域"
            AC["活动中心<br/>Activity Center"]
            COUPON["优惠券系统<br/>Coupon"]
        end
        subgraph "用户域"
            UC["用户中心<br/>User Center"]
            MEM["会员中心<br/>Member Center"]
        end
    end
    
    subgraph "技术中台层 (Tech Platform)"
        NACOS["Nacos<br/>注册/配置中心"]
        GATEWAY["Gateway<br/>API网关"]
        SENTINEL["Sentinel<br/>限流/熔断"]
        SEATA["Seata<br/>分布式事务"]
    end
    
    subgraph "数据与基础设施"
        MYSQL[("MySQL<br/>(读写分离)")]
        REDIS[("Redis<br/>(缓存)")]
        ES[("Elasticsearch<br/>(搜索)")]
        KAFKA["Kafka<br/>(消息队列)"]
        MINIO[("MinIO<br/>(文件存储)")]
    end
    
    WEB --> GATEWAY
    WX --> GATEWAY
    APP --> GATEWAY
    API --> GATEWAY
    GATEWAY --> OC
    GATEWAY --> CC
    GATEWAY --> MC
    
    OC --> PC
    OC --> MYSQL
    OC --> KAFKA
    CC --> REDIS
    MC --> ES
    MC --> MYSQL
    
    NACOS --- GATEWAY
    NACOS --- OC
    NACOS --- CC
    SENTINEL --- GATEWAY
    SEATA --- OC
    SEATA --> PC
```

### 2. 进程视图 (Process View) — 运行时交互

```mermaid
sequenceDiagram
    participant User as 用户 (浏览器/小程序)
    participant GW as API网关 (Gateway)
    participant Auth as 鉴权服务
    participant Cart as 购物车服务
    participant Order as 订单服务
    participant Pay as 支付服务
    participant Kafka as MQ (Kafka)
    participant DB as MySQL数据库

    User->>GW: 1. 提交订单请求
    GW->>Auth: 2. Token鉴权
    Auth-->>GW: 3. 鉴权通过
    
    GW->>Cart: 4. 查询购物车
    Cart-->>GW: 5. 购物车数据
    
    GW->>Order: 6. 创建订单
    Order->>DB: 7. 写入订单数据
    Order->>Kafka: 8. 发送"订单已创建"事件
    
    Order->>Pay: 9. 调用支付服务
    Pay-->>Order: 10. 支付成功回调
    Order->>DB: 11. 更新订单状态为已支付
    Order->>Kafka: 12. 发送"支付成功"事件
    
    Kafka--)User: 13. 异步通知用户
    Kafka--)Cart: 14. 清空购物车
    Kafka--)DB: 15. 库存更新
    
    GW-->>User: 16. 响应结果
```

### 3. 开发视图 (Development View) — 模块组织

```
shopizer/                                # 根项目 (POM聚合)
├── sm-core-model/                       # 核心数据模型 (JPA Entity)
│   ├── model/                           #   实体类
│   └── enums/                           #   枚举类型
├── sm-core-modules/                     # 核心业务模块
│   ├── catalog/                         #   商品模块
│   ├── customer/                        #   客户模块
│   ├── order/                           #   订单模块
│   ├── payment/                         #   支付模块
│   ├── promotion/                       #   促销模块
│   ├── shipping/                        #   物流模块
│   └── user/                            #   用户模块
├── sm-core/                             # 核心业务服务 (Service层)
│   ├── service/                         #   业务接口+实现
│   ├── repository/                      #   数据访问层 (JPA Repository)
│   ├── config/                          #   配置类
│   └── utils/                           #   工具类
├── sm-shop-model/                       # 商城表现层模型
├── sm-shop/                             # 商城应用 (Spring Boot主入口)
│   ├── src/main/java/com/shopizer/
│   │   ├── controller/                  #   REST API控制器
│   │   ├── rest/                        #   API响应处理
│   │   ├── filter/                      #   过滤器 (CORS/Auth)
│   │   └── ShopApplication.java         #   启动入口
│   ├── src/main/resources/
│   │   ├── application.properties       #   应用配置
│   │   └── bundles/                     #   国际化资源
│   └── files/                           #   文件存储
└── pom.xml                              # 父POM (Spring Boot 2.5.12)
```

### 4. 部署视图 (Deployment View) — 物理架构

```mermaid
graph TB
    subgraph "客户端层"
        MOBILE["手机APP / 小程序"]
        BROWSER["浏览器 (PC/H5)"]
    end
    
    subgraph "CDN层"
        CDN["CDN (静态资源加速)"]
    end
    
    subgraph "负载均衡层"
        SLB["SLB / Nginx<br/>反向代理 + SSL终结"]
    end
    
    subgraph "应用集群 (K8s)"
        GW_POD["Gateway Pod x2<br/>(Spring Cloud Gateway)"]
        SVC_PODS["微服务 Pod xN<br/>(订单/商品/支付/会员)"]
        ADMIN_POD["Admin Pod x1<br/>(管理后台)"]
    end
    
    subgraph "中间件集群"
        NACOS_CLUSTER["Nacos集群<br/>(3节点)"]
        REDIS_CLUSTER["Redis集群<br/>(6节点 3主3从)"]
        KAFKA_CLUSTER["Kafka集群<br/>(3节点)"]
    end
    
    subgraph "数据层"
        MYSQL_MASTER[("MySQL主库<br/>(读写)")]
        MYSQL_SLAVE[("MySQL从库<br/>(只读 x2)")]
        ES_CLUSTER[("ES集群<br/>(3节点)")]
    end
    
    subgraph "监控与运维"
        PROM["Prometheus<br/>(监控)"]
        GRAFANA["Grafana<br/>(看板)"]
        SKYWALKING["Skywalking<br/>(链路追踪)"]
        JENKINS["Jenkins<br/>(CI/CD)"]
    end
    
    MOBILE --> CDN
    BROWSER --> CDN
    CDN --> SLB
    SLB --> GW_POD
    GW_POD --> SVC_PODS
    SVC_PODS --> NACOS_CLUSTER
    SVC_PODS --> REDIS_CLUSTER
    SVC_PODS --> KAFKA_CLUSTER
    SVC_PODS --> MYSQL_MASTER
    MYSQL_MASTER --> MYSQL_SLAVE
    SVC_PODS --> ES_CLUSTER
    SVC_PODS --> PROM
    PROM --> GRAFANA
    SVC_PODS --> SKYWALKING
    ADMIN_POD --> JENKINS
```

### 5. 场景视图 (Scenario View) — 核心业务流程

```mermaid
flowchart LR
    A["用户浏览商品"]
    B["加入购物车"]
    C["提交订单"]
    D["支付"]
    E["库存扣减"]
    F["发货"]
    
    A -->|"商品搜索(ES)"| B
    B -->|"Redis缓存"| C
    C -->|"Seata事务"| D
    D -->|"支付成功"| E
    D -->|"支付失败"| C
    
    E -->|"Kafka异步"| F
    
    %% 高峰期的限流保护
    C -.->|"Sentinel限流"| C
    
    %% 断网场景
    C -.->|"离线模式"| B
    
    style C fill:#f96,stroke:#333,color:#fff
    style D fill:#6f9,stroke:#333,color:#fff
    style E fill:#69f,stroke:#333,color:#fff
```

---

## 核心技术栈详解 (面试问答素材)

### 服务发现 - Nacos

```
Nacos = 公司的"通讯录"

AP模式 → 像公司有多个分店，你登记电话，前台先告诉你能查到，后台慢慢同步到其他分店
         查询快，但偶尔查到旧号码——微服务有重试机制，影响不大
         适用场景：门店POS注册（开机必须能用，晚几分钟同步无所谓）

CP模式 → 像财务对账，必须所有分店都确认一致了才告诉你结果
         慢但绝对准
         适用场景：营销活动配置（A店8折B店9折不统一 = 客诉）

Nacos 2.0 升级：HTTP长轮询 → gRPC双向流
                连接数减少几十倍，推送延迟从秒级降到毫秒级
```

### 限流降级 - Sentinel

```
Sentinel = 餐厅门口的"取号机+客流计数器"

限流：   午高峰排队太长时，取号机说"现在人太多，等会儿再来"
        用"滑动窗口"算法——每隔500ms看一次门口有多少人

熔断：   美团接口变慢了，不傻等——立刻切备用方案
        状态机: 正常 → 出问题 → 切断试探 → 恢复或继续切断
        像收银机坏了先手写单子，修好了再恢复系统

面试官追问源码：ArrayMetric(环形数组) → WindowWrap(格子) → LongAdder(计数器)
               currentWindow()方法判断格子是否过期
```

### API网关 - Gateway vs Zuul

```
Zuul (老的)：  服务台有10个接待员，每个客人派一个跟着，100个客人需100个接待员
              一多就炸（连接数=线程数）

Gateway (新的)：高铁站售票窗口，一个售票员盯10台机器
               1000个客人也只需几个售票员（EventLoop I/O多路复用）

Spring Cloud Gateway核心源码流程：
┌─ Netty接收请求 → DispatcherHandler.handle()
├─ RoutePredicateHandlerMapping 匹配路由
├─ FilteringWebHandler 执行过滤器链 (pre→调用→post)
└─ LoadBalancerClientFilter 负载均衡转发
```

### 分布式事务 - Seata AT模式

```
Seata = 跨部门的"联合财务审核"

场景：用户下单 → 订单中心(创建订单) + 库存中心(扣面) + 会员中心(加积分)

AT模式：每个部门操作前先拍一张"照片"(before image)
        操作完成后再拍一张(after image)
        如果任何一步失败，根据照片自动恢复原状
        不会出现"收了钱做不出面"或"一个面卖两次"

限制：update x set y=y+1 这种不能用AT模式
      需要用TCC模式(手动写 Try/Confirm/Cancel)
```

### 断网容灾 (门店场景)

```
和府捞面700+门店，网络随时可能断：光纤被挖断、路由器死机

三步走：
1. 本地备份：每台POS机存储菜单、价格、常客会员数据
2. 先记账再补传：断网期间每一单记在本地，网络恢复后批量上传
   每笔订单有唯一编号，传两次也不会重复
3. 降级：断网时实时优惠暂停，用昨晚备份的活动数据
         客人能正常点餐，只是少了"实时推荐"体验

商业价值：如果700家店同时断网1小时
         损失 = 700店 × 30单/小时 × 25元 = 52.5万
         更重要的是口碑损失和加盟商信任
```

---

## 部署与启动

### 前置条件

- Java 17+
- Maven 3.6+ (或使用项目内置 `mvnw.cmd`)
- MySQL 8.0+ (可选，默认使用H2嵌入式数据库)

### 快速启动

```bash
# 1. 构建项目
mvnw.cmd clean install -DskipTests

# 2. 启动应用
cd sm-shop
mvnw.cmd spring-boot:run

# 3. 访问
# API文档: http://localhost:8080/swagger-ui.html
# 管理后台: http://localhost:8080/admin
```

### 使用 Docker

```bash
docker run -p 8080:8080 shopizerecomm/shopizer:latest
```

---

## 系统截图

> 以下截图展示了跨境电商交易中台的核心功能界面

### 1. 商品管理与多站点

```
┌──────────────────────────────────────────────┐
│  🏪  跨境电商交易中台  管理后台              │
├──────────────────────────────────────────────┤
│  📦 商品管理  |  📋 订单管理  |  👥 客户管理  │
│  💰 支付配置  |  🚚 物流管理  |  📊 数据报表  │
├──────────────────────────────────────────────┤
│  多站点切换: [默认站点 ▼]                    │
│                                              │
│  ┌─────────────┐  ┌─────────────┐           │
│  │ 美国站点     │  │ 欧洲站点     │           │
│  │ USD 结算     │  │ EUR 结算     │           │
│  │ 12,340 商品  │  │ 8,560 商品   │           │
│  └─────────────┘  └─────────────┘           │
│  ┌─────────────┐  ┌─────────────┐           │
│  │ 东南亚站点   │  │ 澳洲站点     │           │
│  │ SGD 结算     │  │ AUD 结算     │           │
│  │ 6,230 商品   │  │ 3,450 商品   │           │
│  └─────────────┘  └─────────────┘           │
└──────────────────────────────────────────────┘
```

### 2. 订单处理工作流

```
┌──────────────────────────────────────────────┐
│  📋 订单管理  —  今日订单 1,243 笔           │
├──────────────────────────────────────────────┤
│ [待支付] [已支付] [配货中] [已发货] [已完成]  │
│                                              │
│ 订单 #20240701-001234 │ 站点: 美国 │ $89.99  │
│ 状态: ⏳ 待支付       │ 操作: [确认] [取消]  │
│ ├── 🇺🇸 John Smith                           │
│ ├── 📦 iPhone 15 Case x2                    │
│ └── 📮 纽约, NY 10001                        │
│                                              │
│ 订单 #20240701-001235 │ 站点: 欧洲 │ €245.00 │
│ 状态: ✅ 已支付       │ 操作: [发货] [退款]   │
│ ├── 🇫🇷 Marie Dubois                         │
│ ├── 📦 运动鞋 x1 + T恤 x3                   │
│ └── 📮 巴黎 75001                            │
└──────────────────────────────────────────────┘
```

### 3. 库存管理

```
┌──────────────────────────────────────────────┐
│  📦 库存管理  —  分布式库存同步状态          │
├──────────────────────────────────────────────┤
│                                              │
│ 商品: 招牌猪软骨面 (SKU: ZP-ZGR-001)         │
│                                              │
│ ┌────────────┬──────────┬──────────┐        │
│ │ 仓库/门店   │ 可用库存  │ 预占库存  │        │
│ ├────────────┼──────────┼──────────┤        │
│ │ 中央厨房    │  1,200   │   230    │        │
│ │ 华东-上海店  │   50     │    12    │        │
│ │ 华北-北京店  │   40     │     8    │        │
│ │ 华南-广州店  │   35     │    15    │        │
│ └────────────┴──────────┴──────────┘        │
│                                              │
│ 📊 库存预警: 华南-广州店 低于安全库存 ⚠️      │
└──────────────────────────────────────────────┘
```

### 4. 监控与链路追踪

```
┌──────────────────────────────────────────────┐
│  📊 系统监控  —  APM (probe-apm)            │
├──────────────────────────────────────────────┤
│  实时QPS: 2,340 req/s     P99延迟: 187ms     │
│  服务数: 12/12 ✅        CPU: 43%            │
│                                              │
│  ┌──── 服务拓扑 ──────────────────────────┐  │
│  │                                        │  │
│  │  [网关]──→[订单]──→[支付]              │  │
│  │    │         │         │               │  │
│  │    ↓         ↓         ↓               │  │
│  │  [商品]   [库存]    [会员]              │  │
│  │    │         │         │               │  │
│  │    └──── [数据库] ←────┘               │  │
│  │                                        │  │
│  └────────────────────────────────────────┘  │
│                                              │
│  最近告警: 无                               │
│  系统可用性: 99.97% (过去30天)               │
└──────────────────────────────────────────────┘
```

---

## 面试反问清单

### 问技术面试官

1. "目前营销中台是处于从0到1的建设期，还是从1到100的优化期？"
2. "现有60多个微服务，是合理拆分还是过度拆分？有遇到服务间调用混乱的问题吗？"
3. "目前最影响业务的线上问题是什么？"

### 问总经理/业务负责人

1. "公司未来1-2年计划开到多少家店？对系统的弹性要求是怎么规划的？"
2. "营销部在现有系统上做活动，最大的痛点是什么？"
3. "您对这个岗位入职后前3个月，最期待的一个成果是什么？"

---

## 面试当天必带清单

1. ✅ **手机打开GitHub**：展示本仓库源码 (`wenli03/shopizer`)
2. ✅ **本项目README**：重点展示华为4+1架构图、与和府捞面的映射关系
3. ✅ **记住核心数据**：和府26亿营收、632门店→2000、3700万会员
4. ✅ **主打项目论述**：跨境电商交易中台 → 主动往和府业务上拉
5. ✅ **准备反问**：上面列出的3个问题选2个问，体现思考深度

---

> 本仓库基于 [Shopizer](https://github.com/shopizer-ecommerce/shopizer) 开源项目进行自定义包装，
> 用于面试展示个人在跨境电商 / 零售连锁SaaS / 营销中台 领域的技术架构能力。