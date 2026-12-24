ARG REGISTRY=docker.io
FROM ${REGISTRY}/library/python:3.12-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-client \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --create-home --uid 10001 runner
COPY tests/requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt
WORKDIR /work
COPY requirements.yml playbook.yml ./
RUN ansible-galaxy collection install -r requirements.yml -p /usr/share/ansible/collections
COPY roles/ roles/
COPY tests/ tests/
USER 10001
CMD ["sleep", "infinity"]
