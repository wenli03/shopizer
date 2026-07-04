# 🏗️ 和府捞面面试·华为4+1架构图

> 用4+1张图讲清楚所有面试答案
> 面试时直接打开这张图，问什么指什么

---

## 第0张：总览——和府捞面营销中台全景

```mermaid
graph TB
    subgraph "前端触点 (Frontend)"
        POS["🏪 门店POS<br/>700+家"]
        WX["📱 微信小程序"]
        MT["🟢 美团外卖"]
        ELE["🔵 饿了么"]
        DY["🎵 抖音"]
    end

    subgraph "API网关层"
        GW["🚪 Spring Cloud Gateway<br/>· 统一入口<br/>· 鉴权/限流/路由"]
    end

    subgraph "业务中台 (60+微服务)"
        OC["📋 订单中心<br/>Order Center"]
        MC["📦 商品中心<br/>Merchant Center"]
        UC["👤 用户中心<br/>User Center"]
        PC["💳 支付中心<br/>Payment Center"]
        IC["📊 库存中心<br/>Inventory Center"]
        AC["🎯 活动中心<br/>Activity Center"]
        COUPON["🎫 优惠券中心<br/>Coupon Center"]
        MEMBER["⭐ 会员中心<br/>Member Center"]
    end

    subgraph "技术底座"
        NACOS["📖 Nacos<br/>服务注册/配置中心<br/>= 公司通讯录"]
        SENTINEL["🛡️ Sentinel<br/>限流/熔断<br/>= 餐厅门迎"]
        SEATA["🔗 Seata<br/>分布式事务<br/>= 联合审核"]
        KAFKA["📨 Kafka<br/>消息队列<br/>= 邮局"]
        REDIS["⚡ Redis<br/>缓存<br/>= 便签纸"]
    end

    subgraph "数据层"
        DB["🗄️ MySQL<br/>主从读写分离"]
        ES["🔍 Elasticsearch<br/>商品搜索"]
    end

    subgraph "监控与运维"
        PROM["📊 Prometheus<br/>监控"]
        GRAFANA["📈 Grafana<br/>看板"]
        SKY["🔗 Skywalking<br/>链路追踪"]
        JENKINS["🛠️ Jenkins<br/>CI/CD"]
    end

    POS --> GW
    WX --> GW
    MT --> GW
    ELE --> GW
    DY --> GW

    GW --> OC
    GW --> MC
    GW --> UC
    GW --> PC
    GW --> IC
    GW --> AC
    GW --> COUPON
    GW --> MEMBER

    OC --> PC
    OC --> KAFKA
    OC --> DB
    MC --> ES
    MC --> DB
    IC --> REDIS
    IC --> DB
    MEMBER --> REDIS

    NACOS -.-> GW
    NACOS -.-> OC
    NACOS -.-> MC
    SENTINEL -.-> GW
    SEATA -.-> OC
    SEATA -.-> PC
    SEATA -.-> IC

    PROM -.-> GW
    PROM -.-> OC
    SKY -.-> OC

    style GW fill:#f96,stroke:#333,color:#fff
    style NACOS fill:#6af,stroke:#333,color:#fff
    style SENTINEL fill:#f66,stroke:#333,color:#fff
    style SEATA fill:#6f6,stroke:#333,color:#000
```

> 💡 **面试时指着这张图说**："这就是和府捞面营销中台的全景图。前端5个渠道（门店POS+小程序+美团+饿了么+抖音）通过Gateway网关接入，后面是60多个微服务组成的中台，Nacos负责通讯录、Sentinel负责限流、Seata负责事务一致性。"

---

## 第1张：逻辑视图——系统功能分解（面试技术官用）

```mermaid
graph LR
    subgraph "分销层"
        WEB["Web商城"]
        APP["APP/小程序"]
        API["开放API"]
    end

    subgraph "营销域"
        AC["活动引擎<br/>· 满减/折扣/买赠<br/>· 区域/门店维度"]
        COUPON["券中心<br/>· 发券/核销/风控<br/>· 防羊毛党"]
        MEMBER["会员体系<br/>· 3700万会员<br/>· 积分/储值/等级"]
    end

    subgraph "交易域"
        OC["订单中心<br/>· 统一订单模型<br/>· 5渠道订单聚合"]
        PC["支付中心<br/>· 多平台支付<br/>· 分账结算"]
        IC["库存中心<br/>· 堂食+外卖共享<br/>· 预占模式"]
    end

    subgraph "商品域"
        MC["商品中心<br/>· 多门店SKU<br/>· 区域定价"]
        CAT["类目管理"]
    end

    subgraph "技术底座"
        NACOS["Nacos=通讯录"]
        SENTINEL["Sentinel=门迎"]
        SEATA["Seata=联合审核"]
        KAFKA["Kafka=邮局"]
        REDIS["Redis=便签纸"]
    end

    WEB --> AC
    APP --> AC
    WEB --> OC
    APP --> OC
    API --> OC
    OC --> PC
    OC --> IC
    AC --> COUPON
    AC --> MEMBER
    OC --> MC

    style AC fill:#f96,stroke:#333,color:#fff
    style OC fill:#69f,stroke:#333,color:#fff
    style IC fill:#6f9,stroke:#333,color:#000
```

**面试官追问"营销域的核心设计"：**
```
活动引擎 = 模板方法模式
┌─────────────────────────────────────┐
│  ActivityTemplate (活动骨架)        │
│  ① checkTimeRange()  // 检查活动时间 │
│  ② checkRegion()     // 检查适用区域 │
│  ③ checkUserLevel()  // 检查会员等级 │
│  ④ doCalculate()     // 子类实现优惠  │
│       ↑ 继承                         │
│  ┌──────────┬──────────┬──────────┐  │
│  │ 满减策略  │ 折扣策略  │ 买赠策略  │  │
│  │FullReduce│ Discount │ BuyGive  │  │
│  └──────────┴──────────┴──────────┘  │
│  → 新增活动类型只需写一个新子类      │
└─────────────────────────────────────┘
```

---

## 第2张：进程视图——下单流程（面试技术官深挖用）

```mermaid
sequenceDiagram
    participant User as "👤 客人"
    participant POS as "🏪 门店POS"
    participant GW as "🚪 Gateway"
    participant OC as "📋 订单中心"
    participant IC as "📊 库存中心"
    participant PC as "💳 支付中心"
    participant Kafka as "📨 Kafka"

    User->>POS: ① 点一碗猪软骨面
    POS->>GW: ② 提交订单请求

    Note over GW,SENTINEL: Sentinel检查当前QPS<br/>没超限 → 放行

    GW->>OC: ③ 转发到订单中心
    OC->>IC: ④ 预占库存（先锁一份面）
    IC-->>OC: ⑤ 库存充足，已预占

    OC->>PC: ⑥ 调用支付
    PC-->>OC: ⑦ 支付成功

    Note over OC,SEATA: Seata事务管理器<br/>确认所有步骤都成功

    OC->>IC: ⑧ 确认扣减库存（预占转正式）
    OC->>Kafka: ⑨ 发送"订单已创建"事件

    Kafka--)POS: ⑩ 异步通知POS打印小票
    Kafka--)MEMBER: ⑪ 异步通知会员中心加积分

    POS-->>User: ⑫ 小票打印完成

    Note over OC,SEATA: 如果⑥支付失败<br/>Seata自动回滚：<br/>取消订单 → 释放库存 → 不扣钱
```

> 💡 **指着这张图说**："这就是一个客人点面的完整流程。客人点单 → POS提交 → Gateway网关先看流量是否超限 → 订单中心预占库存 → 支付 → 确认扣库存 → 异步通知打印小票和加积分。如果任何一步失败，Seata自动回滚，不会出现收了钱做不出面的情况。"

**面试官追问"和府5个渠道的订单怎么统一处理"：**

```mermaid
sequenceDiagram
    participant MT as "🟢 美团下单"
    participant ELE as "🔵 饿了么下单"
    participant WX as "📱 小程序下单"
    participant OC as "📋 订单聚合服务"
    participant IC as "📊 库存中心"

    MT->>OC: ① 美团订单（格式A）
    ELE->>OC: ② 饿了么订单（格式B）
    WX->>OC: ③ 小程序订单（格式C）

    Note over OC: 统一订单模型<br/>把不同格式转为内部标准格式

    OC->>IC: ④ 统一查库存
    IC-->>OC: ⑤ 返回库存结果

    alt 库存充足
        OC-->>MT: ✅ 接单成功
        OC-->>ELE: ✅ 接单成功
        OC-->>WX: ✅ 接单成功
    else 库存不足
        OC-->>MT: ❌ 库存不足
        OC-->>ELE: ❌ 库存不足
        OC-->>WX: ❌ 库存不足
    end
```

---

## 第3张：开发视图——代码怎么组织的（展示源码用）

```
shopizer/                               👈 GitHub仓库根目录
├── sm-core-model/                      📦 数据模型（JPA实体）
│   ├── model/                         · 订单/商品/会员等实体类
│   └── enums/                         · 枚举类型
│
├── sm-core-modules/                    🧩 核心业务模块
│   ├── catalog/                       · 商品模块
│   ├── customer/                      · 客户模块
│   ├── order/                         · 订单模块
│   ├── payment/                       · 支付模块
│   ├── promotion/                     · 促销模块（面试重点🌟）
│   │   ├── ActivityTemplate.java      · 活动模板（模板方法模式）
│   │   ├── FullReductionStrategy.java · 满减策略
│   │   ├── DiscountStrategy.java      · 折扣策略
│   │   └── CouponService.java         · 优惠券服务
│   ├── shipping/                      · 物流模块
│   └── user/                          · 用户模块
│
├── sm-core/                            🎯 核心服务层
│   ├── service/                       · 业务接口+实现
│   ├── repository/                    · 数据访问层
│   └── config/                        · 配置类
│
├── sm-shop/                            🚀 Spring Boot主应用
│   ├── src/main/java/
│   │   ├── controller/                · REST API控制器
│   │   ├── rest/                      · API响应处理
│   │   ├── filter/                    · 过滤器（CORS/鉴权）
│   │   └── application/              · 启动入口
│   ├── src/main/resources/
│   │   ├── application.properties     · 应用配置
│   │   └── bundles/                   · 国际化
│   └── pom.xml                        · Maven配置
│
└── pom.xml                             📄 父POM（Spring Boot 2.5.12）
```

> 💡 **面试时指着说**："这个项目的代码结构是清清楚楚的——数据模型、业务模块、服务层、应用层四层分离。促销模块是面试重点，用模板方法模式设计，新活动类型只需写一个子类。"

---

## 第4张：部署视图——系统怎么跑的（总经理关心）

```mermaid
graph TB
    subgraph "🏪 门店端"
        POS1["POS机 #1<br/>· 本地缓存菜单/会员<br/>· 断网也能收银"]
        POS2["POS机 #2<br/>(700+门店)"]
        POS_N["POS机 #N"]
    end

    subgraph "☁️ 云上部署 (K8s集群)"
        subgraph "华东区域集群"
            GW_EAST["Gateway x2"]
            SVC_EAST["业务服务 xN"]
        end
        subgraph "华南区域集群"
            GW_SOUTH["Gateway x2"]
            SVC_SOUTH["业务服务 xN"]
        end
        subgraph "华北区域集群"
            GW_NORTH["Gateway x2"]
            SVC_NORTH["业务服务 xN"]
        end
    end

    subgraph "中间件集群"
        NACOS_CLUSTER["Nacos 3节点<br/>通讯录"]
        REDIS_CLUSTER["Redis 6节点<br/>3主3从"]
        KAFKA_CLUSTER["Kafka 3节点<br/>消息队列"]
    end

    subgraph "数据中心"
        DB_MASTER["MySQL主库<br/>写入"]
        DB_SLAVE1["MySQL从库1<br/>读取"]
        DB_SLAVE2["MySQL从库2<br/>读取"]
        ES_CLUSTER["ES集群 3节点<br/>搜索"]
    end

    subgraph "监控运维"
        PROM["Prometheus"]
        GRAFANA["Grafana看板"]
        SKYWALKING["Skywalking追踪"]
        JENKINS["Jenkins CI/CD"]
    end

    POS1 --> GW_EAST
    POS2 --> GW_EAST
    POS_N --> GW_SOUTH
    POS_N --> GW_NORTH

    GW_EAST --> SVC_EAST
    GW_SOUTH --> SVC_SOUTH
    GW_NORTH --> SVC_NORTH

    SVC_EAST --> NACOS_CLUSTER
    SVC_EAST --> REDIS_CLUSTER
    SVC_EAST --> KAFKA_CLUSTER
    SVC_EAST --> DB_MASTER
    DB_MASTER --> DB_SLAVE1
    DB_MASTER --> DB_SLAVE2
    SVC_EAST --> ES_CLUSTER

    PROM --> SVC_EAST
    GRAFANA --> PROM
    SKYWALKING --> SVC_EAST
    JENKINS --> SVC_EAST

    style POS1 fill:#ffd,stroke:#333
    style GW_EAST fill:#f96,stroke:#333,color:#fff
    style DB_MASTER fill:#6af,stroke:#333,color:#fff
```

> 💡 **面试时指着这张图说**："部署架构分三层。门店端每台POS机本地缓存菜单和会员数据，断网也能收银。云端按区域部署（华东/华南/华北），客人点单就近接入，不用跨半个中国请求数据。中间件都是集群部署，没有单点故障。"

**面试官追问"门店断网怎么设计"（指向左上角POS机）：**

```mermaid
flowchart LR
    subgraph "正常模式"
        A1["POS机在线"] --> B1["实时上传"] --> C1["中心服务器"]
    end

    subgraph "断网模式"
        A2["POS机断网"] --> B2["本地缓存<br/>菜单√ 价格√ 会员√"]
        B2 --> C2["本地收银继续"]
        C2 --> D2["记录"待同步"日志"]
        D2 --> E2["网络恢复"]
        E2 --> F2["批量上传<br/>每笔有唯一编号<br/>传两次不重复"]
        F2 --> G2["中心服务器"]
    end

    style A2 fill:#f66,stroke:#333,color:#fff
    style B2 fill:#ffd,stroke:#333
```

---

## 第5张：场景视图——核心业务流程（面试最有说服力）

### 场景1：门店营销活动配置流程

```mermaid
flowchart TB
    OP["👩‍💼 运营人员"] --> |"登录活动管理后台"| CONFIG["配置活动"]
    CONFIG --> TYPE["选择活动类型<br/>满减/折扣/买赠/特价"]
    TYPE --> SCOPE["设置活动范围<br/>全国/华东/华北/单店"]
    SCOPE --> TIME["设置活动时间<br/>周一到周五午餐时段<br/>11:00-13:30"]
    TIME --> PREVIEW["预览活动效果"]
    PREVIEW --> |"确认发布"| PUBLISH["发布活动"]
    
    PUBLISH --> PUSH["推送活动规则到："]
    PUSH --> POS["🏪 门店POS<br/>自动同步"]
    PUSH --> WX["📱 小程序<br/>自动展示"]
    PUSH --> MT["🟢 美团<br/>对接更新"]

    POS --> |"客人点餐"| CALC["自动计算优惠<br/>· 如果是猪软骨面 → 8折<br/>· 如果是午餐时段 → 生效<br/>· 如果是华东门店 → 生效"]
    CALC --> RESULT["收银台显示：<br/>原价¥35 → 活动价¥28"]
    
    style OP fill:#6af,stroke:#333,color:#fff
    style CONFIG fill:#f96,stroke:#333,color:#fff
    style CALC fill:#6f9,stroke:#333,color:#000
```

> 💡 **指着这张图说**："运营人员配活动就像搭积木——选类型、选范围、选时间、预览、发布。活动规则自动推送到所有门店POS、小程序和外卖平台。客人点餐时系统自动计算优惠，全程不需要门店改任何软件。"

### 场景2：高峰保护——Sentinel限流流程

```mermaid
flowchart LR
    REQ["🚀 大量请求涌入<br/>午高峰"] --> CHECK["🛡️ Sentinel检查<br/>当前QPS？"]
    CHECK -->|QPS ≤ 阈值| PASS["✅ 放行<br/>正常处理"]
    CHECK -->|QPS > 阈值| BLOCK["❌ 限流<br/>返回'系统繁忙'"]

    PASS --> SERVICE["后端服务"]
    SERVICE -->|"正常"| RESP["✅ 返回结果"]
    SERVICE -->|"异常率>阈值"| FUSE["🔌 熔断打开<br/>快速失败"]
    FUSE --> HALF["⏱️ 等待超时<br/>半开试探"]
    HALF -->|"试探成功"| CLOSE["✅ 熔断关闭<br/>恢复正常"]
    HALF -->|"试探失败"| FUSE

    style BLOCK fill:#f66,stroke:#333,color:#fff
    style FUSE fill:#f66,stroke:#333,color:#fff
```

> 💡 **指着这张图说**："午高峰流量暴增时，Sentinel像餐厅门迎一样计数——没超限就进，超限了等会儿。如果后端服务出问题了（比如美团接口坏了），熔断机制立刻切断，防止故障蔓延。"

### 场景3：多渠道库存同步流程

```mermaid
flowchart TB
    subgraph "外卖渠道"
        MT_ORDER["🟢 美团下单<br/>猪软骨面 x1"]
        ELE_ORDER["🔵 饿了么下单<br/>猪软骨面 x1"]
    end

    subgraph "堂食渠道"
        POS_ORDER["🏪 门店POS下单<br/>猪软骨面 x1"]
    end

    subgraph "库存中心"
        IC["库存中心 (总账本)"]
        CHECK_STOCK["检查可用库存"]
        PRE_OCCUPY["预占库存<br/>（像酒店订房预留）"]
        CONFIRM["确认出餐 → 正式扣减"]
        RELEASE["10分钟未确认 → 自动释放"]
    end

    MT_ORDER --> IC
    ELE_ORDER --> IC
    POS_ORDER --> IC

    IC --> CHECK_STOCK
    CHECK_STOCK -->|"有货"| PRE_OCCUPY
    PRE_OCCUPY -->|"出餐"| CONFIRM
    PRE_OCCUPY -->|"超时"| RELEASE

    style IC fill:#6af,stroke:#333,color:#fff
    style PRE_OCCUPY fill:#ffd,stroke:#333
```

> 💡 **指着这张图说**："所有渠道都问库存中心拿可用库存。下单时先预占（像酒店订房），出餐了才正式扣减。10分钟没出餐自动释放。一个面不会卖两次，也不会收了钱做不出。"

### 场景4：分布式事务——Seata保障流程

```mermaid
flowchart TB
    START["🎬 用户下单"] --> ORDER["① 订单中心<br/>创建订单"]
    ORDER --> STOCK["② 库存中心<br/>扣食材"]
    STOCK --> MEMBER["③ 会员中心<br/>加积分"]
    MEMBER --> CHECK{"全部成功？"}

    CHECK -->|"✅ 都成功了"| COMMIT["✅ 确认提交<br/>订单创建完成"]
    CHECK -->|"❌ 有人失败<br/>比如库存不够"| ROLLBACK["🔄 全部回滚<br/>· 取消订单<br/>· 恢复库存<br/>· 收回积分"]

    subgraph "Seata拍照恢复法"
        BEFORE["📸 操作前拍照<br/>before image"]
        AFTER["📸 操作后拍照<br/>after image"]
        REVERT["🔄 回滚时根据照片<br/>自动生成反向SQL<br/>恢复原状"]
    end

    ORDER --> BEFORE
    STOCK --> BEFORE
    MEMBER --> BEFORE
    ORDER --> AFTER
    STOCK --> AFTER
    MEMBER --> AFTER
    ROLLBACK --> REVERT

    style COMMIT fill:#6f9,stroke:#333,color:#000
    style ROLLBACK fill:#f66,stroke:#333,color:#fff
    style BEFORE fill:#ffd,stroke:#333
```

> 💡 **指着这张图说**："下单涉及3个服务（订单+库存+会员）。Seata给每个服务操作前拍张照，操作后再拍一张。如果有人失败了，根据照片恢复原状——订单取消、库存补回、积分收回。"

---

## 附图：JVM内存模型（餐厅比喻）

```mermaid
graph TB
    subgraph "JVM = 一家餐厅"
        subgraph "堆内存 = 大厅"
            YOUNG["👶 年轻代<br/>= 刚入座的客人<br/>新订单数据放这里"]
            OLD["👴 老年代<br/>= 老顾客<br/>长期存活的订单"]
        end
        subgraph "栈内存 = 厨房"
            STACK["每个请求 = 一个厨师<br/>厨师有自己的案板（栈帧）<br/>案板太小 → 转不开（StackOverflow）"]
        end
        subgraph "元空间 = 仓库"
            META["放菜谱（类定义）<br/>和通用的工具（静态变量）"]
        end
    end

    YOUNG -->|"GC回收<br/>客人吃完走了"| FREE["🔄 空间释放"]
    YOUNG -->|"多次GC还活着<br/>老顾客"| OLD
    OLD -->|"Full GC<br/>深度清洁<br/>→ 200ms停顿"| FREE

    style OLD fill:#f96,stroke:#333,color:#fff
    style YOUNG fill:#6f9,stroke:#333,color:#000
```

---

> 🎯 **面试时怎么用这套图**：
> 1. 面试官问技术 → 打开"第2张进程视图"（下单时序图）指着讲
> 2. 面试官问架构 → 打开"第0张全景图"指着讲
> 3. 面试官问业务场景 → 打开"第5张场景视图"指着讲
> 4. 面试官问部署运维 → 打开"第4张部署视图"指着讲
> 5. 面试官问代码 → 打开"第3张开发视图"指着讲
> 6. 总经理/业务领导 → 只看场景视图和部署视图即可