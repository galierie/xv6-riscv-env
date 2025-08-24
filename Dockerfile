# syntax=docker/dockerfile:1

FROM debian:bookworm-slim

RUN apt-get update -y --no-install-recommends && apt-get install sudo -y --no-install-recommends

USER root
RUN sudo apt-get install \
    build-essential \
    git \
    curl \
    qemu-system-riscv64 \
    gdb-multiarch \
    gcc-riscv64-linux-gnu \
    binutils-riscv64-linux-gnu \
    python3 \
    python3-pip \
    pipx \
    tmux \
    -y --no-install-recommends

ENV CON_USER=xv6env

RUN useradd -m ${CON_USER} && echo "${CON_USER}:${CON_USER}" | chpasswd && usermod -aG sudo ${CON_USER}
USER ${CON_USER}

RUN pipx install gdbgui
ENV PATH=/home/${CON_USER}/.local/bin:$PATH
RUN echo 'set auto-load safe-path /' > /home/${CON_USER}/.gdbinit

USER root
RUN echo ' \
    #!/bin/sh\n \
    tmux new -s xv6env -d\n \
    tmux renamew -t xv6env:0 "gdbgui"\n \
    tmux send -t xv6env:0 "cd xv6 && gdbgui -r ./kernel/kernel -p 14000 -g gdb-multiarch" C-m\n \
    tmux neww -t xv6env:1 -n "qemu"\n \
    tmux send -t xv6env:1 "cd xv6 && make clean" C-m\n \
    tmux attach \
    ' > /home/${CON_USER}/start_tmux.sh \
    && chmod +x /home/${CON_USER}/start_tmux.sh

USER ${CON_USER}

EXPOSE 14000

WORKDIR /home/${CON_USER}

CMD ["/bin/bash"]