# Base image with Java 17
FROM amazoncorretto:17

# Install dependencies
RUN yum install -y python3 unzip curl \
    && python3 -m pip install --upgrade pip awscli \
    && yum clean all

# Set working directory
WORKDIR /opt/pharmcat

# Copy PharmCAT JAR if building locally (optional)
# COPY pharmcat-3.0.1-all.jar .

# Set entrypoint to bash
CMD ["bash"]
