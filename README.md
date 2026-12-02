# OP-TOOLS

这是一个用来辅助运维的工具镜像，你可以用它来备份数据库，也可以作为 SSH 跳板。

- 支持 X86/ARM64 平台
- 支持 SSH Server/Client
- 支持 Crontab 定时任务
- 支持 MySQL 数据库操作及自动备份任务
- 支持 MongoDB 数据库操作及自动备份任务
- 支持 Redis 在线 RDB 备份及 RedisShake 在线恢复工具


## 组件信息

- 基础镜像：Ubuntu 22.04 (Jammy)
- APT 源：北京外国语大学开源软件镜像站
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
- `BK_CROND_MODE`：备份计划任务类型（`mysql` / `mongo` / `redis`）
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

继续使用 Deployment 内的 cron。定时备份配置 `RUN_CROND=true`、`BK_CROND_MODE=redis`、`BK_CROND_TIME="0 3 * * *"`，并挂载 `/mnt` 或通过 `BK_DIR` 指定目录。立即备份可执行 `/op-tools/start.sh bkredis`。标准输出和错误输出接入容器日志，单次失败不影响后续 cron 调度。

备份使用 `redis-cli --rdb` 在线拉取标准 RDB，保存节点内全部逻辑 DB、数据类型及原始过期时间，不提供单 DB 筛选。源端需允许认证、复制导出相关命令。`REDIS_CLUSTER=false` 用于单机或主从架构的指定数据节点，不会通过 Sentinel 自动发现主节点；`REDIS_CLUSTER=true` 会通过 `CLUSTER NODES` 获取并逐个备份全部主分片。不同实例请配置独立 `BK_DIR`。

每个节点最多尝试三次，间隔30秒；单节点失败后继续其余节点。导出后检查 RDB 头部、EOF 标记及 CRC64 校验和，并生成对应的 `.sha256` 文件；源端关闭 RDB 校验和时会明确记录警告，仍检查头尾并生成 SHA-256。压缩包校验及归档成功后才清理本次目录，错误包在 `.zip` 前加 `---err---`；压缩失败保留原数据和 `archive.log`。异常任务不触发历史轮换，错误产物由运维排查后手动清理，正常包按 `BK_RETAIN` 保留。

单节点包内包含 `dump.rdb`、`dump.rdb.sha256`、`redis-backup.log`、`backup.meta`；Cluster 包内各主分片存放在 `nodes/<节点ID>/`，同时保留节点清单。Cluster 的各分片快照分别生成，不代表跨分片统一时间点；发现节点异常、槽迁移或槽覆盖不完整时整批标记为错误包。在线导出会产生全量复制和快照开销，需安排合适的备份时段。RDB/压缩校验不能替代实际恢复验证。

RedisShake 使用用户指定的官方 v4.9.0 双架构发布包，在镜像构建时下载解压并安装到 `/usr/local/bin/redis-shake`，可直接执行：

```bash
redis-shake --version
redis-shake /path/to/restore.toml
```

例如将解压后的 RDB 在线导入目标 Redis，配置文件可写为：

```toml
[rdb_reader]
filepath = "/mnt/解压目录/dump.rdb"

[redis_writer]
cluster = false
address = "目标Redis地址:6379"
username = ""
password = ""

[advanced]
dir = "/tmp/redis-restore"
log_file = "shake.log"
rdb_restore_command_behavior = "panic"
```

上述恢复需要手动执行，备份任务不会写入目标 Redis。目标应使用兼容的 Redis 版本及所需模块；Cluster 恢复需逐个处理分片 RDB，并按目标架构设置 `redis_writer.cluster`。默认遇到已有同名 key 会报错，覆盖策略请按恢复需求明确设置。

## 打包镜像

您可以直接使用已经打包好的镜像 `hazx/optools:3.0`，若您有特殊需求也可在修改之后重新执行打包：

```
bash build.sh
```

## 在 Kubernetes 中使用 OP-TOOLS

若您需要在 Kubernetes 中使用 OP-TOOLS，可以参考 [k8s.yaml](k8s.yaml) 进行。
