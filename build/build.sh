#!/bin/bash
set -e
set -o pipefail

docker_path=hazx
docker_img=optools
docker_tag=3.0
docker_base=ubuntu:jammy-20240911.1

arch=$(uname -m)
if [[ $arch == "aarch64" ]] || [[ $arch == "arm64" ]];then
    docker_tag=${docker_tag}-arm
fi

## 代理
if [ $http_proxy ];then
    echo "export http_proxy=${http_proxy}" >> IDR-env
fi
if [ $https_proxy ];then
    echo "export https_proxy=${https_proxy}" >> IDR-env
fi
if [ $no_proxy ];then
    echo "export no_proxy=\"${no_proxy}\"" >> IDR-env
fi

rm -f Dockerfile
cat <<EOF > Dockerfile
FROM ${docker_base}
COPY IDR-bk-mongo-sh /op-tools/bk_mongo.sh
COPY IDR-bk-mysql-sh /op-tools/bk_mysql.sh
COPY IDR-bk-redis-sh /op-tools/bk_redis.sh
COPY IDR-build-sh /op-tools/build.sh
COPY IDR-start-sh /op-tools/start.sh
COPY IDR-env /op-tools/env
COPY crontab-list /op-tools/crontab-list
RUN chmod +x /op-tools/*.sh &&\
    . /op-tools/env &&\
    /op-tools/build.sh &&\
    rm -f /op-tools/build.sh
WORKDIR /op-tools
CMD /op-tools/start.sh
EOF

docker build --progress=plain -t ${docker_path}/${docker_img}:${docker_tag} .
docker save ${docker_path}/${docker_img}:${docker_tag} | gzip -c > ${docker_img}-${docker_tag}.tar.gz
docker rmi ${docker_path}/${docker_img}:${docker_tag}
rm -f Dockerfile
