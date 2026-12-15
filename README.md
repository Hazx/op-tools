# OP-TOOLS

这是一个用来辅助运维的工具镜像，你可以用它来备份数据库，也可以作为 SSH 跳板。它支持 MySQL、TiDB、MongoDB、Redis 的备份任务。

- 支持 X86/ARM64 平台
- 支持 SSH Server/Client
- 支持 Crontab 定时任务
- 支持 MySQL 数据库操作及自动备份任务
- 支持 MongoDB 数据库操作及自动备份任务
- 支持 Redis 在线 RDB 备份及 RedisShake 在线恢复工具


## 组件信息

- 基础镜像：Ubuntu 22.04 (Jammy)
- APT 源：清华大学开源软件镜像站
- 默认 ROOT 密码：wpuU2gurjYFLyBq
- 默认时区：Asia/Shanghai
- MySQL 工具版本：8.0.46
- Mongo 工具版本：6.0.30
- Redis 工具版本：6.0.16
- RedisShake 版本：4.9.0


## 可配置变量

- `SET_PWD`：配置 root 密码
- `RUN_SSH`：启用 SSH（`true` / `false`，默认 `false`）
- `RUN_CROND`：启用定时任务（`true` / `false`，默认 `false`）
- `RUN_KEEP`：保持容器不退出（`true` / `false`，默认 `false`）
- `MYSQL_ADDR`：MySQL 地址
- `MYSQL_PORT`：MySQL 端口（默认 `3306`）
- `MYSQL_USER`：MySQL 认证用户（默认 `root`）
- `MYSQL_PW`：MySQL 认证密码
- `MYSQL_DB`：MySQL 库名（填 `_ALL_` 则为所有库）
- `TIDB_ADDR`：TiDB SQL 地址（默认 `localhost`）
- `TIDB_PORT`：TiDB SQL 端口（默认 `4000`）
- `TIDB_USER`：TiDB 认证用户（默认 `root`）
- `TIDB_PW`：TiDB 认证密码（默认空）
- `TIDB_DB`：TiDB 业务库名（默认 `_ALL_`，备份账号可见的全部业务库）
- `MONGO_ADDR`：MongoDB 地址
- `MONGO_PORT`：MongoDB 端口（默认 `27017`）
- `MONGO_USER`：MongoDB 认证用户（默认 `root`）
- `MONGO_PW`：MongoDB 认证密码
- `MONGO_DB`：MongoDB 库名（填 `_ALL_` 则为所有库）
- `MONGO_AUTHDB`：MongoDB 认证库名（默认 `admin`）
- `MONGO_URI`：可选 MongoDB 连接串，填写后代替地址、端口、账号、密码和认证库变量；不填数据库路径，用 `MONGO_DB` 选择范围
- `MONGO_OPLOG`：是否使用 oplog（`auto` / `true` / `false`，默认 `auto`，全库副本集自动使用 oplog，单库使用普通导出）
- `REDIS_ADDR`：Redis 地址（Cluster 模式填写任意数据节点地址）
- `REDIS_PORT`：Redis 端口（默认 `6379`）
- `REDIS_USER`：Redis ACL 用户名（默认留空）
- `REDIS_PW`：Redis 密码
- `REDIS_CLUSTER`：备份 Redis Cluster 的全部主分片（`true` / `false`，默认 `false`）
- `REDIS_TLS`：是否启用 TLS（`true` / `false`，默认 `false`）
- `REDIS_CACERT`：可选 CA 证书文件路径
- `REDIS_CERT` / `REDIS_KEY`：可选客户端证书及私钥文件路径，需同时配置
- `REDIS_BK_TIMEOUT`：每次导出或读取集群清单的超时秒数（默认 `3600`，范围 `1`～`86400`）
- `BK_RETAIN`：备份保留个数（默认 `14`）
- `BK_DIR`：备份目录（默认 `/mnt`）
- `BK_CROND_MODE`：备份计划任务类型（`mysql` / `tidb` / `mongo` / `redis`）
- `BK_CROND_TIME`：备份计划任务定时配置（同 crontab 的时间部分写法）


## 可映射端口

- `22`：SSH Server


## 可映射路径

- `/op-tools/crontab-list`：crontab 定时任务配置
- `/mnt`：备份任务存储目录 


## 功能详解
### SSH

用于调试或作为 SSH 跳板机。

开启 SSH 功能需配置变量 `RUN_SSH=true`，可以通过变量 `SET_PWD=xxx` 来配置 root 密码，另外还需要映射 22 端口。开启 SSH 功能后，容器会保持运行不自动退出。


### 定时任务

Linux Crontab 定时任务。

开启定时任务功能需配置变量 `RUN_CROND=true`，另外还需要映射配置文件到 `/op-tools/crontab-list`，配置文件参考：[crontab-list](build/crontab-list)。开启定时任务功能后，容器会保持运行不自动退出。


### MySQL 数据库备份

用于定时备份 MySQL 数据库。

开启 MySQL 数据库备份需配置 `MYSQL_` 开头的几个变量，并配置变量 `BK_RETAIN`。若需要开启定时自动备份，还需要配置 `RUN_CROND=true`、`BK_CROND_MODE=mysql`、`BK_CROND_TIME`，`BK_CROND_TIME` 写法同 crontab 的时间部分，例如 `BK_CROND_TIME="0 2 * * *"`。

存储方面，需要映射容器中目录 `/mnt`，备份数据将保存至此，此目录中请勿出现其他数据避免被误删。

如需立即备份数据库，可在创建容器时增加运行命令 `/op-tools/start.sh bkmysql`。若只是创建定时任务，则不加运行命令。

导出使用 `--databases --routines --events --triggers --single-transaction --quick --hex-blob --default-character-set=utf8mb4 --set-gtid-purged=OFF --force`，包含建库语句、表结构与数据、视图、存储过程、函数、触发器和 Event；导出 `mysql` 时额外使用 `--flush-privileges`。

每个库最多尝试三次，失败后间隔30秒重试。每次重试重新导出 SQL，日志记录全部尝试；最终成功则生成普通压缩包，最终失败仍将最后一次 SQL（可能为空或不完整）与日志一起压缩，并在添加 `---err---` 标记：

包内包含对应的 `.sql` 和 `.dump.log`，导出错误也会实时输出到容器日志。压缩包经过完整性校验并完成归档后才删除原 SQL 和日志；压缩、校验或归档失败则保留原文件及临时压缩文件，继续下一库。压缩完整性校验不代表 SQL 可完整恢复。

`BK_RETAIN` 对 MySQL 表示保留正常备份的份数。异常批次跳过历史清理；全库异常目录带有 `.backup-incomplete` 标记，单库错误包带有 `---err---`，这些异常产物不参与正常备份轮换，需要运维排查后手动清理。

注意：逐库导出不提供跨库统一时间点；事务快照仅保证 InnoDB 数据一致性，备份时应避免 DDL，非事务表需另行安排锁定或停写。`mysql` 系统库备份主要用于相同兼容版本的恢复，不应直接跨版本覆盖；MySQL 内部数据字典及部分系统日志内容不由 `mysqldump` 完整导出。本方案不包含 binlog 持续归档，也不用于自动初始化 GTID 复制，仍需定期进行实际恢复验证。


### TiDB 数据库备份

配置 `TIDB_ADDR`、`TIDB_USER`、`TIDB_PW`，使用 `TIDB_PORT` 和 `TIDB_DB` 指定端口及备份范围。将持久存储挂载到容器 `/mnt`，或通过 `BK_DIR` 指定挂载目录。不同 TiDB 实例使用各自的 `BK_DIR`。

- 手动备份使用 `/op-tools/start.sh bktidb` 作为容器运行命令。
- 定时备份配置 `RUN_CROND=true`、`BK_CROND_MODE=tidb`、`BK_CROND_TIME="0 2 * * *"`。备份过程和结果写入容器日志。

镜像内置 Dumpling v8.5.8，一次从同一快照导出选定范围内的库表结构、数据、视图和序列。全库模式排除 `mysql` 等系统库，账号和授权的恢复参见 [TiDB BR 快照备份与恢复指南](https://docs.pingcap.com/zh/tidb/stable/br-snapshot-guide/)。备份账号需要目标库表的读取权限，导出视图需要 `SHOW VIEW`。长时间导出时，注意 [Dumpling 对 PD 连通性和 GC 窗口的要求](https://docs.pingcap.com/zh/tidb/stable/dumpling-overview/#手动设置-tidb-gc-时间)。当前 Dumpling 版本通过进程参数接收密码，请限制可查看容器进程的人员。

每次任务最多尝试三次，间隔 30 秒。全库任务生成一个 `tidb__all__*.zip`，单库任务按库名生成独立 ZIP。包中 `dump/` 保存 Dumpling SQL 文件及快照元数据，`dumpling.log` 记录所有尝试。最终失败时，错误包带 `---err---`，保留最后一次导出的可用文件及日志。归档异常时保留 `.tidb-work.*` 工作目录。成功后按本次范围保留 `BK_RETAIN` 份正常备份，默认 14 份。

恢复时，在隔离的目标 TiDB 环境解压正常备份包，将 TiDB Lightning 的 `mydumper.data-source-dir` 指向解压后的 `dump/`，将 `tikv-importer.backend` 设为 `tidb`，填写目标连接信息后运行 `tiup tidb-lightning -config lightning.toml`。导入后检查业务库、表数据和视图。完整操作参见 [Dumpling 和 TiDB Lightning 备份恢复指南](https://docs.pingcap.com/zh/tidb/stable/backup-and-restore-using-dumpling-lightning/)。

### MongoDB 数据库备份

用于定时备份 MongoDB 数据库。暂仅支持 password 认证方式。

开启 MongoDB 数据库备份需配置 `MONGO_` 开头的几个变量，并配置变量 `BK_RETAIN`。若需要开启定时自动备份，还需要配置 `RUN_CROND=true`、`BK_CROND_MODE=mongo` 和 `BK_CROND_TIME`，`BK_CROND_TIME` 写法同 crontab 的时间部分，例如 `BK_CROND_TIME="0 2 * * *"`。

存储方面，需要映射容器中目录 `/mnt`，备份数据将保存至此，此目录中请勿出现其他数据避免被误删。

如需立即备份数据库，可在创建容器时增加运行命令 `/op-tools/start.sh bkmongo`。若只是创建定时任务，则不加运行命令。

自动探测和库清单使用镜像已有的 PyMongo，账号需要具有完整库清单和备份范围所需的读取权限。探测/库清单失败时仍尝试全实例导出，但整批归档为错误包；强制 oplog 模式不降级为普通导出。当前自动一致性模式不支持分片集群。副本集建议通过 `MONGO_URI` 填写成员列表和 `replicaSet`；URI 中有特殊字符的凭据需要按 MongoDB URI 规则编码。

每个普通数据库或整实例最多重试三次，间隔30秒；每次清理本次范围上一轮的数据，避免混入旧尝试。日志会实时写到容器输出，并保存到包内 `mongodump.log`。普通逐库模式会继续后续库；oplog 模式必须作为完整实例处理，不能拆成独立单库的一致性备份。

每次任务使用唯一目录，仅打包、清理本次数据。压缩包内包含 `dump/` 中的 BSON 和集合元数据、`mongodump.log`、无凭据的 `plan.json` 及 `backup.meta`。最终存在导出、探测或日志错误时，仍将已有数据和日志压缩，在 `.zip` 前添加 `---err---`；例如 `mongo__all__20261201-020000-xxxxxxxx---err---.zip`，此包只能用于排查或尝试部分恢复。

`BK_RETAIN` 对 MongoDB 表示保留正常备份的份数。存在错误的任务不触发轮换；错误包、原始失败目录和临时压缩文件不参与正常轮换，由运维排查后手动清理。不同 MongoDB 实例请使用独立 `BK_DIR`。

普通单库/逐库在线导出不保证统一时间点，也不会暂停写入。副本集 oplog 备份解压后，需要针对包内 `dump/` 使用 `mongorestore --oplogReplay` 完整恢复，不能与单库或命名空间过滤混用。压缩校验仅检查文件完整性，仍需在隔离 MongoDB 6.0 环境进行实际恢复验证。



### Redis 数据备份

用于定时备份 Redis。

备份使用 `redis-cli --rdb` 在线拉取标准 RDB，保存节点内全部逻辑 DB、数据类型及原始过期时间，不提供单 DB 筛选。源端需允许认证、复制导出相关命令。`REDIS_CLUSTER=false` 用于单机或主从架构的指定数据节点，不会通过 Sentinel 自动发现主节点；`REDIS_CLUSTER=true` 会通过 `CLUSTER NODES` 获取并逐个备份全部主分片。不同实例请配置独立 `BK_DIR`。

每个节点最多尝试三次，间隔30秒；单节点失败后继续其余节点。错误包在 `.zip` 前加 `---err---`；压缩失败保留原数据和 `archive.log`。异常任务不触发历史轮换，错误产物由运维排查后手动清理，正常包按 `BK_RETAIN` 保留。

单节点包内包含 `dump.rdb`、`dump.rdb.sha256`、`redis-backup.log`、`backup.meta`；Cluster 包内各主分片存放在 `nodes/<节点ID>/`，同时保留节点清单。Cluster 的各分片快照分别生成，不代表跨分片统一时间点；发现节点异常、槽迁移或槽覆盖不完整时整批标记为错误包。在线导出会产生全量复制和快照开销，需安排合适的备份时段。RDB/压缩校验不能替代实际恢复验证。


## 打包镜像

当前镜像标签为 `hazx/optools:3.1-r0`。可按以下步骤构建镜像。

```
bash build.sh
```

## 在 Kubernetes 中使用 OP-TOOLS

若您需要在 Kubernetes 中使用 OP-TOOLS，可以参考 [k8s.yaml](k8s.yaml) 进行。
