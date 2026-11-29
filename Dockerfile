FROM debian:stable-slim
ARG HOST_UID=1000
ARG HOST_GID=1000
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    # Build Project
    make \
    # Initramfs
    curl ca-certificates \
    # RootFS
    erofs-utils cryptsetup-bin \
    # Kernel | Clang lld llvm was removed because we download newer version
    # ccache clang lld bc llvm libelf-dev libssl-dev flex bison zstd \
    ccache bc libelf-dev libssl-dev flex bison zstd \
    # ISO
    xorriso dosfstools mtools \
    # Test ISO
    file genisoimage parted \
    # Sign
    gnupg pcscd \
    # Qemu Test
    qemu-system-x86 ovmf \
    # Add upstream LLVM 23 repository on top of Debian stable for newer CPU target support
    # and symlink clang / ld.lld so Makefile (ccache clang, LD=ld.lld) picks version 23.
    wget && wget -qO- https://apt.llvm.org/llvm-snapshot.gpg.key | gpg --dearmor -o /usr/share/keyrings/llvm.gpg \
    && . /etc/os-release \
    && echo "deb [signed-by=/usr/share/keyrings/llvm.gpg] http://apt.llvm.org/${VERSION_CODENAME}/ llvm-toolchain-${VERSION_CODENAME}-23 main" > /etc/apt/sources.list.d/llvm-23.list \
    && apt-get update && apt-get install -y --no-install-recommends clang-23 lld-23 llvm-23 \
    && ln -sf /usr/bin/clang-23 /usr/local/bin/clang \
    && ln -sf /usr/bin/ld.lld-23 /usr/local/bin/ld.lld \
    && for tool in /usr/bin/*-23; do \
        base="${tool##*/}"; \
        ln -sf "$tool" "/usr/local/bin/${base%-23}"; \
    done \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -g "${HOST_GID}" builder && \
    useradd -m -u "${HOST_UID}" -g "${HOST_GID}" -s /bin/bash builder
USER builder
WORKDIR /build