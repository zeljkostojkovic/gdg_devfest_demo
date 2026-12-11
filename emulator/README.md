# AWS Emulator in Docker

The `Dockerfile` in this folder builds an image of the [AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/what-is-service.html).
AWS doesn't publish a ready-made image.

It's based on the Dockerfile in the AWS guide, with one change: it picks the package for your CPU automatically
(`aarch64` on Apple silicon and other ARM machines, `x86_64` on Intel and AMD), so you don't need to edit it.

Build it from the repo root:

```bash
docker build -t aws-emulator emulator/
docker run --rm aws-emulator -v    # prints the emulator version
```

How to start the emulator and connect Terraform and the AWS CLI to it, on macOS, Linux and Windows,
is in the main [README](../README.md), steps 3 and 4.

More information: https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-docker.html
