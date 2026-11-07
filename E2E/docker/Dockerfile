# The end-to-end bench: the Swift toolchain that builds the harness, and a real
# OpenSSH host with the editors the harness drives, all in one container so a run
# needs nothing from the machine it runs on but Docker.
FROM swift:6.1-noble

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      openssh-server tmux vim nano less locales ncurses-term procps \
 && rm -rf /var/lib/apt/lists/* \
 && sed -i 's/^# *en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen \
 && mkdir -p /run/sshd \
 && useradd -m -s /bin/bash muxi && echo 'muxi:muxi-e2e' | chpasswd \
 && ssh-keygen -A

COPY sshd_config /etc/ssh/sshd_config.d/muxi-e2e.conf

ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
