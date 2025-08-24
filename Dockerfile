# syntax=docker/dockerfile:1

FROM debian:bookworm-slim

RUN apt-get update -y --no-install-recommends && apt-get install sudo -y --no-install-recommends

# Install and set-up riscv-gnu-toolchain (brew configuration)
USER root
RUN sudo apt-get install \
    autoconf \
    automake \
    autotools-dev \
    curl \
    python3 \
    python3-pip \
    python3-tomli \
    libmpc-dev \
    libmpfr-dev \
    libgmp-dev \
    gawk \
    build-essential \
    bison \
    flex \
    texinfo \
    gperf \
    libtool \
    patchutils \
    bc \
    zlib1g-dev \
    libexpat-dev \
    ninja-build \
    git \
    cmake \
    libglib2.0-dev \
    libslirp-dev \
    -y --no-install-recommends

ENV RISCV=/opt/riscv

RUN git clone https://github.com/riscv-collab/riscv-gnu-toolchain.git \
    && cd riscv-gnu-toolchain \
    && ./configure \
        --prefix=$RISCV \
        --with-cmodel=medany \
        --enable-multilib \
        --disable-gdb \
    && gmake \
    && cd .. \
    && rm -rf riscv-gnu-toolchain

ENV RISCV_PATH=${RISCV}/bin
ENV PATH=${RISCV_PATH}:$PATH

# Install qemu[-system-riscv64], pipx (gdbgui), gdb-multiarch, tmux
RUN sudo apt-get install \
    qemu-system-riscv64 \
    pipx \
    gdb-multiarch \
    tmux \
    -y --no-install-recommends

# Set-up user account
ENV CON_USER=xv6env

RUN useradd -m ${CON_USER} && echo "${CON_USER}:${CON_USER}" | chpasswd && usermod -aG sudo ${CON_USER}
USER ${CON_USER}

# Install and set-up gdbgui
RUN pipx install gdbgui
ENV PATH=/home/${CON_USER}/.local/bin:$PATH
RUN echo 'set auto-load safe-path /' > /home/${CON_USER}/.gdbinit

# Set-up a tmux script to start up xv6 with qemu and gdbgui
USER root
RUN echo ' \
    #!/bin/sh\n \
    tmux new -s xv6env -d\n \
    tmux renamew -t xv6env:0 "gdbgui"\n \
    tmux send -t xv6env:0 "cd xv6 && gdbgui -r ./kernel/kernel -p 14000 -g gdb-multiarch" C-m\n \
    tmux neww -t xv6env:1 -n "qemu"\n \
    tmux send -t xv6env:1 "export PATH=${RISCV_PATH}:$PATH" C-m\n \
    tmux send -t xv6env:1 "cd xv6 && make clean" C-m\n \
    tmux attach \
    ' > /home/${CON_USER}/start_tmux.sh \
    && chmod +x /home/${CON_USER}/start_tmux.sh

USER ${CON_USER}

EXPOSE 14000

WORKDIR /home/${CON_USER}

CMD ["/bin/bash"]