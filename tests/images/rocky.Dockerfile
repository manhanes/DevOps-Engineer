ARG REGISTRY=docker.io
FROM ${REGISTRY}/rockylinux/rockylinux:9
RUN dnf install -y openssh-server python3 sudo \
 && dnf clean all \
 && ssh-keygen -A \
 && useradd --create-home --shell /bin/bash ansible \
 && echo 'ansible ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ansible \
 && chmod 0440 /etc/sudoers.d/ansible
CMD ["/usr/sbin/sshd", "-D", "-e"]
