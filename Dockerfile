FROM eclipse-temurin:17-jdk-jammy

ARG SPARK_VERSION=3.5.8
ARG HADOOP_MAJOR=3
ARG ICEBERG_VERSION=1.5.2
ARG SCALA_VERSION=2.12

RUN apt-get update && apt-get install -y --no-install-recommends \
        python3 python3-pip curl procps tini \
    && rm -rf /var/lib/apt/lists/* \
    && ln -sf /usr/bin/python3 /usr/bin/python

ENV SPARK_HOME=/opt/spark
ENV PATH="${SPARK_HOME}/bin:${SPARK_HOME}/sbin:${PATH}"
ENV PYSPARK_PYTHON=python3

RUN curl -fsSL "https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop${HADOOP_MAJOR}.tgz" \
        | tar -xz -C /opt \
    && mv "/opt/spark-${SPARK_VERSION}-bin-hadoop${HADOOP_MAJOR}" "${SPARK_HOME}"

RUN curl -fsSL \
        "https://repo1.maven.org/maven2/org/apache/iceberg/iceberg-spark-runtime-3.5_${SCALA_VERSION}/${ICEBERG_VERSION}/iceberg-spark-runtime-3.5_${SCALA_VERSION}-${ICEBERG_VERSION}.jar" \
        -o "${SPARK_HOME}/jars/iceberg-spark-runtime-3.5_${SCALA_VERSION}-${ICEBERG_VERSION}.jar"

RUN mkdir -p /tmp/iceberg_warehouse /opt/examples

WORKDIR ${SPARK_HOME}

ENTRYPOINT ["tini", "--"]
CMD ["tail", "-f", "/dev/null"]
