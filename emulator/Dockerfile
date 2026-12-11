# Based on the Dockerfile in the AWS Emulator guide:
# https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-docker.html
# Change: picks the package for your CPU (arm64 → aarch64, amd64 → x86_64) instead of a fixed one.
FROM public.ecr.aws/amazonlinux/amazonlinux:2023-minimal
ARG TARGETARCH
RUN case "${TARGETARCH:-amd64}" in arm64) ARCH=aarch64 ;; *) ARCH=x86_64 ;; esac \
    && curl -fsSL -o /tmp/aws-emulator.rpm \
       "https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest/aws-emulator-${ARCH}.rpm" \
    && rpm -i /tmp/aws-emulator.rpm && rm /tmp/aws-emulator.rpm \
    && mkdir -p /home/emulator && chown 1000 /home/emulator
USER 1000
ENV HOME=/home/emulator EMULATOR_BIND_ADDRESS=0.0.0.0
ENTRYPOINT ["aws-emulator"]
