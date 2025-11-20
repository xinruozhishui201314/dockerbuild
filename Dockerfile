FROM nvcr.io/nvidia/pytorch:25.10-py3

RUN apt-get update && apt-get install -y git wget ffmpeg libglib2.0-0 libsm6 libxext6 libopenexr-dev && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

# 终极无敌版（进度条 + 最稳镜像 + 自动重试 + 实时刷新）
RUN git clone --depth 1 --progress --verbose --jobs 8 \
    https://gitclone.com/https://github.com/Linketic/CityGaussian.git \
    src/citygaussian || \
    git clone --depth 1 --progress --verbose https://github.com/Linketic/CityGaussian.git src/citygaussian && \
    cd src/citygaussian && \
    git submodule update --init --recursive

RUN git clone --depth 1 --progress --verbose --jobs 8 \
    https://gitclone.com/https://github.com/carlinds/splatad.git \
    src/splatad || \
    git clone --depth 1 --progress --verbose https://github.com/carlinds/splatad.git src/splatad && \
    cd src/splatad && \
    git submodule update --init --recursive

RUN git clone --depth 1 --progress --verbose --jobs 8 \
    https://gitclone.com/https://github.com/chengweialan/DeSiRe-GS.git \
    src/desire || \
    git clone --depth 1 --progress --verbose https://github.com/chengweialan/DeSiRe-GS.git src/desire && \
    cd src/desire && \
    git submodule update --init --recursive

RUN git clone --depth 1 --progress --verbose --jobs 8 \
    https://gitclone.com/https://github.com/nv-tlabs/3dgrut.git \
    src/3dgrut || \
    git clone --depth 1 --progress --verbose https://github.com/nv-tlabs/3dgrut.git src/3dgrut && \
    cd src/3dgrut && \
    git submodule update --init --recursive

# 安装加速包（flash-attn最新 + 自动编译 + 限线程防爆内存）
ENV MAX_JOBS=8  
RUN pip install --no-cache-dir ninja packaging  # 先装ninja（编译必备）
RUN pip install --no-cache-dir --no-build-isolation flash-attn && \
    pip install bitsandbytes==0.44.0 || true

# 先装编译必备工具（ninja/cmake/gcc，解决子进程崩溃根源）
RUN apt-get update && apt-get install -y ninja-build cmake g++ && rm -rf /var/lib/apt/lists/*

# 改成clone + editable install（进度拉满版（2025官方推荐）
RUN git clone --depth 1 --progress --verbose https://github.com/nerfstudio-project/gsplat.git src/gsplat && \
# RUN git clone --depth 1 --progress --verbose https://github.com/nerfstudio-project/gsplat.git src/gsplat && \
    cd src/gsplat && \
    git submodule update --init --recursive --depth 1 && \
    pip install -e . --no-cache-dir --cache-dir /tmp/pip-cache   # -e editable模式，进度条完整显示

# 子模块必须初始化（修复关键！）
RUN cd src/citygaussian && git submodule update --init --recursive
RUN cd src/splatad && git submodule update --init --recursive

ENV GIT_CURL_VERBOSE=1
ENV GIT_HTTP_LOW_SPEED_LIMIT=0
ENV GIT_HTTP_LOW_SPEED_TIME=999999
ENV GIT_ASKPASS=echo

# RUN git config --global http.version HTTP/1.1 && \
RUN git config --global http.postBuffer 524288000 && \
    git config --global http.maxRequests 5


# 安装
# RUN cd src/citygaussian && pip install --default-timeout=600 --retries=20 -r requirements.txt

# 用目前最稳定的公益加速代理（gh-proxy.com 新版域名，2025年11月活着且极快）
# RUN find src -type f -exec sed -i 's|https://github.com|https://gh-proxy.com/https://github.com|g' {} + && \
RUN cd src/citygaussian && pip install --default-timeout=600 --retries=30 -r requirements.txt
RUN cd src/splatad && pip install -e .
RUN cd src/desire && pip install --default-timeout=600 --retries=20 -r requirements.txt
RUN cd src/3dgrut && pip install --default-timeout=600 --retries=20 -r requirements.txt

# 额外工具
RUN pip install mast3r PyMCubes trimesh open3d einops tqdm nuscenes-devkit

CMD ["/bin/bash"]
